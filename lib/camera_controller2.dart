import 'dart:async';

import 'src/messages.g.dart';

class CameraController2 extends CameraController2HostApi
    implements CameraControllerFlutterApi {
  CameraController2() : super() {
    _controller = StreamController<String?>.broadcast(sync: true);
  }

  int? _viewId;

  set viewId(int value) {
    _viewId = value;
    CameraControllerFlutterApi.setUp(this, messageChannelSuffix: '$_viewId');
  }

  late StreamController<String?> _controller;

  String? _imagePath;

  Stream<String?> get imageStream async* {
    if (_imagePath != null) {
      yield _imagePath;
    }
    yield* _controller.stream;
  }

  @override
  // ignore: non_constant_identifier_names
  String get pigeonVar_messageChannelSuffix {
    return (_viewId?.toString().isNotEmpty ?? false) ? '.$_viewId' : '';
  }

  @override
  Future<void> imageCaptured(String? imagePath) async {
    _imagePath = imagePath;
    _controller.add(imagePath);
    return;
  }

  final _completer = Completer<void>();

  Future<void> initialize2() async {
    return _completer.future;
  }

  @override
  Future<void> initialized() async {
    _completer.complete();
    return;
  }

  @override
  Future<void> dispose() {
    _controller.close();
    return super.dispose();
  }
}
