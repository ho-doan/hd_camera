import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'hd_camera',
    dartOut: 'lib/src/messages.g.dart',
    swiftOut: 'ios/hd_camera/Sources/hd_camera/Messages.g.swift',
    swiftOptions: SwiftOptions(),
    kotlinOut: 'android/src/main/kotlin/com/hodoan/hd_camera/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.hodoan.hd_camera'),
    // copyrightHeader: 'pigeons/copyright.txt',
  ),
)
/// Pigeon version of ResolutionPresetEnum.
enum ResolutionPresetEnum {
  /// 640x480
  low,

  /// 1280x720
  medium,

  /// 1920x1080
  high,

  /// 2560x1440
  veryHigh,

  /// 3840x2160
  ultraHigh,

  /// 4032x3024
  max,
}

class ResolutionPresetModel {
  int width;
  int height;

  ResolutionPresetModel(this.width, this.height);
}

/// Pigeon version of FlashMode.
enum FlashMode { off, on, auto, torch }

/// Pigeon version of ResolutionQuality.
enum ResolutionQuality { sd, hd, fhd, uhd, highest, lowest }

/// Pigeon version of Code.
enum Code { success, error, exception }

@EventChannelApi()
abstract class CameraStateEventChannel {
  Object onChanged();
}

/// Pigeon version of MessageData.
class MessageData {
  Code code;
  String? message;
  Object? data;
  String? detail;

  MessageData({required this.code, this.message, this.data, this.detail});
}

class CameraState {
  bool isRecording;
  bool isPaused;
  double currentZoom;
  double maxZoom;
  FlashMode currentFlashMode;
  int viewId;
  bool isImageStreamActive;
  bool isVolumeButtonCaptureEnabled;
  double brightnessThreshold;
  bool isRecordingVideo;

  CameraState({
    this.isRecording = false,
    this.isPaused = false,
    this.currentZoom = 1,
    this.maxZoom = 1,
    this.currentFlashMode = FlashMode.off,
    this.viewId = 0,
    this.isImageStreamActive = false,
    this.isVolumeButtonCaptureEnabled = false,
    this.brightnessThreshold = 0.3,
    this.isRecordingVideo = false,
  });
}

@HostApi()
abstract class CameraControllerHostApi {
  CameraState getCameraState();

  @async
  MessageData initialize();

  @async
  MessageData dispose();

  @async
  MessageData setVideoQuality(ResolutionQuality videoQuality);

  @async
  MessageData startRecording();

  @async
  MessageData stopRecording();

  @async
  MessageData capturePhoto();

  @async
  MessageData focus(double x, double y);

  @async
  MessageData setFlashMode(FlashMode flashMode);

  @async
  MessageData setResolutionPreset(ResolutionPresetEnum resolutionPreset);

  @async
  MessageData setResolutionQuality(ResolutionQuality resolutionQuality);

  @async
  MessageData switchCamera();

  @async
  MessageData setZoom(double zoom);

  @async
  MessageData getZoom();

  @async
  MessageData getMaxZoom();

  @async
  MessageData getFlashMode();

  @async
  MessageData getResolutionPreset();

  @async
  MessageData getResolutionQuality();

  @async
  MessageData pauseCamera();

  @async
  MessageData resumeCamera();

  @async
  MessageData setTargetResolution(int width, int height);

  @async
  MessageData isPaused();

  @async
  MessageData getMaxResolution();

  @async
  MessageData getAvailableResolutions();

  @async
  MessageData getAvailableResolutionQualities();

  @async
  MessageData getAvailableFlashModes();

  @async
  MessageData enableVolumeButtonCapture();

  @async
  MessageData disableVolumeButtonCapture();

  @async
  MessageData debugResolutionMatching(int width, int height);

  @async
  MessageData isVolumeButtonCaptureEnabled();

  @async
  MessageData setBrightnessThreshold(double brightnessThreshold);

  @async
  MessageData getBrightnessThreshold();

  @async
  MessageData startImageStream();

  @async
  MessageData stopImageStream();
}

@HostApi()
abstract class CameraController2HostApi {
  @async
  bool initialize();

  @async
  void dispose();

  @async
  void startRecording();

  @async
  String? stopRecording();

  @async
  String? capturePhoto();

  @async
  void focus(double x, double y);

  @async
  void setFlashMode(FlashMode flashMode);

  /// 0.0...1.0
  @async
  void setImageQuality(double quailty);

  @async
  void setResolutionQuality(ResolutionQuality resolutionQuality);

  @async
  void switchCamera();

  @async
  void setZoom(double zoom);

  @async
  double getMaxZoom();

  @async
  void pauseCamera();

  @async
  void resumeCamera();

  @async
  ResolutionPresetModel getMaxResolution();

  @async
  bool hasFlash();

  @async
  void volumeButtonCapture(bool enabled);

  @async
  void setBrightnessThreshold(double brightnessThreshold);
}

@FlutterApi()
abstract class CameraControllerFlutterApi {
  @async
  void imageCaptured(String? imagePath);
  @async
  void initialized();
}
