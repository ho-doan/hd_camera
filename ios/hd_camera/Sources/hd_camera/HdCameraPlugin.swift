import Flutter
import UIKit

public class HdCameraPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "hd_camera", binaryMessenger: registrar.messenger())
    let instance = HdCameraPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
    
    // Register the camera controller plugin
    CameraControllerPlugin.register(with: registrar)
    
    // Register the camera view factory
    let cameraViewFactory = CameraNativeViewFactory(messenger: registrar.messenger())
    registrar.register(cameraViewFactory, withId: "hd_camera_view")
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
