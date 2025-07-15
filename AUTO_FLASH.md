# Auto Flash Feature

Tính năng tự động bật flash khi độ sáng thấp trong quá trình record video.

## Tính năng

- Tự động phân tích độ sáng môi trường trong thời gian thực
- Tự động bật/tắt flash dựa trên ngưỡng độ sáng
- Chỉ hoạt động khi đang record video
- Có thể điều chỉnh ngưỡng độ sáng
- Sử dụng ImageAnalysis để phân tích frame

## Cách hoạt động

1. **Brightness Analysis**: Phân tích độ sáng trung bình của frame
2. **Threshold Comparison**: So sánh với ngưỡng độ sáng (mặc định: 30%)
3. **Auto Flash Control**: Tự động bật flash khi độ sáng < ngưỡng
4. **Real-time Monitoring**: Liên tục theo dõi và điều chỉnh

## Cách sử dụng

### 1. Enable Auto Flash

```dart
// Enable auto flash feature
await cameraController.enableAutoFlash();
```

### 2. Disable Auto Flash

```dart
// Disable auto flash feature
await cameraController.disableAutoFlash();
```

### 3. Kiểm tra trạng thái

```dart
// Check if auto flash is enabled
bool enabled = await cameraController.isAutoFlashEnabled();
```

### 4. Điều chỉnh ngưỡng độ sáng

```dart
// Set brightness threshold (0.0 to 1.0)
// Default: 0.3 (30%)
await cameraController.setBrightnessThreshold(0.4); // 40%
```

### 5. Sử dụng trong Flutter Widget

```dart
class CameraScreen extends StatefulWidget {
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _cameraController;
  bool _autoFlashEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: HdCameraWidget(
              onControllerCreated: (controller) {
                _cameraController = controller;
                // Enable auto flash
                controller.enableAutoFlash();
                setState(() {
                  _autoFlashEnabled = true;
                });
              },
            ),
          ),
          // Toggle button
          IconButton(
            onPressed: _toggleAutoFlash,
            icon: Icon(
              _autoFlashEnabled ? Icons.flash_auto : Icons.flash_off,
            ),
            tooltip: _autoFlashEnabled 
              ? 'Disable Auto Flash' 
              : 'Enable Auto Flash',
          ),
        ],
      ),
    );
  }

  void _toggleAutoFlash() async {
    if (_cameraController != null) {
      if (_autoFlashEnabled) {
        await _cameraController!.disableAutoFlash();
        setState(() {
          _autoFlashEnabled = false;
        });
      } else {
        await _cameraController!.enableAutoFlash();
        setState(() {
          _autoFlashEnabled = true;
        });
      }
    }
  }
}
```

## Brightness Analysis Algorithm

### 1. Frame Sampling

- Lấy frame từ ImageAnalysis stream
- Sample mỗi 10 pixel để tối ưu performance

### 2. Brightness Calculation

```kotlin
val averageBrightness = totalBrightness / pixelCount
val normalizedBrightness = averageBrightness / 255.0
```

### 3. Threshold Comparison

```kotlin
private fun shouldEnableFlash(brightness: Double): Boolean {
    return brightness < brightnessThreshold
}
```

## Performance Considerations

1. **Sampling Rate**: Chỉ phân tích mỗi 10 pixel để tối ưu performance
2. **Frame Rate**: Sử dụng STRATEGY_KEEP_ONLY_LATEST để tránh lag
3. **Resolution**: Sử dụng resolution thấp (640x480) cho analysis

## Configuration

### Brightness Threshold

- **Range**: 0.0 - 1.0
- **Default**: 0.3 (30%)
- **Recommendation**: 0.2 - 0.5 tùy môi trường

### Auto Flash Behavior

- Chỉ hoạt động khi `isRecording = true`
- Tự động bật flash khi brightness < threshold
- Tự động tắt flash khi brightness >= threshold

## Logging

Tính năng này có detailed logging để debug:

```
================ Brightness analysis: 0.25
================ Auto-enabling flash due to low brightness: 0.25
================ Auto-disabling flash due to sufficient brightness: 0.45
```

## API Reference

### CameraController

#### `enableAutoFlash()`

Enable tính năng tự động flash.

#### `disableAutoFlash()`

Disable tính năng tự động flash.

#### `isAutoFlashEnabled()`

Kiểm tra xem tính năng có được enable không.

Returns: `Future<bool>`

#### `setBrightnessThreshold(double threshold)`

Điều chỉnh ngưỡng độ sáng.

Parameters:

- `threshold`: Ngưỡng độ sáng (0.0 - 1.0)

## Lưu ý

1. Tính năng này chỉ hoạt động khi đang record video
2. Cần có ImageAnalysis stream để phân tích độ sáng
3. Flash sẽ tự động bật/tắt dựa trên độ sáng môi trường
4. Có thể điều chỉnh ngưỡng độ sáng tùy môi trường
5. Performance impact nhỏ do chỉ sample một phần frame

## Troubleshooting

### Auto flash không hoạt động

1. Kiểm tra xem tính năng đã được enable chưa
2. Đảm bảo đang record video
3. Kiểm tra ImageAnalysis stream có hoạt động không
4. Kiểm tra log để xem brightness analysis

### Flash bật/tắt liên tục

1. Điều chỉnh brightness threshold cao hơn
2. Kiểm tra môi trường có thay đổi độ sáng nhanh không
3. Có thể thêm debounce logic nếu cần

### Performance issues

1. Giảm sampling rate (tăng step size)
2. Giảm resolution của ImageAnalysis
3. Kiểm tra device performance
