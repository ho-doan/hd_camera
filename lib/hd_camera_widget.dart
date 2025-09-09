import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'camera_controller.dart';

@Deprecated('Use HdCameraWidget2 instead')
class HdCameraWidget extends StatefulWidget {
  final Map<String, dynamic>? creationParams;
  final void Function(CameraController)? onControllerCreated2;

  const HdCameraWidget({
    super.key,
    this.creationParams,
    this.onControllerCreated2,
  });

  @override
  State<HdCameraWidget> createState() => _HdCameraWidgetState();
}

@Deprecated('Use HdCameraWidget2 instead')
class _HdCameraWidgetState extends State<HdCameraWidget> {
  CameraController? _controller2;

  @override
  Widget build(BuildContext context) {
    // This is used in the platform side to register the view.
    const String viewType = 'hd_camera_view';

    // Pass parameters to the platform side.
    final Map<String, dynamic> creationParams = <String, dynamic>{
      ...?widget.creationParams,
    };

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidView(
          viewType: viewType,
          onPlatformViewCreated: _onPlatformViewCreated,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
        );
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: viewType,
          onPlatformViewCreated: _onPlatformViewCreated,
          creationParams: creationParams,
          creationParamsCodec: const StandardMessageCodec(),
        );
      default:
        throw UnsupportedError(
          'HdCameraWidget is not supported on ${defaultTargetPlatform.name}',
        );
    }
  }

  void _onPlatformViewCreated(int id) {
    _controller2 = CameraController(viewId: id);
    widget.onControllerCreated2?.call(_controller2!);
  }

  @override
  void dispose() {
    _controller2?.dispose();
    super.dispose();
  }
}
