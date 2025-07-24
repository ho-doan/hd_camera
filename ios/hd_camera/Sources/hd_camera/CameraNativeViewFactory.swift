import Flutter
import UIKit
import AVFoundation
import MediaPlayer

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
        cameraView.setViewId(id: Int(viewIdentifier), controller: controller, messenger: messenger)
        
        // Initialize camera view with parameters if provided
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

class CameraView: UIView {
    
    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var photoOutput: AVCapturePhotoOutput?
    private var videoOutput: AVCaptureMovieFileOutput?
    private var currentCamera: AVCaptureDevice?
    private var _isRecording = false
    private var currentZoom: CGFloat = 1.0
    private var maxZoom: CGFloat = 1.0
    private var currentFlashMode: FlashMode = .off
    private var viewId: Int = 0
    private var controllerPlugin: CameraControllerPlugin?
    private var videoQuality: String = "FHD"
    
    // MARK: for volumn capture
    private var audioSession = AVAudioSession.sharedInstance()
    private var volumeObserver: NSKeyValueObservation?
    private let initialVolume: Float = 0.5
    private var volumeView: MPVolumeView!
    var volumeButtonCaptureEnabled: Bool = false
    
    private var controllerImpl: CameraControllerImpl?
    
    // MARK: for capture
    private var photoCaptureDelegate: PhotoCaptureDelegate? = nil
    
    // MARK: for record
    private var videoRecordingDelegate: VideoRecordingDelegate? = nil
    
    private var completion: ((String?) -> Void)? = nil
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupCamera()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupCamera()
    }
    
    func setViewId(id: Int, controller: CameraControllerPlugin, messenger: FlutterBinaryMessenger) {
        viewId = id
        controllerPlugin = controller
        controller.registerCameraView(viewId: id, cameraView: self, messenger: messenger)
        controllerImpl = CameraControllerImpl(message: messenger, viewId: id, cameraView: self)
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
        setupVolumeView()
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
                print("setup photoOutput ok")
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
    
    func setVolume() {
        volumeView.frame = CGRect(x: -1000, y: -1000, width: 1, height: 1)
        volumeView.showsRouteButton = false
        UIApplication.shared.keyWindow?.insertSubview(volumeView, at: 0)
        
        guard let slider = volumeView.subviews.first(where: { $0 is UISlider }) as? UISlider else {
            return
        }
        
        slider.value = initialVolume
    }
    
    private func setupVolumeView() {
        volumeView = MPVolumeView(frame: .zero)
        volumeView.isHidden = true
        UIApplication.shared.windows.first?.addSubview(volumeView)
        
        do {
            try audioSession.setActive(true)
        } catch {
            print("Error activating audio session: \(error)")
        }
        
        setVolume()
        
        volumeObserver = audioSession.observe(\.outputVolume, options: [.new]) { [weak self] session, change in
            guard let newVolume: Float = change.newValue as? Float else { return }
            if abs(newVolume - (self?.initialVolume ?? 0.0)) < 0.001 {
                return
            }
            if self?.volumeButtonCaptureEnabled ?? false {
                self?.capturePhoto {
                    path in
                    if path != nil {
                        self?.controllerImpl?.buttonEvent.success(path: path!)
                    }
                }
                self?.setVolume()
            }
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
        
        let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        if photoOutput.availablePhotoCodecTypes.contains(.jpeg) {
            print("avaliable")
        }
        settings.flashMode = flashModeFromEnumX(currentFlashMode)
        
        self.completion = completion
        self.photoCaptureDelegate = PhotoCaptureDelegate { [weak self] path in
            self?.completion?(path)
            self?.completion = nil
            self?.photoCaptureDelegate = nil
        }
        photoOutput.capturePhoto(with: settings, delegate: self.photoCaptureDelegate!)
    }
    
    func startRecording(completion: @escaping (Bool) -> Void) {
        guard let videoCapture = videoOutput else { return completion(false) }
        // Tạo file output
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HH-mm-ss-SSS"
        let timestamp = formatter.string(from: Date())
        let videoURL = documentsPath.appendingPathComponent("VID_\(timestamp).mp4")
        
        self.videoRecordingDelegate =  VideoRecordingDelegate {[weak self] path in
            self?.completion?(path)
            self?.completion = nil
            self?.videoRecordingDelegate = nil
        }
        videoCapture.startRecording(to: videoURL, recordingDelegate: self.videoRecordingDelegate!)
        self._isRecording = true
        completion(true)
    }
    
    func stopRecording(completion: @escaping (String?) -> Void) {
        guard let videoOutput = videoOutput, _isRecording else {
            completion(nil)
            return
        }
        self.completion = completion
        videoOutput.stopRecording()
        _isRecording = false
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
    
    func setFlashMode(mode: FlashMode, completion: @escaping (Bool) -> Void) {
        currentFlashMode = mode
        do {
            if mode == .torch {
                try currentCamera?.lockForConfiguration()
                currentCamera?.torchMode = .on
                try currentCamera?.setTorchModeOn(level: 1.0)
                currentCamera?.unlockForConfiguration()
            } else if currentCamera?.torchMode != .off {
                try currentCamera?.lockForConfiguration()
                currentCamera?.torchMode = .off
                currentCamera?.unlockForConfiguration()
            }
        } catch {
            print("err flash \(error)")
        }
        completion(true)
    }
    
    func getFlashMode() -> FlashMode {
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
        return _isRecording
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
        
        return maxResolution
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
    
    private func flashModeFromEnumX(_ mode: FlashMode) -> AVCaptureDevice.FlashMode {
        switch mode {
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
    
    func setVideoQuality(_ quality: String) {
        self.videoQuality = quality
    }
}

func presetFromQuality(_ quality: String) -> AVCaptureSession.Preset {
    switch quality.uppercased() {
    case "SD":
        return .vga640x480
    case "HD":
        return .hd1280x720
    case "FHD":
        return .hd1920x1080
    case "UHD":
        if #available(iOS 9.0, *) {
            return .hd4K3840x2160
        } else {
            return .hd1920x1080
        }
    case "LOWEST":
        return .cif352x288
    default:
        return .hd1920x1080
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
        
        let documentsPath = FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let timestamp = formatter.string(from: Date())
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
    private var completion: ((String?) -> Void)? = nil
    
    init(completion: @escaping (String?) -> Void) {
        self.completion = completion
    }
    
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        if error != nil {
            completion?(nil)
        } else {
            completion?(outputFileURL.path)
        }
    }
}

enum ResolutionPreset: String {
    case low = "LOW"
    case medium = "MEDIUM"
    case high = "HIGH"
    case veryHigh = "VERY_HIGH"
    case ultraHigh = "ULTRA_HIGH"
    case max = "MAX"
    
    var avPreset: AVCaptureSession.Preset {
        switch self {
        case .low: return .vga640x480
        case .medium: return .hd1280x720
        case .high: return .hd1920x1080
        case .veryHigh: return .hd1920x1080 // iOS không có 2K, dùng FHD
        case .ultraHigh: if #available(iOS 9.0, *) { return .hd4K3840x2160 } else { return .hd1920x1080 }
        case .max: return .photo
        }
    }
}

extension CameraView {
    func setResolutionPreset(_ preset: ResolutionPreset) {
        let avPreset = preset.avPreset
        if let session = captureSession, session.canSetSessionPreset(avPreset) {
            session.beginConfiguration()
            session.sessionPreset = avPreset
            session.commitConfiguration()
        }
    }
    
    func setTargetResolution(width: Int, height: Int) {
        let presets: [(ResolutionPreset, CGSize)] = [
            (.low, CGSize(width: 640, height: 480)),
            (.medium, CGSize(width: 1280, height: 720)),
            (.high, CGSize(width: 1920, height: 1080)),
            (.ultraHigh, CGSize(width: 3840, height: 2160))
        ]
        let target = CGSize(width: width, height: height)
        let closest = presets.min(by: { abs($0.1.width * $0.1.height - target.width * target.height) < abs($1.1.width * $1.1.height - target.width * target.height) })?.0 ?? .medium
        setResolutionPreset(closest)
    }
    
//    func setVideoQuality(_ quality: String) {
//        if let preset = ResolutionPreset(rawValue: quality.uppercased()) {
//            setResolutionPreset(preset)
//        }
//    }
    
    func getCurrentResolutionPreset() -> ResolutionPreset {
        // Dựa vào sessionPreset hiện tại
        guard let session = captureSession else { return .medium }
        switch session.sessionPreset {
        case .vga640x480: return .low
        case .hd1280x720: return .medium
        case .hd1920x1080: return .high
        case .hd4K3840x2160: return .ultraHigh
        case .photo: return .max
        default: return .medium
        }
    }
    
    func getAvailableResolutions() -> [ResolutionPreset] {
        // iOS chỉ hỗ trợ các preset cố định
        var presets: [ResolutionPreset] = [.low, .medium, .high]
        if #available(iOS 9.0, *) {
            presets.append(.ultraHigh)
        }
        presets.append(.max)
        return presets
    }
}

extension CameraView {
    func pauseCamera(completion: @escaping (Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.stopRunning()
        }
        completion(true)
    }
    func resumeCamera(completion: @escaping (Bool) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.startRunning()
        }
        completion(true)
    }
    func isPaused() -> Bool {
        return !(captureSession?.isRunning ?? false)
    }
}

extension CameraView {
    // Lấy kích thước preset hiện tại
    func getCurrentResolution() -> CGSize {
        let preset = getCurrentResolutionPreset()
        switch preset {
        case .low: return CGSize(width: 640, height: 480)
        case .medium: return CGSize(width: 1280, height: 720)
        case .high, .veryHigh: return CGSize(width: 1920, height: 1080)
        case .ultraHigh: return CGSize(width: 3840, height: 2160)
        case .max: return CGSize(width: 4032, height: 3024) // tuỳ thiết bị
        }
    }

    // Dummy cho image stream (iOS không hỗ trợ trực tiếp như Android)
    func startImageStream(callback: @escaping (CMSampleBuffer) -> Void) {
        // Cần cài đặt thêm AVCaptureVideoDataOutput nếu muốn stream frame
    }
    func stopImageStream() {
        // Ngắt stream frame
    }
    func isImageStreamActive() -> Bool {
        // Trả về trạng thái stream
        return false
    }

    func enableVolumeButtonCapture() {
        self.volumeButtonCaptureEnabled = true
    }
    func disableVolumeButtonCapture() {
        self.volumeButtonCaptureEnabled = false
    }
    func isVolumeButtonCaptureEnabled() -> Bool {
        return volumeButtonCaptureEnabled
    }

    // Dummy cho auto-flash/brightness threshold (cần cài đặt thêm nếu muốn)
    func setBrightnessThreshold(_ threshold: Double) {
        // Chưa hỗ trợ trên iOS
    }
}
