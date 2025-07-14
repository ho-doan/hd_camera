import Flutter
import UIKit
import AVFoundation

class CameraNativeViewFactory: NSObject, FlutterPlatformViewFactory {
    private var messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
    }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        let creationParams = args as? [String: Any]
        return CameraNativeView(frame: frame, viewIdentifier: viewId, arguments: creationParams, binaryMessenger: messenger)
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

class CameraNativeView: NSObject, FlutterPlatformView {
    private var _view: UIView
    private var cameraView: CameraView

    init(frame: CGRect, viewIdentifier: Int64, arguments args: [String: Any]?, binaryMessenger messenger: FlutterBinaryMessenger) {
        cameraView = CameraView(frame: frame)
        _view = cameraView
        
        super.init()
        
        // Set the view ID and controller
        let controller = CameraControllerPlugin()
        cameraView.setViewId(id: Int(viewIdentifier), controller: controller)
        
        // Initialize camera view with parameters if provided
        if let params = args {
            // Handle any initialization parameters here
            // For example: camera resolution, flash mode, etc.
        }
    }

    func view() -> UIView {
        return _view
    }
}

class CameraView: UIView {
    
    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var photoOutput: AVCapturePhotoOutput?
    private var videoOutput: AVCaptureMovieFileOutput?
    private var currentCamera: AVCaptureDevice?
    private var isRecording = false
    private var currentZoom: CGFloat = 1.0
    private var maxZoom: CGFloat = 1.0
    private var currentFlashMode: String = "auto"
    private var viewId: Int = 0
    private var controllerPlugin: CameraControllerPlugin?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupCamera()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupCamera()
    }
    
    func setViewId(id: Int, controller: CameraControllerPlugin) {
        viewId = id
        controllerPlugin = controller
        controller.registerCameraView(viewId: id, cameraView: self)
    }
    
    private func setupCamera() {
        // Request camera permission
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async {
                if granted {
                    self?.initializeCamera()
                }
            }
        }
    }
    
    private func initializeCamera() {
        captureSession = AVCaptureSession()
        
        guard let session = captureSession,
              let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            return
        }
        
        currentCamera = camera
        maxZoom = camera.activeFormat.videoMaxZoomFactor
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if session.canAddInput(input) {
                session.addInput(input)
            }
            
            // Setup photo output
            photoOutput = AVCapturePhotoOutput()
            if let photoOutput = photoOutput, session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
            }
            
            // Setup video output
            videoOutput = AVCaptureMovieFileOutput()
            if let videoOutput = videoOutput, session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
            }
            
            // Setup preview layer
            previewLayer = AVCaptureVideoPreviewLayer(session: session)
            previewLayer?.videoGravity = .resizeAspectFill
            previewLayer?.frame = bounds
            
            if let previewLayer = previewLayer {
                layer.addSublayer(previewLayer)
            }
            
            // Start session on background thread
            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }
            
        } catch {
            print("Error setting up camera: \(error)")
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
    }
    
    func focus(x: Double, y: Double, completion: @escaping (Bool) -> Void) {
        guard let camera = currentCamera else {
            completion(false)
            return
        }
        
        let focusPoint = CGPoint(x: x, y: y)
        
        do {
            try camera.lockForConfiguration()
            if camera.isFocusPointOfInterestSupported {
                camera.focusPointOfInterest = focusPoint
                camera.focusMode = .autoFocus
            }
            camera.unlockForConfiguration()
            completion(true)
        } catch {
            completion(false)
        }
    }
    
    func capturePhoto(completion: @escaping (String?) -> Void) {
        guard let photoOutput = photoOutput else {
            completion(nil)
            return
        }
        
        let settings = AVCapturePhotoSettings()
        settings.flashMode = flashModeFromString(currentFlashMode)
        
        photoOutput.capturePhoto(with: settings, delegate: PhotoCaptureDelegate(completion: completion))
    }
    
    func startRecording(callback: @escaping (Boolean) -> Unit) {
        let videoCapture = videoCapture ?: return callback(false)
        let videoFile = File(
            context.getExternalFilesDir(Environment.DIRECTORY_MOVIES),
            SimpleDateFormat("yyyy-MM-dd-HH-mm-ss-SSS", Locale.US)
                .format(System.currentTimeMillis()) + ".mp4"
        )
        let outputOptions = FileOutputOptions.Builder(videoFile).build()

        recording = videoCapture.output
            .prepareRecording(context, outputOptions)
            .withAudioEnabled()
            .start(ContextCompat.getMainExecutor(context)) { event ->
                when (event) {
                    is VideoRecordEvent.Start -> {
                        isRecording = true
                        callback(true)
                    }
                    is VideoRecordEvent.Finalize -> {
                        // Recording finished
                        isRecording = false
                    }
                }
            }
    }
    
    func stopRecording(completion: @escaping (String?) -> Void) {
        guard let videoOutput = videoOutput, isRecording else {
            completion(nil)
            return
        }
        
        videoOutput.stopRecording()
        isRecording = false
        
        // Get the recorded file path
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let timestamp = DateFormatter().string(from: Date())
        let videoPath = documentsPath.appendingPathComponent("VID_\(timestamp).mp4").path
        completion(videoPath)
    }
    
    func switchCamera(completion: @escaping (Bool) -> Void) {
        guard let session = captureSession else {
            completion(false)
            return
        }
        
        let currentPosition: AVCaptureDevice.Position = currentCamera?.position == .back ? .front : .back
        
        guard let newCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: currentPosition) else {
            completion(false)
            return
        }
        
        session.beginConfiguration()
        
        // Remove existing input
        if let input = session.inputs.first {
            session.removeInput(input)
        }
        
        do {
            let newInput = try AVCaptureDeviceInput(device: newCamera)
            if session.canAddInput(newInput) {
                session.addInput(newInput)
                currentCamera = newCamera
                maxZoom = newCamera.activeFormat.videoMaxZoomFactor
                session.commitConfiguration()
                completion(true)
            } else {
                session.commitConfiguration()
                completion(false)
            }
        } catch {
            session.commitConfiguration()
            completion(false)
        }
    }
    
    func setFlashMode(mode: String, completion: @escaping (Bool) -> Void) {
        currentFlashMode = mode
        completion(true)
    }
    
    func getFlashMode() -> String {
        return currentFlashMode
    }
    
    func setZoom(zoom: Double, completion: @escaping (Bool) -> Void) {
        guard let camera = currentCamera else {
            completion(false)
            return
        }
        
        let zoomFactor = CGFloat(zoom)
        if zoomFactor >= 1.0 && zoomFactor <= maxZoom {
            do {
                try camera.lockForConfiguration()
                camera.videoZoomFactor = zoomFactor
                currentZoom = zoomFactor
                camera.unlockForConfiguration()
                completion(true)
            } catch {
                completion(false)
            }
        } else {
            completion(false)
        }
    }
    
    func getZoom() -> Double {
        return Double(currentZoom)
    }
    
    func getMaxZoom() -> Double {
        return Double(maxZoom)
    }
    
    func isRecording() -> Bool {
        return isRecording
    }
    
    func release() {
        controllerPlugin?.unregisterCameraView(viewId: viewId)
        captureSession?.stopRunning()
        captureSession = nil
        previewLayer?.removeFromSuperlayer()
        previewLayer = nil
        photoOutput = nil
        videoOutput = nil
        currentCamera = nil
    }
    
    private func flashModeFromString(_ mode: String) -> AVCaptureDevice.FlashMode {
        switch mode {
        case "off":
            return .off
        case "on":
            return .on
        case "auto":
            return .auto
        default:
            return .auto
        }
    }
}

// Helper classes for photo and video capture
class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (String?) -> Void
    
    init(completion: @escaping (String?) -> Void) {
        self.completion = completion
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            completion(nil)
            return
        }
        
        guard let imageData = photo.fileDataRepresentation() else {
            completion(nil)
            return
        }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let timestamp = DateFormatter().string(from: Date())
        let imageURL = documentsPath.appendingPathComponent("IMG_\(timestamp).jpg")
        
        do {
            try imageData.write(to: imageURL)
            completion(imageURL.path)
        } catch {
            completion(nil)
        }
    }
}

class VideoRecordingDelegate: NSObject, AVCaptureFileOutputRecordingDelegate {
    private let completion: (Bool) -> Void
    
    init(completion: @escaping (Bool) -> Void) {
        self.completion = completion
    }
    
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        if error != nil {
            completion(false)
        } else {
            completion(true)
        }
    }
} 