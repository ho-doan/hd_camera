import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'hd_camera_method_channel.dart';

abstract class HdCameraPlatform extends PlatformInterface {
  /// Constructs a HdCameraPlatform.
  HdCameraPlatform() : super(token: _token);

  static final Object _token = Object();

  static HdCameraPlatform _instance = MethodChannelHdCamera();

  /// The default instance of [HdCameraPlatform] to use.
  ///
  /// Defaults to [MethodChannelHdCamera].
  static HdCameraPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [HdCameraPlatform] when
  /// they register themselves.
  static set instance(HdCameraPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
