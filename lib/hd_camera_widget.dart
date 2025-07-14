import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'camera_controller.dart';

class HdCameraWidget extends StatefulWidget {
  final Map<String, dynamic>? creationParams;
  final PlatformViewCreatedCallback? onPlatformViewCreated;
  final void Function(CameraController)? onControllerCreated;

  const HdCameraWidget({
    super.key,
    this.creationParams,
    this.onPlatformViewCreated,
    this.onControllerCreated,
  });

  @override
  State<HdCameraWidget> createState() => _HdCameraWidgetState();
}

class _HdCameraWidgetState extends State<HdCameraWidget> {
  CameraController? _controller;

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
    _controller = CameraController(id);
    widget.onPlatformViewCreated?.call(id);
    widget.onControllerCreated?.call(_controller!);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
