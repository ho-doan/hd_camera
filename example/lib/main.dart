import 'package:flutter/material.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hd_camera/hd_camera.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String _platformVersion = 'Unknown';
  final _hdCameraPlugin = HdCamera();
  CameraController? _cameraController;
  bool _isRecording = false;
  FlashMode _flashMode = FlashMode.auto;

  @override
  void initState() {
    super.initState();
    initPlatformState();
  }

  // Platform messages are asynchronous, so we initialize in an async method.
  Future<void> initPlatformState() async {
    String platformVersion;
    // Platform messages may fail, so we use a try/catch PlatformException.
    // We also handle the message potentially returning null.
    try {
      platformVersion =
          await _hdCameraPlugin.getPlatformVersion() ??
          'Unknown platform version';
    } on PlatformException {
      platformVersion = 'Failed to get platform version.';
    }

    // If the widget was removed from the tree while the asynchronous platform
    // message was in flight, we want to discard the reply rather than calling
    // setState to update our non-existent appearance.
    if (!mounted) return;

    setState(() {
      _platformVersion = platformVersion;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('HD Camera Plugin Example')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Running on: $_platformVersion'),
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
                      _flashMode == FlashMode.on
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
    print('Camera view created with id: $id');
  }

  void _onControllerCreated(CameraController controller) {
    _cameraController = controller;
    print('Camera controller created');
  }

  void _capturePhoto() async {
    if (_cameraController != null) {
      try {
        final imagePath = await _cameraController!.capturePhoto();
        print('Photo captured: $imagePath');
      } catch (e) {
        print('Failed to capture photo: $e');
      }
    }
  }

  void _toggleRecording() async {
    if (_cameraController != null) {
      try {
        if (_isRecording) {
          final videoPath = await _cameraController!.stopRecording();
          setState(() {
            _isRecording = false;
          });
          print('Recording stopped: $videoPath');
        } else {
          await _cameraController!.startRecording();
          setState(() {
            _isRecording = true;
          });
          print('Recording started');
        }
      } catch (e) {
        print('Failed to toggle recording: $e');
      }
    }
  }

  void _switchCamera() async {
    if (_cameraController != null) {
      try {
        await _cameraController!.switchCamera();
        print('Camera switched');
      } catch (e) {
        print('Failed to switch camera: $e');
      }
    }
  }

  void _toggleFlash() async {
    if (_cameraController != null) {
      try {
        _flashMode = _flashMode == FlashMode.on ? FlashMode.off : FlashMode.on;
        await _cameraController!.setFlashMode(_flashMode);
        setState(() {});
        print('Flash mode changed to: ${_flashMode.name}');
      } catch (e) {
        print('Failed to toggle flash: $e');
      }
    }
  }
}
