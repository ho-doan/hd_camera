import Flutter
import UIKit

public class HdCameraPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "hd_camera", binaryMessenger: registrar.messenger())
        let instance = HdCameraPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
        
        // Register the camera view factory
        let cameraViewFactory = CameraNativeViewFactory(messenger: registrar.messenger())
        registrar.register(cameraViewFactory, withId: "hd_camera_view")
        
        let cameraViewFactory2 = CameraNativeViewFactory2(messenger: registrar.messenger())
        registrar.register(cameraViewFactory2, withId: "hd_camera_view_2")
    }
    
    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getPlatformVersion":
            result("iOS " + UIDevice.current.systemVersion)
        default:
            result(FlutterMethodNotImplemented)
        }
    }
}
