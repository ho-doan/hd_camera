import 'hd_camera_platform_interface.dart';
export 'hd_camera_widget.dart';
export 'camera_controller.dart';

class HdCamera {
  Future<String?> getPlatformVersion() {
    return HdCameraPlatform.instance.getPlatformVersion();
  }
}
