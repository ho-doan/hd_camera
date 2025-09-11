import 'dart:async';

import 'src/messages.g.dart';

class CameraController2 extends CameraController2HostApi
    implements CameraControllerFlutterApi {
  CameraController2() : super();

  int? _viewId;

  set viewId(int value) {
    _viewId = value;
    CameraControllerFlutterApi.setUp(this, messageChannelSuffix: '$_viewId');
  }

  @override
  // ignore: non_constant_identifier_names
  String get pigeonVar_messageChannelSuffix {
    return (_viewId?.toString().isNotEmpty ?? false) ? '.$_viewId' : '';
  }

  @override
  Future<void> imageCaptured(String imagePath) {
    // TODO: implement imageCaptured
    throw UnimplementedError();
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
}
