import 'src/messages.g.dart';

class CameraController2 extends CameraController2HostApi {
  CameraController2() : super();

  int? viewId;

  @override
  // ignore: non_constant_identifier_names
  String get pigeonVar_messageChannelSuffix {
    return (viewId?.toString().isNotEmpty ?? false) ? '.$viewId' : '';
  }
}
