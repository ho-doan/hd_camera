package com.hodoan.hd_camera

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.MediaRecorder
import android.os.Environment
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.io.File
import java.text.SimpleDateFormat
import java.util.*

class CameraControllerPlugin : MethodCallHandler {
    private val channel = MethodChannel(FlutterEngineProvider.getBinaryMessenger(), "hd_camera_controller")
    private val cameraViews = mutableMapOf<Int, CameraView>()
    
    init {
        channel.setMethodCallHandler(this)
    }

    fun registerCameraView(viewId: Int, cameraView: CameraView) {
        cameraViews[viewId] = cameraView
    }

    fun unregisterCameraView(viewId: Int) {
        cameraViews.remove(viewId)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        val viewId = call.argument<Int>("viewId")
        if (viewId == null) {
            result.error("INVALID_ARGUMENT", "viewId is required", null)
            return
        }

        val cameraView = cameraViews[viewId]
        if (cameraView == null) {
            result.error("CAMERA_NOT_FOUND", "Camera view not found for id: $viewId", null)
            return
        }

        when (call.method) {
            "focus" -> handleFocus(call, result, cameraView)
            "capturePhoto" -> handleCapturePhoto(call, result, cameraView)
            "startRecording" -> handleStartRecording(call, result, cameraView)
            "stopRecording" -> handleStopRecording(call, result, cameraView)
            "switchCamera" -> handleSwitchCamera(call, result, cameraView)
            "setFlashMode" -> handleSetFlashMode(call, result, cameraView)
            "getFlashMode" -> handleGetFlashMode(call, result, cameraView)
            "setZoom" -> handleSetZoom(call, result, cameraView)
            "getZoom" -> handleGetZoom(call, result, cameraView)
            "getMaxZoom" -> handleGetMaxZoom(call, result, cameraView)
            "isRecording" -> handleIsRecording(call, result, cameraView)
            "startImageStream" -> handleStartImageStream(call, result, cameraView)
            "stopImageStream" -> handleStopImageStream(call, result, cameraView)
            "isImageStreamActive" -> handleIsImageStreamActive(call, result, cameraView)
            "setTargetResolution" -> handleSetTargetResolution(call, result, cameraView)
            "dispose" -> handleDispose(call, result, cameraView)
            else -> result.notImplemented()
        }
    }

    private fun handleFocus(call: MethodCall, result: Result, cameraView: CameraView) {
        val x = call.argument<Double>("x") ?: 0.5
        val y = call.argument<Double>("y") ?: 0.5
        
        cameraView.focus(x, y) { success ->
            if (success) {
                result.success(null)
            } else {
                result.error("FOCUS_FAILED", "Failed to focus camera", null)
            }
        }
    }

    private fun handleCapturePhoto(call: MethodCall, result: Result, cameraView: CameraView) {
        cameraView.capturePhoto { imagePath ->
            if (imagePath != null) {
                result.success(imagePath)
            } else {
                result.error("CAPTURE_FAILED", "Failed to capture photo", null)
            }
        }
    }

    private fun handleStartRecording(call: MethodCall, result: Result, cameraView: CameraView) {
        cameraView.startRecording { success ->
            if (success) {
                result.success(null)
            } else {
                result.error("RECORDING_FAILED", "Failed to start recording", null)
            }
        }
    }

    private fun handleStopRecording(call: MethodCall, result: Result, cameraView: CameraView) {
        cameraView.stopRecording { videoPath ->
            if (videoPath != null) {
                result.success(videoPath)
            } else {
                result.error("STOP_RECORDING_FAILED", "Failed to stop recording", null)
            }
        }
    }

    private fun handleSwitchCamera(call: MethodCall, result: Result, cameraView: CameraView) {
        cameraView.switchCamera { success ->
            if (success) {
                result.success(null)
            } else {
                result.error("SWITCH_CAMERA_FAILED", "Failed to switch camera", null)
            }
        }
    }

    private fun handleSetFlashMode(call: MethodCall, result: Result, cameraView: CameraView) {
        val mode = call.argument<String>("mode") ?: "auto"
        cameraView.setFlashMode(mode) { success ->
            if (success) {
                result.success(null)
            } else {
                result.error("SET_FLASH_FAILED", "Failed to set flash mode", null)
            }
        }
    }

    private fun handleGetFlashMode(call: MethodCall, result: Result, cameraView: CameraView) {
        val mode = cameraView.getFlashMode()
        result.success(mode)
    }

    private fun handleSetZoom(call: MethodCall, result: Result, cameraView: CameraView) {
        val zoom = call.argument<Double>("zoom") ?: 1.0
        cameraView.setZoom(zoom) { success ->
            if (success) {
                result.success(null)
            } else {
                result.error("SET_ZOOM_FAILED", "Failed to set zoom", null)
            }
        }
    }

    private fun handleGetZoom(call: MethodCall, result: Result, cameraView: CameraView) {
        val zoom = cameraView.getZoom()
        result.success(zoom)
    }

    private fun handleGetMaxZoom(call: MethodCall, result: Result, cameraView: CameraView) {
        val maxZoom = cameraView.getMaxZoom()
        result.success(maxZoom)
    }

    private fun handleIsRecording(call: MethodCall, result: Result, cameraView: CameraView) {
        val recording = cameraView.isRecording()
        result.success(recording)
    }

    private fun handleStartImageStream(call: MethodCall, result: Result, cameraView: CameraView) {
        // Note: This is a simplified implementation
        // In a real app, you'd need to pass the callback from Flutter
        cameraView.startImageStream { imageProxy ->
            // Process image here
            imageProxy.close()
        }
        result.success(null)
    }

    private fun handleStopImageStream(call: MethodCall, result: Result, cameraView: CameraView) {
        cameraView.stopImageStream()
        result.success(null)
    }

    private fun handleIsImageStreamActive(call: MethodCall, result: Result, cameraView: CameraView) {
        val active = cameraView.isImageStreamActive()
        result.success(active)
    }

    private fun handleSetTargetResolution(call: MethodCall, result: Result, cameraView: CameraView) {
        val width = call.argument<Int>("width") ?: 1920
        val height = call.argument<Int>("height") ?: 1080
        cameraView.setTargetResolution(width, height)
        result.success(null)
    }

    private fun handleDispose(call: MethodCall, result: Result, cameraView: CameraView) {
        cameraView.release()
        result.success(null)
    }
}

// Singleton to provide access to the Flutter engine's binary messenger
object FlutterEngineProvider {
    private var binaryMessenger: io.flutter.plugin.common.BinaryMessenger? = null
    
    fun setBinaryMessenger(messenger: io.flutter.plugin.common.BinaryMessenger) {
        binaryMessenger = messenger
    }
    
    fun getBinaryMessenger(): io.flutter.plugin.common.BinaryMessenger {
        return binaryMessenger ?: throw IllegalStateException("BinaryMessenger not initialized")
    }
} 