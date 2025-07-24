import 'dart:async';

import 'package:flutter/services.dart';

import 'src/messages.g.dart';
export 'src/messages.g.dart'
    show ResolutionPresetModel, FlashMode, ResolutionQuality;

extension ResolutionPresetModelX on ResolutionPresetModel {
  Size get size {
    return Size(width.toDouble(), height.toDouble());
  }
}

class CameraController extends CameraControllerHostApi {
  CameraController({required this.viewId})
    : super(binaryMessenger: null, messageChannelSuffix: '$viewId');

  final int viewId;
  late CameraState _state = CameraState(
    viewId: viewId,
    isRecording: false,
    isPaused: false,
    currentZoom: 1,
    maxZoom: 1,
    currentFlashMode: FlashMode.off,
    isImageStreamActive: false,
    isVolumeButtonCaptureEnabled: false,
    brightnessThreshold: 0.3,
    isRecordingVideo: false,
  );

  @override
  Future<MessageData> initialize() async {
    _state = await getCameraState();
    final messageData = await super.initialize();

    volumeButtonCaptureEvent = onChanged(
      instanceName: '$viewId.volume',
    ).map((event) => event as String);
    _cameraStateEvent = onChanged(
      instanceName: '$viewId.camera',
    ).map((event) => event as CameraState).listen((event) {
      _state = event;
    });

    return messageData;
  }

  @override
  Future<MessageData> dispose() async {
    _cameraStateEvent.cancel();
    return super.dispose();
  }

  CameraState get state => _state;

  late Stream<String> volumeButtonCaptureEvent;

  late StreamSubscription<CameraState> _cameraStateEvent;
}
