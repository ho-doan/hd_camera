import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'hd_camera_platform_interface.dart';

/// An implementation of [HdCameraPlatform] that uses method channels.
class MethodChannelHdCamera extends HdCameraPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('hd_camera');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
