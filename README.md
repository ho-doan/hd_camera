# HD Camera Plugin

A high-performance Flutter camera plugin with native Android and iOS support.

## Features

- 📸 **Photo Capture**: High-quality photo capture with customizable resolution
- 🎥 **Video Recording**: Start, stop, pause, and resume video recording
- 🔄 **Camera Switching**: Switch between front and back cameras
- ⚡ **Flash Control**: Multiple flash modes (off, on, auto, torch, screen)
- 📏 **Resolution Control**: Set target resolution by percentage of max resolution
- 🎯 **Focus Control**: Tap to focus functionality
- 📊 **Image Streaming**: Real-time image analysis and streaming
- ⏸️ **Camera Pause/Resume**: Pause and resume camera operations
- 🔊 **Volume Button Capture**: Capture photos using volume up/down buttons
- 📱 **Haptic Feedback**: Vibration feedback for volume button capture
- 🔦 **Auto Flash**: Automatic flash control based on brightness during video recording

## Getting Started

### Installation

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  hd_camera: ^1.0.0
```

### Basic Usage

```dart
import 'package:hd_camera/hd_camera.dart';

class CameraScreen extends StatefulWidget {
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _cameraController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HdCameraWidget(
        onControllerCreated: (controller) {
          _cameraController = controller;
          // Enable volume button capture
          controller.enableVolumeButtonCapture();
        },
      ),
    );
  }
}
```

## API Reference

### CameraController

#### Photo Capture

- `capturePhoto()` - Capture a photo
- `enableVolumeButtonCapture()` - Enable volume button capture and return Stream of captured photos
- `disableVolumeButtonCapture()` - Disable volume button capture

#### Video Recording

- `startRecording()` - Start video recording
- `stopRecording()` - Stop video recording

#### Camera Control

- `switchCamera()` - Switch between front/back cameras
- `setFlashMode(FlashMode mode)` - Set flash mode
- `pauseCamera()` - Pause camera operations
- `resumeCamera()` - Resume camera operations

#### Auto Flash Control

- `enableAutoFlash()` - Enable automatic flash control
- `disableAutoFlash()` - Disable automatic flash control
- `isAutoFlashEnabled()` - Check if auto flash is enabled
- `setBrightnessThreshold(double threshold)` - Set brightness threshold for auto flash

#### Resolution Control

- `setTargetResolution(Size size)` - Set target resolution
- `setTargetResolutionByPercentage(double width, double height)` - Set resolution by percentage
- `getMaxResolution()` - Get maximum supported resolution

## Volume Button Capture

The plugin supports capturing photos using volume up/down buttons. See [VOLUME_BUTTON_CAPTURE.md](VOLUME_BUTTON_CAPTURE.md) for detailed documentation.

## Auto Flash

The plugin supports automatic flash control based on brightness during video recording. See [AUTO_FLASH.md](AUTO_FLASH.md) for detailed documentation.

## Permissions

### Android

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
```

### iOS

Add camera usage description to `Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>This app needs camera access to capture photos and videos</string>
```

## Example

See the `example/` directory for a complete implementation.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
