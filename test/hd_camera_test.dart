import 'package:flutter_test/flutter_test.dart';
import 'package:hd_camera/hd_camera.dart';
import 'package:hd_camera/hd_camera_platform_interface.dart';
import 'package:hd_camera/hd_camera_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockHdCameraPlatform
    with MockPlatformInterfaceMixin
    implements HdCameraPlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final HdCameraPlatform initialPlatform = HdCameraPlatform.instance;

  test('$MethodChannelHdCamera is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelHdCamera>());
  });

  test('getPlatformVersion', () async {
    HdCamera hdCameraPlugin = HdCamera();
    MockHdCameraPlatform fakePlatform = MockHdCameraPlatform();
    HdCameraPlatform.instance = fakePlatform;

    expect(await hdCameraPlugin.getPlatformVersion(), '42');
  });
}
