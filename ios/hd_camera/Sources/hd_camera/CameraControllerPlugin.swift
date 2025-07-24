import Flutter
import UIKit
import AVFoundation

class ButtonEvent: OnChangedStreamHandler{
    private var eventSink: PigeonEventSink<Any>? = nil
    
    func hasEvent()->Bool{
        return eventSink != nil
    }
    
    override func onListen(withArguments arguments: Any?, sink: PigeonEventSink<Any>) {
        eventSink = sink
    }
    
    override func onCancel(withArguments arguments: Any?) {
        eventSink = nil
    }
    
    func success(path: String){
        eventSink?.success(path)
    }
    
    func error(err: String, message: String? = nil){
        eventSink?.error(code: "ERROR", message: err, details: message)
    }
}

class CameraStateEvent: OnChangedStreamHandler{
    private var eventSink: PigeonEventSink<Any>? = nil
    
    func hasEvent()->Bool{
        return eventSink != nil
    }
    
    override func onListen(withArguments arguments: Any?, sink: PigeonEventSink<Any>) {
        eventSink = sink
    }
    
    override func onCancel(withArguments arguments: Any?) {
        eventSink = nil
    }
    
    func success(state: CameraState){
        eventSink?.success(state)
    }
    
    func error(err: String, message: String? = nil){
        eventSink?.error(code: "ERROR", message: err, details: message)
    }
}

class CameraControllerImpl : CameraControllerHostApi{
    private let viewId: Int
    private let view: CameraView
    private let message: FlutterBinaryMessenger
    init(message: FlutterBinaryMessenger, viewId:Int, cameraView: CameraView) {
        self.view = cameraView
        self.viewId = viewId
        self.message = message
        CameraControllerHostApiSetup.setUp(binaryMessenger: message, api: self, messageChannelSuffix: "\(viewId)")
    }
    
    private var state = CameraState(isRecording: false, isPaused: false, currentZoom: 1, maxZoom: 1, currentFlashMode: .off, viewId: -1, isImageStreamActive: false, isVolumeButtonCaptureEnabled: false, brightnessThreshold: 0.3, isRecordingVideo: false)
    
    let buttonEvent: ButtonEvent = ButtonEvent()
    private let stateEvent: CameraStateEvent = CameraStateEvent()
    
    func getCameraState() throws -> CameraState {
        return state
    }
    
    func initialize(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        do {
            OnChangedStreamHandler.register(with: message, instanceName: "\(viewId).volume", streamHandler: buttonEvent)
            OnChangedStreamHandler.register(with: message, instanceName: "\(viewId).camera", streamHandler: stateEvent)
            completion(Result.success(MessageData(code: .success)))
        } catch {
            completion(Result.failure(error))
        }
    }
    
    func dispose(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.release()
        completion(Result.success(MessageData(code: .success)))
    }
    
    func setVideoQuality(videoQuality: ResolutionQuality, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func startRecording(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.startRecording{
            success in
            if success {
                completion(Result.success(MessageData(code: .success)))
            }else{
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func stopRecording(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.stopRecording{
            path in
            if path != nil {
                completion(Result.success(MessageData(code: .success, data: path)))
            }else{
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func capturePhoto(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.capturePhoto {
            path in
            if path != nil {
                completion(Result.success(MessageData(code: .success, data: path!)))
            } else {
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func focus(x: Double, y: Double, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func setFlashMode(flashMode: FlashMode, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.setFlashMode(mode: flashMode) {
            success in
            if success {
                completion(Result.success(MessageData(code: .success)))
            }else{
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func setResolutionPreset(resolutionPreset: ResolutionPresetEnum, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func setResolutionQuality(resolutionQuality: ResolutionQuality, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func switchCamera(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.switchCamera{
            success in
            if success {
                completion(Result.success(MessageData(code: .success)))
            } else {
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func setZoom(zoom: Double, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.setZoom(zoom: zoom) {
            success in
            if success {
                completion(Result.success(MessageData(code: .success)))
            } else {
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func getZoom(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        completion(Result.success(MessageData(code: .success, data: view.getZoom())))
    }
    
    func getMaxZoom(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        completion(Result.success(MessageData(code: .success, data: view.getMaxZoom())))
    }
    
    func getFlashMode(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        completion(Result.success(MessageData(code: .success, data: view.getFlashMode())))
    }
    
    func getResolutionPreset(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func getResolutionQuality(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func pauseCamera(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.pauseCamera {
            success in
            if success {
                completion(Result.success(MessageData(code: .success)))
            } else {
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func resumeCamera(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.resumeCamera {
            success in
            if success {
                completion(Result.success(MessageData(code: .success)))
            } else {
                completion(Result.success(MessageData(code: .error)))
            }
        }
    }
    
    func setTargetResolution(width: Int64, height: Int64, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func isPaused(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        completion(Result.success(MessageData(code: .success, data: view.isPaused())))
    }
    
    func getMaxResolution(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        let res: CMVideoDimensions? = view.getMaxResolution()
        if res == nil {
            completion(Result.success(MessageData(code: .error, message: "GET_MAX_RESOLUTION_FAILED")))
            return
        }
        completion(Result.success(MessageData(code: .success, data: ResolutionPresetModel(width: Int64(res!.width), height: Int64(res!.height)))))
    }
    
    func getAvailableResolutions(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func getAvailableResolutionQualities(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func getAvailableFlashModes(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func enableVolumeButtonCapture(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.enableVolumeButtonCapture()
        completion(Result.success(MessageData(code: .success)))
    }
    
    func disableVolumeButtonCapture(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        view.disableVolumeButtonCapture()
        completion(Result.success(MessageData(code: .success)))
    }
    
    func debugResolutionMatching(width: Int64, height: Int64, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func isVolumeButtonCaptureEnabled(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        completion(Result.success(MessageData(code: .success, data: view.isVolumeButtonCaptureEnabled())))
    }
    
    func setBrightnessThreshold(brightnessThreshold: Double, completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func getBrightnessThreshold(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func startImageStream(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    func stopImageStream(completion: @escaping (Result<MessageData, any Error>) -> Void) {
        print("do not change")
    }
    
    
}

class CameraControllerPlugin: NSObject {
    private var cameraViews: [Int: CameraView] = [:]
    
    func registerCameraView(viewId: Int, cameraView: CameraView, messenger: FlutterBinaryMessenger) {
        FlutterMethodChannel(name: "hd_camera_controller", binaryMessenger: messenger).setMethodCallHandler(handle)
        FlutterMethodChannel(name: "hd_camera_flutter_\(viewId)", binaryMessenger: messenger).invokeMethod("onInitialized", arguments: nil)
        
        cameraViews[viewId] = cameraView
        print("viewId = \(viewId) \(cameraViews[viewId] != nil)")
    }
    
    func unregisterCameraView(viewId: Int) {
        cameraViews.removeValue(forKey: viewId)
    }
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let viewId = args["viewId"] as? Int else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "viewId is required", details: nil))
            return
        }
        print("viewId = \(viewId) \(cameraViews[viewId] != nil) \(cameraViews.count)")
        
        guard let cameraView = cameraViews[viewId] else {
            result(FlutterError(code: "CAMERA_NOT_FOUND", message: "Camera view not found for id: \(viewId)", details: nil))
            return
        }
        
        switch call.method {
        case "focus":
            handleFocus(args: args, result: result, cameraView: cameraView)
        case "capturePhoto":
            handleCapturePhoto(result: result, cameraView: cameraView)
        case "startRecording":
            handleStartRecording(result: result, cameraView: cameraView)
        case "stopRecording":
            handleStopRecording(result: result, cameraView: cameraView)
        case "switchCamera":
            handleSwitchCamera(result: result, cameraView: cameraView)
        case "setFlashMode":
            handleSetFlashMode(args: args, result: result, cameraView: cameraView)
        case "getFlashMode":
            handleGetFlashMode(result: result, cameraView: cameraView)
        case "setZoom":
            handleSetZoom(args: args, result: result, cameraView: cameraView)
        case "getZoom":
            handleGetZoom(result: result, cameraView: cameraView)
        case "getMaxZoom":
            handleGetMaxZoom(result: result, cameraView: cameraView)
        case "isRecording":
            handleIsRecording(result: result, cameraView: cameraView)
        case "dispose":
            handleDispose(result: result, cameraView: cameraView)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
    
    private func handleFocus(args: [String: Any], result: @escaping FlutterResult, cameraView: CameraView) {
        let x = args["x"] as? Double ?? 0.5
        let y = args["y"] as? Double ?? 0.5
        
        cameraView.focus(x: x, y: y) { success in
            if success {
                result(nil)
            } else {
                result(FlutterError(code: "FOCUS_FAILED", message: "Failed to focus camera", details: nil))
            }
        }
    }
    
    private func handleCapturePhoto(result: @escaping FlutterResult, cameraView: CameraView) {
        cameraView.capturePhoto { imagePath in
            if let imagePath = imagePath {
                result(imagePath)
            } else {
                result(FlutterError(code: "CAPTURE_FAILED", message: "Failed to capture photo", details: nil))
            }
        }
    }
    
    private func handleStartRecording(result: @escaping FlutterResult, cameraView: CameraView) {
        cameraView.startRecording { success in
            if success {
                result(nil)
            } else {
                result(FlutterError(code: "RECORDING_FAILED", message: "Failed to start recording", details: nil))
            }
        }
    }
    
    private func handleStopRecording(result: @escaping FlutterResult, cameraView: CameraView) {
        cameraView.stopRecording { videoPath in
            if let videoPath = videoPath {
                result(videoPath)
            } else {
                result(FlutterError(code: "STOP_RECORDING_FAILED", message: "Failed to stop recording", details: nil))
            }
        }
    }
    
    private func handleSwitchCamera(result: @escaping FlutterResult, cameraView: CameraView) {
        cameraView.switchCamera { success in
            if success {
                result(nil)
            } else {
                result(FlutterError(code: "SWITCH_CAMERA_FAILED", message: "Failed to switch camera", details: nil))
            }
        }
    }
    
    private func handleSetFlashMode(args: [String: Any], result: @escaping FlutterResult, cameraView: CameraView) {
//        let mode = args["mode"] as? String ?? "auto"
//        cameraView.setFlashMode(mode: mode) { success in
//            if success {
//                result(nil)
//            } else {
//                result(FlutterError(code: "SET_FLASH_FAILED", message: "Failed to set flash mode", details: nil))
//            }
//        }
    }
    
    private func handleGetFlashMode(result: @escaping FlutterResult, cameraView: CameraView) {
        let mode = cameraView.getFlashMode()
        result(mode)
    }
    
    private func handleSetZoom(args: [String: Any], result: @escaping FlutterResult, cameraView: CameraView) {
        let zoom = args["zoom"] as? Double ?? 1.0
        cameraView.setZoom(zoom: zoom) { success in
            if success {
                result(nil)
            } else {
                result(FlutterError(code: "SET_ZOOM_FAILED", message: "Failed to set zoom", details: nil))
            }
        }
    }
    
    private func handleGetZoom(result: @escaping FlutterResult, cameraView: CameraView) {
        let zoom = cameraView.getZoom()
        result(zoom)
    }
    
    private func handleGetMaxZoom(result: @escaping FlutterResult, cameraView: CameraView) {
        let maxZoom = cameraView.getMaxZoom()
        result(maxZoom)
    }
    
    private func handleIsRecording(result: @escaping FlutterResult, cameraView: CameraView) {
        let recording = cameraView.isRecording()
        result(recording)
    }
    
    private func handleDispose(result: @escaping FlutterResult, cameraView: CameraView) {
        cameraView.release()
        result(nil)
    }
}
