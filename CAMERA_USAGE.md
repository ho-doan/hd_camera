# HD Camera Plugin - CameraNativeViewFactory Usage

This document explains how to use the `CameraNativeViewFactory` that has been created for the HD Camera Flutter plugin.

## Overview

The `CameraNativeViewFactory` allows you to embed native camera views directly in your Flutter app. It provides a bridge between Flutter widgets and native camera implementations on both Android and iOS platforms.

## Components Created

### Android Implementation

- `CameraNativeViewFactory.kt` - Factory class for creating camera views
- `CameraNativeView` - Platform view wrapper
- `CameraView` - Native Android camera implementation using SurfaceView

### iOS Implementation  

- `CameraNativeViewFactory.swift` - Factory class for creating camera views
- `CameraNativeView` - Platform view wrapper
- `CameraView` - Native iOS camera implementation using AVFoundation

### Flutter Widget

- `HdCameraWidget` - Flutter widget that uses the native camera view

## Usage

### Basic Usage

```dart
import 'package:hd_camera/hd_camera.dart';

class CameraScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Camera View')),
      body: HdCameraWidget(
        creationParams: {
          'cameraId': '0',
          'resolution': 'high',
        },
        onPlatformViewCreated: (int id) {
          print('Camera view created with id: $id');
        },
        onControllerCreated: (CameraController controller) {
          // Use the controller for camera operations
          controller.capturePhoto();
        },
      ),
    );
  }
}
```

### Camera Controller Usage

The `CameraController` provides methods to control the camera:

```dart
class CameraScreen extends StatefulWidget {
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;

  void _onControllerCreated(CameraController controller) {
    _controller = controller;
  }

  void _capturePhoto() async {
    if (_controller != null) {
      try {
        final imagePath = await _controller!.capturePhoto();
        print('Photo captured: $imagePath');
      } catch (e) {
        print('Failed to capture photo: $e');
      }
    }
  }

  void _startRecording() async {
    if (_controller != null) {
      try {
        await _controller!.startRecording();
        print('Recording started');
      } catch (e) {
        print('Failed to start recording: $e');
      }
    }
  }

  void _stopRecording() async {
    if (_controller != null) {
      try {
        final videoPath = await _controller!.stopRecording();
        print('Recording stopped: $videoPath');
      } catch (e) {
        print('Failed to stop recording: $e');
      }
    }
  }

  void _switchCamera() async {
    if (_controller != null) {
      try {
        await _controller!.switchCamera();
        print('Camera switched');
      } catch (e) {
        print('Failed to switch camera: $e');
      }
    }
  }

  void _setFlashMode() async {
    if (_controller != null) {
      try {
        await _controller!.setFlashMode(FlashMode.on);
        print('Flash mode set to on');
      } catch (e) {
        print('Failed to set flash mode: $e');
      }
    }
  }

  void _focusCamera() async {
    if (_controller != null) {
      try {
        await _controller!.focus(0.5, 0.5); // Focus at center
        print('Camera focused');
      } catch (e) {
        print('Failed to focus camera: $e');
      }
    }
  }

  void _setZoom() async {
    if (_controller != null) {
      try {
        await _controller!.setZoom(2.0); // 2x zoom
        print('Zoom set to 2x');
      } catch (e) {
        print('Failed to set zoom: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Camera Controller Example')),
      body: Column(
        children: [
          Expanded(
            child: HdCameraWidget(
              onControllerCreated: _onControllerCreated,
            ),
          ),
          // Camera controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                onPressed: _capturePhoto,
                icon: Icon(Icons.camera),
              ),
              IconButton(
                onPressed: _startRecording,
                icon: Icon(Icons.fiber_manual_record),
              ),
              IconButton(
                onPressed: _switchCamera,
                icon: Icon(Icons.switch_camera),
              ),
              IconButton(
                onPressed: _setFlashMode,
                icon: Icon(Icons.flash_on),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

### Advanced Usage with Parameters

```dart
HdCameraWidget(
  creationParams: {
    'cameraId': '0',           // Camera device ID
    'resolution': 'high',       // Camera resolution
    'flashMode': 'auto',        // Flash mode
    'focusMode': 'continuous',  // Focus mode
  },
  onPlatformViewCreated: (int id) {
    // Handle camera view creation
    print('Camera view created with id: $id');
  },
)
```

## Platform-Specific Features

### Android

- Uses `SurfaceView` for camera preview
- Supports camera permissions automatically
- Handles camera lifecycle properly

### iOS

- Uses `AVCaptureVideoPreviewLayer` for camera preview
- Requests camera permissions automatically
- Properly manages camera session lifecycle

## Permissions

### Android

Add the following permission to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
```

### iOS

Add the following to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>This app needs camera access to capture photos and videos</string>
```

## Customization

You can extend the native implementations to add more features:

### Android Customization

Modify `CameraView` in `CameraNativeViewFactory.kt` to add:

- Camera controls (zoom, focus, etc.)
- Photo/video capture
- Camera switching
- Custom overlays

### iOS Customization

Modify `CameraView` in `CameraNativeViewFactory.swift` to add:

- Camera controls
- Photo/video capture
- Camera switching
- Custom overlays

## Error Handling

The implementation includes basic error handling:

- Camera permission requests
- Camera initialization errors
- Resource cleanup on dispose

## Example App

The example app in `example/lib/main.dart` demonstrates how to use the `HdCameraWidget` with a simple camera preview.

## Next Steps

To enhance the camera functionality, consider adding:

1. Camera controls (zoom, focus, flash)
2. Photo/video capture methods
3. Camera switching between front/back
4. Custom camera overlays
5. Image processing and filters
6. Recording capabilities

## Troubleshooting

### Common Issues

1. **Camera not showing**: Check camera permissions
2. **Black screen**: Ensure camera is properly initialized
3. **Crash on dispose**: Verify proper resource cleanup

### Debug Tips

- Check console logs for camera initialization messages
- Verify camera permissions are granted
- Test on physical devices (camera may not work in simulators)
