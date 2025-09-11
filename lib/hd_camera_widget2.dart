import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'camera_controller2.dart';

class HdCameraWidget2 extends StatefulWidget {
  final Map<String, dynamic>? creationParams;
  final CameraController2? controller2;

  const HdCameraWidget2({super.key, this.creationParams, this.controller2});

  @override
  State<HdCameraWidget2> createState() => _HdCameraWidget2State();
}

class _HdCameraWidget2State extends State<HdCameraWidget2> {
  late CameraController2 _controller2;

  @override
  void initState() {
    _controller2 = widget.controller2 ?? CameraController2();
    super.initState();
  }

  @override
  void didUpdateWidget(covariant HdCameraWidget2 oldWidget) {
    if (oldWidget.controller2 != widget.controller2) {
      _controller2 = widget.controller2 ?? CameraController2();
    }
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    // This is used in the platform side to register the view.
    const String viewType = 'hd_camera_view_2';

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
    _controller2.viewId = id;
  }

  @override
  void dispose() {
    _controller2.dispose();
    super.dispose();
  }
}
