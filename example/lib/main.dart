import 'dart:async';
import 'dart:developer' show log;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hd_camera/camera_controller2.dart';

import 'package:hd_camera/hd_camera.dart';
import 'package:hd_camera/hd_camera_widget2.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  CameraController2? _cameraController2;
  StreamSubscription<String>? _volumeButtonCaptureSubscription;
  bool _isRecording = false;
  FlashMode _flashMode = FlashMode.off;
  bool _volumeButtonCaptureEnabled = false;

  String? _imagePath;
  String? _videoPath;

  Size? maxResolution;

  double? _selectedResolution;

  bool _isCameraPaused = false;

  double _maxZoom = 1.0;

  double _zoom = 1.0;

  VideoPlayerController? _videoController;

  ResolutionQuality _videoQuality = ResolutionQuality.highest;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _cameraController2?.dispose();
    _volumeButtonCaptureSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('HD Camera Plugin Example')),
        body: Column(
          children: [
            SizedBox(
              height: 100,
              child: Row(
                children: [
                  if (_imagePath != null)
                    Image.file(
                      File(_imagePath!),
                      height: double.infinity,
                      fit: BoxFit.fitHeight,
                    ),
                  if (_videoPath != null)
                    Stack(
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: ColoredBox(
                            color: Colors.red,
                            child: VideoPlayer(_videoController!),
                          ),
                        ),
                        Positioned.fill(
                          child: Center(
                            child: IconButton(
                              onPressed: () async {
                                if (!_videoController!.value.isInitialized) {
                                  await _videoController!.initialize();
                                }
                                await _videoController?.play();
                              },
                              icon: const Icon(Icons.play_arrow),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Expanded(
              child: AspectRatio(
                // TODO(hodoan): fix this
                aspectRatio: 1, // _selectedResolution?.aspectRatio ?? 1,
                child: HdCameraWidget2(
                  creationParams: {'cameraId': '0', 'resolution': 'high'},
                  controller2: _cameraController2,
                ),
              ),
            ),
            // Camera controls
            Container(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    onPressed: _capturePhoto,
                    icon: const Icon(Icons.camera),
                    tooltip: 'Capture Photo',
                  ),
                  IconButton(
                    onPressed: _toggleRecording,
                    icon: Icon(
                      _isRecording ? Icons.stop : Icons.fiber_manual_record,
                    ),
                    tooltip:
                        _isRecording ? 'Stop Recording' : 'Start Recording',
                  ),
                  IconButton(
                    onPressed: _switchCamera,
                    icon: const Icon(Icons.switch_camera),
                    tooltip: 'Switch Camera',
                  ),
                  Builder(
                    builder: (context) {
                      final icon = switch (_flashMode) {
                        FlashMode.off => Icons.flash_off,
                        FlashMode.on => Icons.flash_on,
                        FlashMode.torch => Icons.flutter_dash_outlined,
                        FlashMode.auto => Icons.flash_auto,
                      };
                      return IconButton(
                        onPressed: _toggleFlash,
                        icon: Icon(icon),
                        tooltip: 'Toggle Flash',
                      );
                    },
                  ),
                  IconButton(
                    onPressed: () {
                      if (_isCameraPaused) {
                        _cameraController2?.resumeCamera();
                      } else {
                        _cameraController2?.pauseCamera();
                      }
                      setState(() {
                        _isCameraPaused = !_isCameraPaused;
                      });
                    },
                    icon: Icon(
                      _isCameraPaused ? Icons.play_arrow : Icons.pause,
                    ),
                    tooltip: _isCameraPaused ? 'Resume Camera' : 'Pause Camera',
                  ),
                  IconButton(
                    onPressed: _toggleVolumeButtonCapture,
                    icon: Icon(
                      _volumeButtonCaptureEnabled
                          ? Icons.volume_up
                          : Icons.volume_off,
                    ),
                    tooltip:
                        _volumeButtonCaptureEnabled
                            ? 'Disable Volume Button Capture'
                            : 'Enable Volume Button Capture',
                  ),

                  if (maxResolution != null)
                    PopupMenuButton(
                      initialValue: _selectedResolution,
                      onSelected: (value) {
                        log('========== Selected: $value');
                        setState(() {
                          _selectedResolution = value;
                        });
                        _cameraController2?.setImageQuality(value);
                      },
                      itemBuilder:
                          (context) => [
                            for (int i = 1; i <= 10; i++)
                              PopupMenuItem(
                                value: i / 10,
                                child: Text(
                                  '${(maxResolution!.width * (i / 10)).toInt()}x${(maxResolution!.height * (i / 10)).toInt()}',
                                ),
                              ),
                          ],
                      child: Text(
                        '${((_selectedResolution ?? 0) * maxResolution!.width).toInt()}x${((_selectedResolution ?? 0) * maxResolution!.height).toInt()}',
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  PopupMenuButton<ResolutionQuality>(
                    initialValue: _videoQuality,
                    onSelected: (value) {
                      log('========== Selected: $value');
                      setState(() {
                        _videoQuality = value;
                      });
                    },
                    itemBuilder:
                        (context) => [
                          for (var quality in ResolutionQuality.values)
                            PopupMenuItem(
                              value: quality,
                              child: Text(quality.name),
                            ),
                        ],
                    child: Text(_videoQuality.name),
                  ),
                  Slider(
                    value: _zoom,
                    max: _maxZoom,
                    min: 1,
                    onChanged: (value) {
                      setState(() {
                        _zoom = value;
                      });
                      _zoomTimer?.cancel();
                      _zoomTimer = Timer(const Duration(milliseconds: 600), () {
                        _cameraController2?.setZoom(_zoom);
                      });
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Timer? _zoomTimer;

  void _onControllerCreated(CameraController2 controller) async {
    // _cameraController2 = controller;
    // await controller.initialize();
    // _volumeButtonCaptureSubscription = controller.volumeButtonCaptureEvent
    //     .listen((imagePath) {
    //       log('========== Photo captured via volume button: $imagePath');
    //       if (!mounted) return;
    //       setState(() {
    //         _imagePath = imagePath;
    //       });
    //     });
    // await controller.enableVolumeButtonCapture();
    // final maxZoom = await controller.getMaxZoom();
    // log('========== Max zoom: $maxZoom');
    // _maxZoom = (maxZoom.data as double?) ?? 1;
    // setState(() {
    //   _volumeButtonCaptureEnabled = true;
    // });
    // log('========== Camera controller 2 created');
    // log('========== Camera controller 2 state: ${controller.state}');
    // log(
    //   '========== Camera controller 2 volume button capture enabled: ${controller.state.isVolumeButtonCaptureEnabled}',
    // );
    // try {
    //   maxResolution =
    //       ((await controller.getMaxResolution()).data as ResolutionPresetModel?)
    //           ?.size;
    //   setState(() {});
    // } catch (e) {
    //   log('========== Failed to get max resolution: $e');
    // }
  }

  void _toggleVolumeButtonCapture() async {
    // if (_cameraController2 != null) {
    //   if (_volumeButtonCaptureEnabled) {
    //     await _cameraController2!.disableVolumeButtonCapture();
    //     setState(() {
    //       _volumeButtonCaptureEnabled = false;
    //     });
    //   } else {
    //     _volumeButtonCaptureSubscription?.cancel();
    //     await _cameraController2!.enableVolumeButtonCapture();
    //     _volumeButtonCaptureSubscription = _cameraController2!
    //         .volumeButtonCaptureEvent
    //         .listen((imagePath) {
    //           log('========== Photo captured via volume button: $imagePath');
    //           setState(() {
    //             _imagePath = imagePath;
    //           });
    //         });
    //     setState(() {
    //       _volumeButtonCaptureEnabled = true;
    //     });
    //   }
    // }
  }

  void _capturePhoto() async {
    // if (_cameraController2 != null) {
    //   try {
    //     final result = await _cameraController2!.capturePhoto();
    //     if (result.data != null) {
    //       setState(() {
    //         _imagePath = result.data as String;
    //       });
    //     } else {
    //       log('========== Failed to capture photo: ${result.detail}');
    //     }
    //   } catch (e) {
    //     log('========== Failed to capture photo: $e');
    //   }
    // }
  }

  void _toggleRecording() async {
    // if (_cameraController2 != null) {
    //   try {
    //     if (_isRecording) {
    //       final videoPath = await _cameraController2!.stopRecording();
    //       if (videoPath.data != null) {
    //         _videoController = VideoPlayerController.file(
    //           File(videoPath.data as String),
    //         )..initialize();
    //       } else {
    //         log('========== Failed to stop recording: ${videoPath.detail}');
    //       }
    //       setState(() {
    //         _isRecording = false;
    //       });
    //       log('========== Recording stopped: $videoPath');
    //       setState(() {
    //         _videoPath = videoPath.data as String;
    //       });
    //     } else {
    //       // TODO(hodoan): fix this
    //       if (Platform.isAndroid) {
    //         await _cameraController2!.setVideoQuality(_videoQuality);
    //       }
    //       await _cameraController2!.startRecording();
    //       setState(() {
    //         _isRecording = true;
    //       });
    //       log('========== Recording started');
    //     }
    //   } catch (e) {
    //     log('========== Failed to toggle recording: $e');
    //   }
    // }
  }

  void _switchCamera() async {
    // if (_cameraController2 != null) {
    //   try {
    //     await _cameraController2!.switchCamera();
    //     log('========== Camera switched');
    //     maxResolution =
    //         ((await _cameraController2!.getMaxResolution()).data
    //                 as ResolutionPresetModel?)
    //             ?.size;
    //     _maxZoom =
    //         (await _cameraController2!.getMaxZoom()).data as double? ?? 1;
    //     setState(() {});
    //   } catch (e) {
    //     log('========== Failed to switch camera: $e');
    //   }
    // }
  }

  void _toggleFlash() async {
    if (_cameraController2 != null) {
      try {
        final newFlashMode = switch (_flashMode) {
          FlashMode.off => FlashMode.on,
          FlashMode.on => FlashMode.torch,
          FlashMode.torch => FlashMode.auto,
          FlashMode.auto => FlashMode.off,
        };
        _flashMode = newFlashMode;
        await _cameraController2!.setFlashMode(_flashMode);
        setState(() {});
        log('========== Flash mode changed to: ${_flashMode.name}');
      } catch (e) {
        log('========== Failed to toggle flash: $e');
      }
    }
  }
}
