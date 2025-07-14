import 'package:flutter/services.dart';

class CameraController {
  final int viewId;
  final MethodChannel _channel;

  CameraController(this.viewId)
    : _channel = const MethodChannel('hd_camera_controller');

  /// Focus the camera at the specified point
  /// [x] and [y] are normalized coordinates (0.0 to 1.0)
  Future<void> focus(double x, double y) async {
    try {
      await _channel.invokeMethod('focus', {'viewId': viewId, 'x': x, 'y': y});
    } on PlatformException catch (e) {
      throw CameraException('focus', e.message);
    }
  }

  /// Capture a photo
  /// Returns the path to the captured image
  Future<String> capturePhoto() async {
    try {
      final String? imagePath = await _channel.invokeMethod('capturePhoto', {
        'viewId': viewId,
      });
      if (imagePath == null) {
        throw CameraException('capturePhoto', 'Failed to capture photo');
      }
      return imagePath;
    } on PlatformException catch (e) {
      throw CameraException('capturePhoto', e.message);
    }
  }

  /// Start recording video
  Future<void> startRecording() async {
    try {
      await _channel.invokeMethod('startRecording', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('startRecording', e.message);
    }
  }

  /// Stop recording video
  /// Returns the path to the recorded video
  Future<String> stopRecording() async {
    try {
      final String? videoPath = await _channel.invokeMethod('stopRecording', {
        'viewId': viewId,
      });
      if (videoPath == null) {
        throw CameraException('stopRecording', 'Failed to stop recording');
      }
      return videoPath;
    } on PlatformException catch (e) {
      throw CameraException('stopRecording', e.message);
    }
  }

  /// Switch between front and back cameras
  Future<void> switchCamera() async {
    try {
      await _channel.invokeMethod('switchCamera', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('switchCamera', e.message);
    }
  }

  /// Set flash mode
  /// [mode] can be 'off', 'on', 'auto', or 'torch'
  Future<void> setFlashMode(FlashMode mode) async {
    try {
      await _channel.invokeMethod('setFlashMode', {
        'viewId': viewId,
        'mode': mode.name,
      });
    } on PlatformException catch (e) {
      throw CameraException('setFlashMode', e.message);
    }
  }

  /// Get current flash mode
  Future<FlashMode> getFlashMode() async {
    try {
      final String? mode = await _channel.invokeMethod('getFlashMode', {
        'viewId': viewId,
      });
      return FlashMode.values.firstWhere(
        (e) => e.name == mode,
        orElse: () => FlashMode.auto,
      );
    } on PlatformException catch (e) {
      throw CameraException('getFlashMode', e.message);
    }
  }

  /// Set zoom level
  /// [zoom] should be between 1.0 and maximum zoom level
  Future<void> setZoom(double zoom) async {
    try {
      await _channel.invokeMethod('setZoom', {'viewId': viewId, 'zoom': zoom});
    } on PlatformException catch (e) {
      throw CameraException('setZoom', e.message);
    }
  }

  /// Get current zoom level
  Future<double> getZoom() async {
    try {
      final double? zoom = await _channel.invokeMethod('getZoom', {
        'viewId': viewId,
      });
      return zoom ?? 1.0;
    } on PlatformException catch (e) {
      throw CameraException('getZoom', e.message);
    }
  }

  /// Get maximum zoom level
  Future<double> getMaxZoom() async {
    try {
      final double? maxZoom = await _channel.invokeMethod('getMaxZoom', {
        'viewId': viewId,
      });
      return maxZoom ?? 1.0;
    } on PlatformException catch (e) {
      throw CameraException('getMaxZoom', e.message);
    }
  }

  /// Check if camera is recording
  Future<bool> isRecording() async {
    try {
      final bool? recording = await _channel.invokeMethod('isRecording', {
        'viewId': viewId,
      });
      return recording ?? false;
    } on PlatformException catch (e) {
      throw CameraException('isRecording', e.message);
    }
  }

  /// Dispose the controller
  Future<void> dispose() async {
    try {
      await _channel.invokeMethod('dispose', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('dispose', e.message);
    }
  }

  /// Start image stream for real-time image processing
  Future<void> startImageStream() async {
    try {
      await _channel.invokeMethod('startImageStream', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('startImageStream', e.message);
    }
  }

  /// Stop image stream
  Future<void> stopImageStream() async {
    try {
      await _channel.invokeMethod('stopImageStream', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('stopImageStream', e.message);
    }
  }

  /// Check if image stream is active
  Future<bool> isImageStreamActive() async {
    try {
      final bool? active = await _channel.invokeMethod('isImageStreamActive', {
        'viewId': viewId,
      });
      return active ?? false;
    } on PlatformException catch (e) {
      throw CameraException('isImageStreamActive', e.message);
    }
  }

  /// Set target resolution for camera
  Future<void> setTargetResolution(int width, int height) async {
    try {
      await _channel.invokeMethod('setTargetResolution', {
        'viewId': viewId,
        'width': width,
        'height': height,
      });
    } on PlatformException catch (e) {
      throw CameraException('setTargetResolution', e.message);
    }
  }
}

enum FlashMode { off, on, auto, torch, screen }

class CameraException implements Exception {
  final String code;
  final String? message;

  CameraException(this.code, [this.message]);

  @override
  String toString() {
    return 'CameraException($code, $message)';
  }
}
