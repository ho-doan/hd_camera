import 'dart:async';
import 'dart:developer' show log;

import 'package:flutter/services.dart';

class CameraController {
  final int viewId;
  final MethodChannel _channel;

  CameraController(this.viewId)
    : _channel = const MethodChannel('hd_camera_controller'),
      _flutterChannel = MethodChannel('hd_camera_flutter_$viewId'),
      _isInitialized = Completer<bool>();

  late final MethodChannel _flutterChannel;

  late final Completer<bool> _isInitialized;

  Timer? _timer;

  Future<bool> init() async {
    _timer = Timer(const Duration(milliseconds: 3000), () {
      if (!_isInitialized.isCompleted) {
        _isInitialized.complete(true);
      }
    });
    _flutterChannel.setMethodCallHandler((call) async {
      if (call.method == 'onInitialized') {
        _timer?.cancel();
        if (!_isInitialized.isCompleted) {
          _isInitialized.complete(true);
        }
      }
    });
    return _isInitialized.future;
  }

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
  /// [quality] - optional, default is VideoQuality.highest
  Future<void> startRecording({
    VideoQuality quality = VideoQuality.highest,
  }) async {
    try {
      await setVideoQuality(quality);
      await _channel.invokeMethod('startRecording', {
        'viewId': viewId,
        'quality': quality.nativeName,
      });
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
  Future<void> setTargetResolution(Size size) async {
    try {
      await _channel.invokeMethod('setTargetResolution', {
        'viewId': viewId,
        'width': size.width.toInt(),
        'height': size.height.toInt(),
      });
    } on PlatformException catch (e) {
      throw CameraException('setTargetResolution', e.message);
    }
  }

  /// Set target resolution for camera based on percentage of max resolution
  /// [widthPercent] and [heightPercent] should be between 1-100
  Future<void> setTargetResolutionByPercentage(
    int widthPercent,
    int heightPercent,
  ) async {
    try {
      await _channel.invokeMethod('setTargetResolution', {
        'viewId': viewId,
        'width': widthPercent,
        'height': heightPercent,
      });
    } on PlatformException catch (e) {
      throw CameraException('setTargetResolution', e.message);
    }
  }

  /// Pause camera operations
  /// This will stop the camera preview and unbind all use cases
  Future<void> pauseCamera() async {
    try {
      await _channel.invokeMethod('pauseCamera', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('pauseCamera', e.message);
    }
  }

  /// Resume camera operations
  /// This will restart the camera preview and rebind all use cases
  Future<void> resumeCamera() async {
    try {
      await _channel.invokeMethod('resumeCamera', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('resumeCamera', e.message);
    }
  }

  /// Check if camera is paused
  Future<bool> isPaused() async {
    try {
      final bool? paused = await _channel.invokeMethod('isPaused', {
        'viewId': viewId,
      });
      return paused ?? false;
    } on PlatformException catch (e) {
      throw CameraException('isPaused', e.message);
    }
  }

  /// Get maximum resolution supported by the current camera
  /// Returns a Map with 'width' and 'height' keys
  Future<Size> getMaxResolution() async {
    try {
      final Map<dynamic, dynamic>? resolution = await _channel.invokeMethod(
        'getMaxResolution',
        {'viewId': viewId},
      );
      if (resolution != null) {
        return Size(
          (resolution['width'] as int).toDouble(),
          (resolution['height'] as int).toDouble(),
        );
      } else {
        throw CameraException(
          'getMaxResolution',
          'Failed to get max resolution',
        );
      }
    } on PlatformException catch (e) {
      throw CameraException('getMaxResolution', e.message);
    }
  }

  /// Get current resolution preset
  Future<ResolutionPreset> getCurrentResolutionPreset() async {
    try {
      final String? presetName = await _channel.invokeMethod(
        'getCurrentResolutionPreset',
        {'viewId': viewId},
      );
      if (presetName != null) {
        return _parseResolutionPreset(presetName);
      } else {
        throw CameraException(
          'getCurrentResolutionPreset',
          'Failed to get current resolution preset',
        );
      }
    } on PlatformException catch (e) {
      throw CameraException('getCurrentResolutionPreset', e.message);
    }
  }

  ResolutionPreset _parseResolutionPreset(String name) {
    switch (name.toUpperCase()) {
      case 'VERY_HIGH':
        return ResolutionPreset.veryHigh;
      case 'ULTRA_HIGH':
        return ResolutionPreset.ultraHigh;
      default:
        return ResolutionPreset.values.firstWhere(
          (e) => e.name.toUpperCase() == name.toUpperCase(),
          orElse: () => ResolutionPreset.medium,
        );
    }
  }

  /// Get available resolution presets
  Future<List<ResolutionPreset>> getAvailableResolutions() async {
    try {
      final List<dynamic>? presetNames = await _channel.invokeMethod(
        'getAvailableResolutions',
        {'viewId': viewId},
      );
      if (presetNames != null) {
        return presetNames
            .map((name) => _parseResolutionPreset(name as String))
            .toList();
      } else {
        throw CameraException(
          'getAvailableResolutions',
          'Failed to get available resolutions',
        );
      }
    } on PlatformException catch (e) {
      throw CameraException('getAvailableResolutions', e.message);
    }
  }

  /// Set resolution preset
  Future<void> setResolutionPreset(ResolutionPreset preset) async {
    try {
      await _channel.invokeMethod('setResolutionPreset', {
        'viewId': viewId,
        'preset': preset.nativeName,
      });
    } on PlatformException catch (e) {
      throw CameraException('setResolutionPreset', e.message);
    }
  }

  /// Get current resolution setting
  /// Returns the current resolution as Size
  Future<Size> getCurrentResolution() async {
    try {
      final Map<dynamic, dynamic>? resolution = await _channel.invokeMethod(
        'getCurrentResolution',
        {'viewId': viewId},
      );
      if (resolution != null) {
        return Size(
          (resolution['width'] as int).toDouble(),
          (resolution['height'] as int).toDouble(),
        );
      } else {
        throw CameraException(
          'getCurrentResolution',
          'Failed to get current resolution',
        );
      }
    } on PlatformException catch (e) {
      throw CameraException('getCurrentResolution', e.message);
    }
  }

  /// Debug resolution settings
  Future<void> debugResolution() async {
    try {
      await _channel.invokeMethod('debugResolution', {'viewId': viewId});
    } on PlatformException catch (e) {
      throw CameraException('debugResolution', e.message);
    }
  }

  /// Debug resolution matching for specific dimensions
  Future<void> debugResolutionMatching(int width, int height) async {
    try {
      await _channel.invokeMethod('debugResolutionMatching', {
        'viewId': viewId,
        'width': width,
        'height': height,
      });
    } on PlatformException catch (e) {
      throw CameraException('debugResolutionMatching', e.message);
    }
  }

  /// Enable volume button capture
  /// Volume up/down buttons will trigger photo capture
  /// Returns a Stream that emits the path of captured photos
  Future<Stream<String>> enableVolumeButtonCapture() async {
    try {
      await _channel.invokeMethod('enableVolumeButtonCapture', {
        'viewId': viewId,
      });

      // Create EventChannel for receiving volume button capture events
      final eventChannel = EventChannel('_volume_capture_$viewId');

      log('========== Event channel created ${eventChannel.name}');

      return eventChannel.receiveBroadcastStream().map((event) {
        if (event is String) {
          return event; // Return the image path
        }
        throw CameraException(
          'enableVolumeButtonCapture',
          'Invalid event type: $event',
        );
      });
    } on PlatformException catch (e) {
      throw CameraException('enableVolumeButtonCapture', e.message);
    }
  }

  /// Disable volume button capture
  Future<void> disableVolumeButtonCapture() async {
    try {
      await _channel.invokeMethod('disableVolumeButtonCapture', {
        'viewId': viewId,
      });
    } on PlatformException catch (e) {
      throw CameraException('disableVolumeButtonCapture', e.message);
    }
  }

  /// Check if volume button capture is enabled
  Future<bool> isVolumeButtonCaptureEnabled() async {
    try {
      final bool? enabled = await _channel.invokeMethod(
        'isVolumeButtonCaptureEnabled',
        {'viewId': viewId},
      );
      return enabled ?? false;
    } on PlatformException catch (e) {
      throw CameraException('isVolumeButtonCaptureEnabled', e.message);
    }
  }

  /// Set brightness threshold for auto flash
  /// [threshold] should be between 0.0 and 1.0 (default: 0.3)
  Future<void> setBrightnessThreshold(double threshold) async {
    try {
      await _channel.invokeMethod('setBrightnessThreshold', {
        'viewId': viewId,
        'threshold': threshold,
      });
    } on PlatformException catch (e) {
      throw CameraException('setBrightnessThreshold', e.message);
    }
  }

  /// Set video quality for next recording (does not rebind camera immediately)
  Future<void> setVideoQuality(VideoQuality quality) async {
    try {
      await _channel.invokeMethod('setVideoQuality', {
        'viewId': viewId,
        'quality': quality.nativeName,
      });
    } on PlatformException catch (e) {
      throw CameraException('setVideoQuality', e.message);
    }
  }
}

enum FlashMode { off, on, auto, torch, screen }

enum ResolutionPreset { low, medium, high, veryHigh, ultraHigh, max }

extension ResolutionPresetExtension on ResolutionPreset {
  String get nativeName {
    switch (this) {
      case ResolutionPreset.veryHigh:
        return 'VERY_HIGH';
      case ResolutionPreset.ultraHigh:
        return 'ULTRA_HIGH';
      default:
        return name.toUpperCase();
    }
  }
}

enum VideoQuality { sd, hd, fhd, uhd, highest, lowest }

extension VideoQualityExt on VideoQuality {
  String get nativeName {
    switch (this) {
      case VideoQuality.sd:
        return 'SD';
      case VideoQuality.hd:
        return 'HD';
      case VideoQuality.fhd:
        return 'FHD';
      case VideoQuality.uhd:
        return 'UHD';
      case VideoQuality.highest:
        return 'HIGHEST';
      case VideoQuality.lowest:
        return 'LOWEST';
    }
  }
}

class CameraException implements Exception {
  final String code;
  final String? message;

  CameraException(this.code, [this.message]);

  @override
  String toString() {
    return 'CameraException($code, $message)';
  }
}
