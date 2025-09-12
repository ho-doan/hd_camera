import Flutter
import UIKit
import AVFoundation
import MediaPlayer

extension UIImage {
    func resized(to targetSize: CGSize, compressionQuality: CGFloat = 0.8) -> Data? {
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resizedImage = renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resizedImage.jpegData(compressionQuality: compressionQuality)
    }
    
    func scaled(by nSize: CMVideoDimensions, compressionQuality: CGFloat = 1) -> Data? {
        let newSize = CGSize(width: CGFloat(nSize.width), height: CGFloat(nSize.height))
        return resized(to: newSize, compressionQuality: compressionQuality)
    }
}

extension ResolutionQuality {
    var preset: AVCaptureSession.Preset {
        switch self {
        case .lowest:
            return .cif352x288
        case .sd:
            return .vga640x480
        case .hd:
            return .hd1280x720
        case .fhd:
            return .hd1920x1080
        case .uhd:
            return .hd4K3840x2160
        case .highest:
            return .high
        }
    }
}

extension FlashMode {
    var mode: AVCaptureDevice.FlashMode {
        switch self {
        case .off:
            return .off
        case .on:
            return .on
        case .auto:
            return .auto
        default:
            return .off
        }
    }
}

class CameraController2Impl : CameraController2HostApi {
    private let viewId: Int
    private let view: Camera2View
    private let message: FlutterBinaryMessenger
    init(message: FlutterBinaryMessenger, viewId:Int, cameraView: Camera2View) {
        self.view = cameraView
        self.viewId = viewId
        self.message = message
        CameraController2HostApiSetup.setUp(binaryMessenger: message, api: self, messageChannelSuffix: "\(viewId)")
    }
    
    func initialize(completion: @escaping (Result<Bool, any Error>) -> Void) {
        completion(.success(true))
    }
    
    func dispose(completion: @escaping (Result<Void, any Error>) -> Void) {
        view.release()
        completion(.success(()))
    }
    
    func startRecording(completion: @escaping (Result<Void, any Error>) -> Void) {
        view.startRecording()
        completion(.success(()))
    }
    
    func stopRecording(completion: @escaping (Result<String?, any Error>) -> Void) {
        view.stopRecording { path in
            if let url = path {
                let size = (try? Data(contentsOf: URL(string: url)!))?.count ?? 0
                print("File size: \(size) bytes")
            }
            
            completion(.success(path))
        }
    }
    
    func capturePhoto(completion: @escaping (Result<String?, any Error>) -> Void) {
        view.capturePhoto { path in
            completion(.success(path))
        }
    }
    
    func focus(x: Double, y: Double, completion: @escaping (Result<Void, any Error>) -> Void) {
        completion(.success(()))
    }
    
    func setFlashMode(flashMode: FlashMode, completion: @escaping (Result<Void, any Error>) -> Void) {
        view.setFlashMode(flashModel: flashMode)
        completion(.success(()))
    }
    
    func setImageQuality(quailty: Double, completion: @escaping (Result<Void, any Error>) -> Void) {
        view.setImageQuality(value: quailty)
        completion(.success(()))
    }
    
    func setResolutionQuality(resolutionQuality: ResolutionQuality, completion: @escaping (Result<Void, any Error>) -> Void) {
        view.setResolutionQuality(quality: resolutionQuality)
        completion(.success(()))
    }
    
    func switchCamera(completion: @escaping (Result<Void, any Error>) -> Void) {
        let result = view.switchCamera { result in
            if result {
                completion(.success(()))
            } else {
                completion(.failure(NSError(domain: "Cam2", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failure to switch camera"])))
            }
        }
    }
    
    func setZoom(zoom: Double, completion: @escaping (Result<Void, any Error>) -> Void) {
        view.setZoom(zoom: zoom)
        completion(.success(()))
    }
    
    func getMaxZoom(completion: @escaping (Result<Double, any Error>) -> Void) {
        completion(.success(view.maxZoom))
    }
    
    func pauseCamera(completion: @escaping (Result<Void, any Error>) -> Void) {
        view.pauseCamera()
        completion(.success(()))
    }
    
    func resumeCamera(completion: @escaping (Result<Void, any Error>) -> Void) {
        view.resumeCamera()
        completion(.success(()))
    }
    
    func getMaxResolution(completion: @escaping (Result<ResolutionPresetModel, any Error>) -> Void) {
        let res: CMVideoDimensions? = view.getMaxResolution()
        if let res = res {
            completion(.success(ResolutionPresetModel(width: Int64(res.width), height: Int64(res.height))))
            return
        }
        completion(.success(ResolutionPresetModel(width: 0, height: 0)))
    }
    
    func hasFlash(completion: @escaping (Result<Bool, any Error>) -> Void) {
        let hasFlash = view.hasFlash()
        completion(.success(hasFlash))
    }
    
    func volumeButtonCapture(enabled: Bool, completion: @escaping (Result<Void, any Error>) -> Void) {
        if enabled {
            view.setupVolumnView()
        } else {
            view.removeVolumnView()
        }
        completion(.success(()))
    }
    
    func setBrightnessThreshold(brightnessThreshold: Double, completion: @escaping (Result<Void, any Error>) -> Void) {
        completion(.success(()))
    }
}

class CameraNativeViewFactory2: NSObject, FlutterPlatformViewFactory {
    private var messenger: FlutterBinaryMessenger
    
    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
    }
    
    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        let creationParams = args as? [String: Any]
        return CameraNativeView2(frame: frame, viewIdentifier: viewId, arguments: creationParams, binaryMessenger: messenger)
    }
    
    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        return FlutterStandardMessageCodec.sharedInstance()
    }
}

class CameraNativeView2: NSObject, FlutterPlatformView {
    private var _view: UIView
    private var cameraView: Camera2View
    
    init(frame: CGRect, viewIdentifier: Int64, arguments args: [String: Any]?, binaryMessenger messenger: FlutterBinaryMessenger) {
        cameraView = Camera2View(frame: frame)
        _view = cameraView
        
        super.init()
        cameraView.setViewId(id: Int(viewIdentifier), messenger: messenger)
        
        if let params = args {
            //            if let presetStr = params["resolutionPreset"] as? String, let preset = ResolutionPreset(rawValue: presetStr.uppercased()) {
            //                cameraView.setResolutionPreset(preset)
            //            }
            //            if let flashMode = params["flashMode"] as? FlashMode {
            //                cameraView.setFlashMode(mode: flashMode) { _ in }
            //            }
        }
    }
    
    func view() -> UIView {
        return _view
    }
}

class Camera2View: UIView {
    private var controllerImpl: CameraController2Impl!
    
    private var flutterApi: CameraControllerFlutterApi!
    
    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var photoOutput: AVCapturePhotoOutput?
    private var videoOutput: AVCaptureVideoDataOutput?
    private var audioOutput: AVCaptureAudioDataOutput!
    
    private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
    
    private var assetWriter: AVAssetWriter?
    private var videoWriterInput: AVAssetWriterInput?
    private var audioWriterInput: AVAssetWriterInput?
    private var isRecording = false
    
    private var volumnView: MPVolumeView!
    private var initialVolumn: Float = 0.8
    private var audioSession = AVAudioSession.sharedInstance()
    private var volumnObserver: NSKeyValueObservation?
    
    private var currentCamera: AVCaptureDevice?
    var maxZoom: CGFloat = 1.0
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupCamera()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupCamera()
    }
    
    func setViewId(id: Int, messenger: FlutterBinaryMessenger) {
        controllerImpl = CameraController2Impl(message: messenger, viewId: id, cameraView: self)
        flutterApi = CameraControllerFlutterApi(binaryMessenger: messenger, messageChannelSuffix: "\(id)")
    }
    
    private func setupCamera() {
        AVCaptureDevice.requestAccess(for: .video) {
            [weak self] granted in
            DispatchQueue.main.async {
                if granted {
                    self?.initializeCamera()
                } else {
                    self?.setupCamera()
                }
            }
        }
    }
    
    private func initializeCamera() {
        captureSession = AVCaptureSession()
        guard let session = captureSession, let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            return
        }
        
        currentCamera = camera
        maxZoom = camera.activeFormat.videoMaxZoomFactor
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if session.canAddInput(input) {
                session.addInput(input)
            }
            
            photoOutput = AVCapturePhotoOutput()
            if let photoOutput = photoOutput, session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
            }
            
            audioOutput = AVCaptureAudioDataOutput()
            if let audioDevice = AVCaptureDevice.default(for: .audio),
               let audioInput = try? AVCaptureDeviceInput(device: audioDevice), session.canAddInput(audioInput) {
                session.addInput(audioInput)
            }
            
            videoOutput = AVCaptureVideoDataOutput()
            videoOutput?.videoSettings = [
                        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
                    ]
            videoOutput?.alwaysDiscardsLateVideoFrames = true
            if let videoOutput = videoOutput, session.canAddOutput(videoOutput) {
                videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "videoQueue"))
                session.addOutput(videoOutput)
            }
            
            if session.canAddOutput(audioOutput) {
                audioOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "audioQueue"))
                session.addOutput(audioOutput)
            }
            
            previewLayer = AVCaptureVideoPreviewLayer(session: session)
            previewLayer?.videoGravity = .resizeAspectFill
            previewLayer?.frame = bounds
            
            if let previewLayer = previewLayer {
                layer.addSublayer(previewLayer)
            }
            
            flutterApi.initialized { result in
                switch result {
                case .success(()):
                    print("send ok")
                case .failure(let error):
                    print("error: \(error)")
                }
            }
            
            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
                self.lockOrientation()
            }
        } catch {
            print("Error setup camera: \(error)")
        }
    }
    
    func setVolume() {
        volumnView.frame = CGRect(x: -1000, y: -1000, width: 1, height: 1)
        volumnView.showsRouteButton = false
        UIApplication.shared.keyWindow?.insertSubview(volumnView, at: 0)
        
        guard let slider = volumnView.subviews.first(where: { $0 is UISlider }) as? UISlider else {
            return
        }
        
        slider.value = initialVolumn
    }
    
    func removeVolumnView() {
        volumnObserver?.invalidate()
        volumnView?.removeFromSuperview()
        volumnView = nil
        do {
            try audioSession.setActive(false)
        } catch {
            print("Error activating audio session: \(error)")
        }
    }
    
    func setupVolumnView() {
        volumnView = MPVolumeView(frame: .zero)
        volumnView.isHidden = true
        UIApplication.shared.windows.first?.addSubview(volumnView)
        
        do {
            try audioSession.setActive(true)
        } catch {
            print("Error activating audio session: \(error)")
        }
        
        setVolume()
        
        volumnObserver = audioSession.observe(\.outputVolume, options: [.new]) { [weak self] session, change in
            guard let newVolume: Float = change.newValue as? Float else { return }
            if abs(newVolume - (self?.initialVolumn ?? 0.0)) < 0.001 {
                return
            }
            self?.capturePhoto {
                path in
                if path != nil {
                    self?.flutterApi.imageCaptured(imagePath: path) {
                        status in
                        switch status {
                        case .success(()):
                            print("send ok")
                        case .failure(let err):
                            print("send error: \(err)")
                        }
                    }
                }
            }
            self?.setVolume()
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
    }
    
    private func lockOrientation() {
        if let connection = videoOutput?.connection(with: .video),
           connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        if let connection = previewLayer?.connection, connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        UIDevice.current.setValue(UIInterfaceOrientation.portrait.rawValue, forKey: "orientation")
    }
    
    // MARK: func
    func switchCamera(completion: @escaping (Bool) -> Void) {
        guard let session = captureSession else {
            return completion(false)
        }
        let newPosition: AVCaptureDevice.Position = currentCamera?.position == .back ? .front : .back
        
        guard let newCam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: newPosition) else {
            return completion(false)
        }
        
        session.beginConfiguration()
        if let input = session.inputs.first {
            session.removeInput(input)
        }
        do {
            let newInput = try AVCaptureDeviceInput(device: newCam)
            if session.canAddInput(newInput) {
                session.addInput(newInput)
                currentCamera = newCam
                maxZoom = newCam.activeFormat.videoMaxZoomFactor
                session.commitConfiguration()
                return completion(true)
            } else {
                session.commitConfiguration()
                return completion(false)
            }
        } catch {
            session.commitConfiguration()
            return completion(false)
        }
    }
    
    // MARK: capture settings
    private var imageQuality: Double = 1.0
    private var res: CMVideoDimensions = CMVideoDimensions(width: 1080, height: 720)
    
    func setImageQuality(value: Double) {
        imageQuality = value
    }
    
    private var currentFlash: FlashMode = .off
    func setFlashMode(flashModel: FlashMode) {
        currentFlash = flashModel
        guard let currentCamera = currentCamera else {
            return
        }
        if !currentCamera.hasFlash {
            return
        }
        do {
            try currentCamera.lockForConfiguration()
            switch flashModel {
            case .off:
                currentCamera.flashMode = .off
                if currentCamera.hasTorch {
                    currentCamera.torchMode = .off
                }
            case .on:
                currentCamera.flashMode = .on
            case .auto:
                currentCamera.flashMode = .auto
            case .torch:
                if currentCamera.hasTorch {
                    currentCamera.torchMode = .on
                }
            }
            try currentCamera.unlockForConfiguration()
        } catch {
            print("can not change flash \(error)")
        }
    }
    
    func setZoom(zoom: Double) {
        guard let camera = currentCamera else {
            return
        }
        let zoomFactor = CGFloat(zoom)
        if zoomFactor >= 1.0 && zoomFactor <= maxZoom {
            do {
                try camera.lockForConfiguration()
                camera.videoZoomFactor = zoomFactor
                camera.unlockForConfiguration()
            } catch {
                print("can not set zoom \(error)")
            }
        }
    }
    
    func hasFlash() -> Bool {
        guard let camera = currentCamera else {
            return false
        }
        return camera.hasFlash
    }
    
    func getMaxResolution() -> CMVideoDimensions? {
        var maxResolution: CMVideoDimensions?
        
        guard let device = currentCamera else {
            return nil
        }
        
        for format in device.formats {
            let description = format.formatDescription
            let dimensions = CMVideoFormatDescriptionGetDimensions(description)
            
            if let currentMax = maxResolution {
                if dimensions.width * dimensions.height > currentMax.width * currentMax.height {
                    maxResolution = dimensions
                }
            } else {
                maxResolution = dimensions
            }
        }
        if let maxResolution = maxResolution {
            res = maxResolution
        }
        return maxResolution
    }
    
    func resumeCamera() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.startRunning()
        }
    }
    
    func pauseCamera() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.stopRunning()
        }
    }
    
    func setResolutionQuality(quality: ResolutionQuality) {
        let osQuality = quality.preset
        
        guard let captureSession = captureSession else {
            print("captureSession nil")
            return
        }
        if captureSession.canSetSessionPreset(osQuality) {
            captureSession.sessionPreset = osQuality
        } else {
            print("canSetSessionPreset false")
            captureSession.sessionPreset = .high
        }
    }
    
    private var photoCaptureDelegate: Photo2CaptureDelegate? = nil
    
    func capturePhoto(completion: @escaping (String?) -> Void) {
        guard let photoOutput = photoOutput else {
            completion(nil)
            return
        }
        
        let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        if photoOutput.availablePhotoCodecTypes.contains(.jpeg) {
            print("avaliable")
        }
        settings.flashMode = currentFlash.mode
        
        let newWidth = Int32(Double(res.width) * imageQuality)
        let newHeight = Int32(Double(res.height) * imageQuality)
        let newRes = CMVideoDimensions(width: newWidth, height: newHeight)
        self.photoCaptureDelegate = Photo2CaptureDelegate(imageSettings: newRes, completion: completion)
        photoOutput.capturePhoto(with: settings, delegate: self.photoCaptureDelegate!)
    }
    
    private var videoURL: URL? = nil
    
    func startRecording() -> Bool {
        guard !isRecording else {
            print("⚠️ Already recording")
            return false
        }
        
        guard let videoOutput = videoOutput else {
            print("❌ Video output not available")
            return false
        }
        
        isRecording = true
        let path = FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HH-mm-ss-SSS"
        let timestamp = formatter.string(from: Date())
        videoURL = path.appendingPathComponent("VID_\(timestamp).mp4")
        
        try? FileManager.default.removeItem(at: videoURL!)
        
        do {
            assetWriter = try AVAssetWriter(outputURL: videoURL!, fileType: .mp4)
            
            let videoSettings: [String:Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: 720,
                AVVideoHeightKey: 1280,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: 4_000_000,
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
                ],
            ]
            
            videoWriterInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            videoWriterInput?.expectsMediaDataInRealTime = true
            
            guard let writer = assetWriter else {
                isRecording = false
                return false
            }
            
            if let videoWriterInput = videoWriterInput,
               writer.canAdd(videoWriterInput) {
                writer.add(videoWriterInput)
                
                // Setup pixel buffer adaptor for better video processing
                let pixelBufferAttributes: [String: Any] = [
                    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                    kCVPixelBufferWidthKey as String: 720,
                    kCVPixelBufferHeightKey as String: 1280,
                    kCVPixelFormatOpenGLESCompatibility as String: true
                ]
                pixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(
                    assetWriterInput: videoWriterInput,
                    sourcePixelBufferAttributes: pixelBufferAttributes
                )
            }
            
            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVNumberOfChannelsKey: 1,
                AVSampleRateKey: 44100,
                AVEncoderBitRateKey: 64000
            ]
            
            audioWriterInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            audioWriterInput?.expectsMediaDataInRealTime = true
            
            if let audioWriterInput = audioWriterInput,
               writer.canAdd(audioWriterInput) {
                writer.add(audioWriterInput)
            }
            writer.startWriting()
            return true
        } catch {
            print("error create AVAssetWriter: \(error)")
            isRecording = false
            return false
        }
        
        //        self.videoRecordingDelegate = Video2RecordingDelegate()
        //        videoOutput.startRecording(to: videoURL, recordingDelegate: self.videoRecordingDelegate!)
        return true
    }
    
    func stopRecording(completion: @escaping (String?) -> Void) {
        guard isRecording else {
            print("⚠️ Not currently recording")
            completion(nil)
            return
        }
        
        isRecording = false
        //        guard let videoOutput = videoOutput else {
        //            completion(nil)
        //            return
        //        }
        //
        //        self.videoRecordingDelegate?.completion = completion
        //        videoOutput.stopRecording()
        
        print("stop recording =======")
        
        if assetWriter?.status == .writing {
            videoWriterInput?.markAsFinished()
            audioWriterInput?.markAsFinished()
            
            assetWriter?.finishWriting { [weak self] in
                guard let self = self else {
                    completion(nil)
                    return
                }
                print("success recording: \(self.videoURL?.absoluteString)")
                DispatchQueue.main.async {
                    completion(self.videoURL?.absoluteString)
                }
                self.assetWriter = nil
                self.videoWriterInput = nil
                self.audioWriterInput = nil
                self.sessionAtSourceTime = nil
            }
        } else {
            assetWriter?.cancelWriting()
            completion(nil)
        }
    }
    
    func release() {
        captureSession?.stopRunning()
        captureSession = nil
        previewLayer?.removeFromSuperlayer()
        previewLayer = nil
        photoOutput = nil
        videoOutput = nil
        currentCamera = nil
    }
    
    private var sessionAtSourceTime: CMTime?
}

extension Camera2View: AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard isRecording,
              let writer = assetWriter else {
            return
        }
        guard CMSampleBufferDataIsReady(sampleBuffer) else { return }
        
        // Handle video orientation
        if output is AVCaptureVideoDataOutput {
            switch UIDevice.current.orientation {
            case .landscapeRight:
                connection.videoOrientation = .landscapeLeft
            case .landscapeLeft:
                connection.videoOrientation = .landscapeRight
            case .portrait:
                connection.videoOrientation = .portrait
            case .portraitUpsideDown:
                connection.videoOrientation = .portraitUpsideDown
            default:
                connection.videoOrientation = .portrait
            }
        }
        
        if writer.status == .writing && sessionAtSourceTime == nil {
            sessionAtSourceTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            writer.startSession(atSourceTime: sessionAtSourceTime!)
            print("✅ Started session at \(CMTimeGetSeconds(sessionAtSourceTime!))s")
        }
        
        if writer.status == .failed {
            print("❌ Writer failed: \(writer.error?.localizedDescription ?? "unknown")")
            return
        }
        
        if output is AVCaptureVideoDataOutput,
           let input = videoWriterInput,
           input.isReadyForMoreMediaData {
            input.append(sampleBuffer)
        }
        
        if output is AVCaptureAudioDataOutput,
           let input = audioWriterInput,
           input.isReadyForMoreMediaData {
            input.append(sampleBuffer)
        }
    }
}

class Photo2CaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (String?) -> Void
    private let imageSettings: CMVideoDimensions
    
    init(imageSettings: CMVideoDimensions, completion: @escaping (String?) -> Void) {
        self.imageSettings = imageSettings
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
        
        let documentsPath = FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = formatter.string(from: Date())
        let imageURL = documentsPath.appendingPathComponent("IMG_\(timestamp).jpg")
        
        if let image = UIImage(data: imageData),
           let newImageData = image.scaled(by: imageSettings) {
            do {
                try newImageData.write(to: imageURL)
                completion(imageURL.path)
            } catch {
                completion(nil)
            }
        } else {
            completion(nil)
        }
        
    }
}
