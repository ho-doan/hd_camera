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
  FlashMode _flashMode = FlashMode.auto;

  String? _imagePath;
  String? _videoPath;

  VideoPlayerController? _videoController;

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
                  if (_imagePath != null) Image.file(File(_imagePath!)),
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
              child: Container(
                margin: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(8.0)),
                  child: HdCameraWidget(
                    creationParams: {'cameraId': '0', 'resolution': 'high'},
                    onPlatformViewCreated: _onCameraViewCreated,
                    onControllerCreated: _onControllerCreated,
                  ),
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
                  IconButton(
                    onPressed: _toggleFlash,
                    icon: Icon(
                      _flashMode == FlashMode.screen
                          ? Icons.flash_on
                          : Icons.flash_off,
                    ),
                    tooltip: 'Toggle Flash',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onCameraViewCreated(int id) {
    log('Camera view created with id: $id');
  }

  void _onControllerCreated(CameraController controller) {
    _cameraController = controller;
    log('Camera controller created');
  }

  void _capturePhoto() async {
    if (_cameraController != null) {
      try {
        final imagePath = await _cameraController!.capturePhoto();
        log('Photo captured: $imagePath');
        setState(() {
          _imagePath = imagePath;
        });
      } catch (e) {
        log('Failed to capture photo: $e');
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
          log('Recording stopped: $videoPath');
          setState(() {
            _videoPath = videoPath;
          });
        } else {
          await _cameraController!.startRecording();
          setState(() {
            _isRecording = true;
          });
          log('Recording started');
        }
      } catch (e) {
        log('Failed to toggle recording: $e');
      }
    }
  }

  void _switchCamera() async {
    if (_cameraController != null) {
      try {
        await _cameraController!.switchCamera();
        log('Camera switched');
      } catch (e) {
        log('Failed to switch camera: $e');
      }
    }
  }

  void _toggleFlash() async {
    if (_cameraController != null) {
      try {
        // _flashMode = _flashMode == FlashMode.on ? FlashMode.off : FlashMode.on;
        _flashMode =
            _flashMode == FlashMode.screen ? FlashMode.off : FlashMode.screen;
        await _cameraController!.setFlashMode(_flashMode);
        setState(() {});
        log('Flash mode changed to: ${_flashMode.name}');
      } catch (e) {
        log('Failed to toggle flash: $e');
      }
    }
  }
}
