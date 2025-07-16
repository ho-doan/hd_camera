import Flutter
import UIKit
import AVFoundation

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
        let mode = args["mode"] as? String ?? "auto"
        cameraView.setFlashMode(mode: mode) { success in
            if success {
                result(nil)
            } else {
                result(FlutterError(code: "SET_FLASH_FAILED", message: "Failed to set flash mode", details: nil))
            }
        }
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
