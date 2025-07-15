# Volume Button Capture

Tính năng chụp hình bằng nút volume up/down cho HD Camera Plugin.

## Tính năng

- Chụp hình bằng nút volume up hoặc volume down
- Haptic feedback khi nhấn nút và khi chụp thành công
- Có thể enable/disable tính năng này
- Tương thích với tất cả các tính năng camera khác

## Cách sử dụng

### 1. Enable Volume Button Capture

```dart
// Enable volume button capture and get stream of captured photos
final volumeCaptureStream = await cameraController.enableVolumeButtonCapture();

// Listen to captured photos
volumeCaptureStream.listen((imagePath) {
  print('Photo captured via volume button: $imagePath');
  // Handle the captured photo
});
```

### 2. Disable Volume Button Capture

```dart
// Disable volume button capture
await cameraController.disableVolumeButtonCapture();
```

### 3. Kiểm tra trạng thái

```dart
// Check if volume button capture is enabled
bool enabled = await cameraController.isVolumeButtonCaptureEnabled();
```

### 4. Sử dụng trong Flutter Widget

```dart
class CameraScreen extends StatefulWidget {
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _cameraController;
  bool _volumeButtonCaptureEnabled = false;
  StreamSubscription<String>? _volumeCaptureSubscription;

  @override
  void initState() {
    super.initState();
  }

  void _enableVolumeButtonCapture() async {
    if (_cameraController != null) {
      final volumeCaptureStream = await _cameraController!.enableVolumeButtonCapture();
      _volumeCaptureSubscription = volumeCaptureStream.listen((imagePath) {
        print('Photo captured via volume button: $imagePath');
        // Handle the captured photo
        setState(() {
          // Update UI with captured photo
        });
      });
      setState(() {
        _volumeButtonCaptureEnabled = true;
      });
    }
  }

  void _disableVolumeButtonCapture() async {
    if (_cameraController != null) {
      await _cameraController!.disableVolumeButtonCapture();
      _volumeCaptureSubscription?.cancel();
      setState(() {
        _volumeButtonCaptureEnabled = false;
      });
    }
  }

  void _toggleVolumeButtonCapture() async {
    if (_volumeButtonCaptureEnabled) {
      _disableVolumeButtonCapture();
    } else {
      _enableVolumeButtonCapture();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: HdCameraWidget(
                             onControllerCreated: (controller) {
                 _cameraController = controller;
                 _enableVolumeButtonCapture();
               },
            ),
          ),
          // Toggle button
          IconButton(
            onPressed: _toggleVolumeButtonCapture,
            icon: Icon(
              _volumeButtonCaptureEnabled 
                ? Icons.volume_up 
                : Icons.volume_off,
            ),
            tooltip: _volumeButtonCaptureEnabled 
              ? 'Disable Volume Button Capture' 
              : 'Enable Volume Button Capture',
          ),
        ],
      ),
    );
  }
}
```

## Permissions

Tính năng này yêu cầu permission `VIBRATE` để cung cấp haptic feedback:

```xml
<uses-permission android:name="android.permission.VIBRATE" />
```

## Haptic Feedback

- Khi nhấn nút volume: 50ms vibration
- Khi chụp thành công: 100ms vibration

## Lưu ý

1. Tính năng này chỉ hoạt động trên Android
2. Volume button sẽ không điều chỉnh âm lượng khi tính năng được enable
3. Haptic feedback chỉ hoạt động trên thiết bị có vibrator
4. Tính năng này hoạt động song song với các tính năng camera khác

## Troubleshooting

### Volume button không hoạt động

1. Kiểm tra xem tính năng đã được enable chưa
2. Đảm bảo camera đã được khởi tạo
3. Kiểm tra log để xem có lỗi gì không

### Không có haptic feedback

1. Kiểm tra permission `VIBRATE` đã được thêm chưa
2. Đảm bảo thiết bị có vibrator
3. Kiểm tra cài đặt vibration của thiết bị

## API Reference

### CameraController

#### `enableVolumeButtonCapture()`

Enable tính năng chụp hình bằng nút volume và trả về Stream của các photo được chụp.

Returns: `Future<Stream<String>>` - Stream emit đường dẫn của photo được chụp

#### `disableVolumeButtonCapture()`

Disable tính năng chụp hình bằng nút volume.

#### `isVolumeButtonCaptureEnabled()`

Kiểm tra xem tính năng có được enable không.

Returns: `Future<bool>`
