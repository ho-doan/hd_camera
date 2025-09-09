import Flutter
import UIKit
import AVFoundation

//class CameraController2Impl : NSObject, CameraController2HostApi {
//    private let viewId: Int
//    private let view: CameraView
//    private let message: FlutterBinaryMessenger
//    init(message: FlutterBinaryMessenger, viewId:Int, cameraView: CameraView) {
//        self.view = cameraView
//        self.viewId = viewId
//        self.message = message
//        CameraController2HostApiSetup.setUp(binaryMessenger: message, api: self, messageChannelSuffix: "\(viewId)")
//    }
//}
//
//class CameraNativeViewFactory2: NSObject, FlutterPlatformViewFactory {
//    private var messenger: FlutterBinaryMessenger
//    
//    init(messenger: FlutterBinaryMessenger) {
//        self.messenger = messenger
//        super.init()
//    }
//    
//    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
//        let creationParams = args as? [String: Any]
//        return CameraNativeView(frame: frame, viewIdentifier: viewId, arguments: creationParams, binaryMessenger: messenger)
//    }
//    
//    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
//        return FlutterStandardMessageCodec.sharedInstance()
//    }
//}
//
class CameraNativeView: NSObject, FlutterPlatformView {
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
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupCamera()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupCamera()
    }
    
    func setViewId(id: Int, messenger: FlutterBinaryMessenger) {
        
    }
    
    private func setupCamera() {
        AVCaptureDevice.requestAccess(for: .video) {
            [weak self] granted in
            DispatchQueue.main.async {
                if granted {
                    
                }
            }
        }
    }
}
