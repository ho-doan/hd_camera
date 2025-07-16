import 'dart:async';
import 'dart:developer' show log;
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:hd_camera/hd_camera.dart';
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
  CameraController? _cameraController;
  bool _isRecording = false;
  FlashMode _flashMode = FlashMode.off;
  bool _volumeButtonCaptureEnabled = false;

  String? _imagePath;
  String? _videoPath;

  Size? maxResolution;

  Size? _selectedResolution;

  bool _isCameraPaused = false;

  double _maxZoom = 1.0;

  double _zoom = 1.0;

  VideoPlayerController? _videoController;

  VideoQuality _videoQuality = VideoQuality.highest;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _cameraController?.dispose();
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
                aspectRatio: _selectedResolution?.aspectRatio ?? 1,
                child: HdCameraWidget(
                  creationParams: {'cameraId': '0', 'resolution': 'high'},
                  onPlatformViewCreated: _onCameraViewCreated,
                  onControllerCreated: _onControllerCreated,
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
                        FlashMode.screen => Icons.flashlight_on,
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
                        _cameraController?.resumeCamera();
                      } else {
                        _cameraController?.pauseCamera();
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
                        _cameraController?.setTargetResolution(value);
                      },
                      itemBuilder:
                          (context) => [
                            for (int i = 1; i <= 10; i++)
                              PopupMenuItem(
                                value: Size(
                                  (maxResolution!.width * (i / 10)),
                                  (maxResolution!.height * (i / 10)),
                                ),
                                child: Text(
                                  '${(maxResolution!.width * (i / 10)).toInt()}x${(maxResolution!.height * (i / 10)).toInt()}',
                                ),
                              ),
                          ],
                      child: Text(
                        '${_selectedResolution?.width.toInt()}x${_selectedResolution?.height.toInt()}',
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
                  PopupMenuButton<VideoQuality>(
                    initialValue: _videoQuality,
                    onSelected: (value) {
                      log('========== Selected: $value');
                      setState(() {
                        _videoQuality = value;
                      });
                    },
                    itemBuilder:
                        (context) => [
                          for (var quality in VideoQuality.values)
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
                        _cameraController?.setZoom(_zoom);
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

  void _onCameraViewCreated(int id) {
    log('========== Camera view created with id: $id');
  }

  void _onControllerCreated(CameraController controller) async {
    _cameraController = controller;

    await controller.init();

    // Enable volume button capture by default
    final volumeCaptureStream = await controller.enableVolumeButtonCapture();
    volumeCaptureStream.listen((imagePath) {
      log('========== Photo captured via volume button: $imagePath');
      setState(() {
        _imagePath = imagePath;
      });
    });

    _maxZoom = await _cameraController!.getMaxZoom();

    setState(() {
      _volumeButtonCaptureEnabled = true;
    });

    log('========== Camera controller created');
    try {
      maxResolution = await controller.getMaxResolution();
      setState(() {});
    } catch (e) {
      log('========== Failed to get max resolution: $e');
    }
    log('========== Max resolution: $maxResolution');
  }

  void _toggleVolumeButtonCapture() async {
    if (_cameraController != null) {
      if (_volumeButtonCaptureEnabled) {
        await _cameraController!.disableVolumeButtonCapture();
        setState(() {
          _volumeButtonCaptureEnabled = false;
        });
      } else {
        final volumeCaptureStream =
            await _cameraController!.enableVolumeButtonCapture();
        volumeCaptureStream.listen((imagePath) {
          log('========== Photo captured via volume button: $imagePath');
          setState(() {
            _imagePath = imagePath;
          });
        });
        setState(() {
          _volumeButtonCaptureEnabled = true;
        });
      }
    }
  }

  void _capturePhoto() async {
    if (_cameraController != null) {
      try {
        final imagePath = await _cameraController!.capturePhoto();
        log('========== Photo captured: $imagePath');
        setState(() {
          _imagePath = imagePath;
        });
      } catch (e) {
        log('========== Failed to capture photo: $e');
      }
    }
  }

  void _toggleRecording() async {
    if (_cameraController != null) {
      try {
        if (_isRecording) {
          final videoPath = await _cameraController!.stopRecording();
          _videoController = VideoPlayerController.file(File(videoPath))
            ..initialize();
          setState(() {
            _isRecording = false;
          });
          log('========== Recording stopped: $videoPath');
          setState(() {
            _videoPath = videoPath;
          });
        } else {
          await _cameraController!.startRecording(quality: _videoQuality);
          setState(() {
            _isRecording = true;
          });
          log('========== Recording started');
        }
      } catch (e) {
        log('========== Failed to toggle recording: $e');
      }
    }
  }

  void _switchCamera() async {
    if (_cameraController != null) {
      try {
        await _cameraController!.switchCamera();
        log('========== Camera switched');
        maxResolution = await _cameraController!.getMaxResolution();
        _maxZoom = await _cameraController!.getMaxZoom();
        setState(() {});
      } catch (e) {
        log('========== Failed to switch camera: $e');
      }
    }
  }

  void _toggleFlash() async {
    if (_cameraController != null) {
      try {
        final newFlashMode = switch (_flashMode) {
          FlashMode.off => FlashMode.on,
          FlashMode.on => FlashMode.torch,
          FlashMode.torch => FlashMode.auto,
          FlashMode.auto => FlashMode.screen,
          FlashMode.screen => FlashMode.off,
        };
        _flashMode = newFlashMode;
        await _cameraController!.setFlashMode(_flashMode);
        setState(() {});
        log('========== Flash mode changed to: ${_flashMode.name}');
      } catch (e) {
        log('========== Failed to toggle flash: $e');
      }
    }
  }
}
