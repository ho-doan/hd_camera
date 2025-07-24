package com.hodoan.hd_camera

import android.util.Log
import androidx.annotation.OptIn
import androidx.camera.video.ExperimentalPersistentRecording
import io.flutter.plugin.common.BinaryMessenger

class ButtonEvent : OnChangedStreamHandler() {
    fun hasEvent() = eventSink != null
    private var eventSink: PigeonEventSink<Any>? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<Any>) {
        Log.d(ButtonEvent::class.simpleName, "========== onListen: $sink")
        eventSink = sink
    }

    override fun onCancel(p0: Any?) {
        eventSink = null
        super.onCancel(p0)
    }

    fun success(path: String) {
        Log.d(ButtonEvent::class.simpleName, "success: ${eventSink != null}")
        eventSink?.success(path)
    }

    fun error(err: String, message: String?) {
        eventSink?.error("ERROR", err, message)
    }
}

class CameraStateEvent : OnChangedStreamHandler() {
    private var eventSink: PigeonEventSink<Any>? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<Any>) {
        eventSink = sink
    }

    override fun onCancel(p0: Any?) {
        eventSink = null
        super.onCancel(p0)
    }

    fun success(state: CameraState) {
        eventSink?.success(state)
    }

    fun error(err: String, message: String?) {
        eventSink?.error("ERROR", err, message)
    }
}

class CameraControllerImpl(
    private val binaryMessenger: BinaryMessenger,
    private val viewId: Int,
    private val view: CameraView
) :
    CameraControllerHostApi {
    init {
        CameraControllerHostApi.setUp(binaryMessenger, this, "$viewId")
    }

    var buttonEvent: ButtonEvent = ButtonEvent()
    private var stateEvent: CameraStateEvent = CameraStateEvent()

    companion object {
        private val TAG = CameraControllerImpl::class.simpleName
    }

    private var state: CameraState = CameraState(
        isRecording = false,
        isRecordingVideo = false,
        isPaused = false,
        isImageStreamActive = false,
        isVolumeButtonCaptureEnabled = false,
        maxZoom = 1.0,
        viewId = viewId.toLong(),
        brightnessThreshold = 0.3,
        currentZoom = 1.0,
        currentFlashMode = FlashMode.OFF
    )

    override fun getCameraState(): CameraState = state

    override fun initialize(callback: (Result<MessageData>) -> Unit) {
        try {
            OnChangedStreamHandler.register(binaryMessenger, buttonEvent, "$viewId.volume")
            OnChangedStreamHandler.register(binaryMessenger, stateEvent, "$viewId.camera")
            view.initialize(callback)
        } catch (e: Exception) {
            callback(Result.failure(e))
        }
    }

    override fun dispose(callback: (Result<MessageData>) -> Unit) {
        view.release()
        callback(Result.success(MessageData(Code.SUCCESS)))
    }

    override fun setVideoQuality(
        videoQuality: ResolutionQuality,
        callback: (Result<MessageData>) -> Unit
    ) {
        view.setQualityVideo(videoQuality) {
            callback(Result.success(MessageData(Code.SUCCESS)))
        }
    }

    @OptIn(ExperimentalPersistentRecording::class)
    override fun startRecording(callback: (Result<MessageData>) -> Unit) {
        view.startRecording { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "RECORDING_FAILED",
                            null, "Failed to start recording"
                        )
                    )
                )
            }
        }
    }

    override fun stopRecording(callback: (Result<MessageData>) -> Unit) {
        view.stopRecording { videoPath ->
            if (videoPath != null) {
                callback(Result.success(MessageData(Code.SUCCESS, data = videoPath)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "STOP_RECORDING_FAILED",
                            null, "Failed to stop recording"
                        )
                    )
                )
            }
        }
    }

    override fun capturePhoto(callback: (Result<MessageData>) -> Unit) {
        view.capturePhoto { imagePath ->
            if (imagePath != null) {
                callback(Result.success(MessageData(Code.SUCCESS, data = imagePath)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "CAPTURE_FAILED",
                            null, "Failed to capture photo"
                        )
                    )
                )
            }
        }
    }

    override fun focus(x: Double, y: Double, callback: (Result<MessageData>) -> Unit) {
        view.focus(x, y) { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(Result.success(MessageData(Code.ERROR)))
            }
        }
    }

    override fun setFlashMode(
        flashMode: FlashMode,
        callback: (Result<MessageData>) -> Unit
    ) {
        view.setFlashMode(flashMode) { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(Result.success(MessageData(Code.ERROR)))
            }
        }
    }

    override fun setResolutionPreset(
        resolutionPreset: ResolutionPresetEnum,
        callback: (Result<MessageData>) -> Unit
    ) {
        val res = ResolutionPreset.fromResolutionPresetEnum(resolutionPreset)
        view.setTargetResolution(res.width, res.height)
        callback(Result.success(MessageData(Code.SUCCESS)))
    }

    override fun setResolutionQuality(
        resolutionQuality: ResolutionQuality,
        callback: (Result<MessageData>) -> Unit
    ) {
        view.setQualityVideo(resolutionQuality) { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(Result.success(MessageData(Code.ERROR)))
            }
        }
    }

    override fun switchCamera(callback: (Result<MessageData>) -> Unit) {
        view.switchCamera { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "SWITCH_CAMERA_FAILED",
                            null, "Failed to switch camera"
                        )
                    )
                )
            }
        }
    }

    override fun setZoom(zoom: Double, callback: (Result<MessageData>) -> Unit) {
        view.setZoom(zoom) { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "SET_ZOOM_FAILED",
                            null, "Failed to set zoom"
                        )
                    )
                )
            }
        }
    }

    override fun getZoom(callback: (Result<MessageData>) -> Unit) {
        val zoom = view.getZoom()
        callback(Result.success(MessageData(Code.SUCCESS, data = zoom)))
    }

    override fun getMaxZoom(callback: (Result<MessageData>) -> Unit) {
        try {
            callback(
                Result.success(
                    MessageData(
                        Code.SUCCESS,
                        data = view.getMaxZoom()
                    )
                )
            )
        } catch (e: Exception) {
            callback(Result.failure(e))
        }
    }

    override fun getFlashMode(callback: (Result<MessageData>) -> Unit) {
        callback(Result.success(MessageData(Code.SUCCESS, data = view.getFlashMode())))
    }

    override fun getResolutionPreset(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun getResolutionQuality(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun pauseCamera(callback: (Result<MessageData>) -> Unit) {
        view.pauseCamera { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "PAUSE_CAMERA_FAILED",
                            null,
                            "Failed to pause camera",
                        )
                    )
                )
            }
        }
    }

    override fun resumeCamera(callback: (Result<MessageData>) -> Unit) {
        view.resumeCamera { success ->
            if (success) {
                callback(Result.success(MessageData(Code.SUCCESS)))
            } else {
                callback(
                    Result.success(
                        MessageData(
                            Code.ERROR,
                            "RESUME_CAMERA_FAILED",
                            null,
                            "Failed to resume camera",
                        )
                    )
                )
            }
        }
    }

    override fun setTargetResolution(
        width: Long,
        height: Long,
        callback: (Result<MessageData>) -> Unit
    ) {
        view.setTargetResolution(width.toInt(), height.toInt())
        callback(Result.success(MessageData(Code.SUCCESS)))
    }

    override fun isPaused(callback: (Result<MessageData>) -> Unit) {
        callback(Result.success(MessageData(Code.SUCCESS, data = view.isPaused())))
    }

    override fun getMaxResolution(callback: (Result<MessageData>) -> Unit) {
        val maxResolution = view.getMaxResolution()
        if (maxResolution != null) {
            callback(
                Result.success(
                    MessageData(
                        Code.SUCCESS,
                        data = ResolutionPresetModel(
                            maxResolution.width.toLong(),
                            maxResolution.height.toLong()
                        )
                    )
                )
            )
        } else {
            callback(
                Result.success(
                    MessageData(
                        Code.ERROR,
                        "GET_MAX_RESOLUTION_FAILED",
                        null,
                        null
                    )
                )
            )
        }
    }

    override fun getAvailableResolutions(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun getAvailableResolutionQualities(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun getAvailableFlashModes(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun enableVolumeButtonCapture(callback: (Result<MessageData>) -> Unit) {
        view.enableVolumeButtonCapture(callback)
        callback(Result.success(MessageData(Code.SUCCESS)))
    }

    override fun disableVolumeButtonCapture(callback: (Result<MessageData>) -> Unit) {
        view.disableVolumeButtonCapture()
        callback(Result.success(MessageData(Code.SUCCESS)))
    }

    override fun debugResolutionMatching(
        width: Long,
        height: Long,
        callback: (Result<MessageData>) -> Unit
    ) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun isVolumeButtonCaptureEnabled(callback: (Result<MessageData>) -> Unit) {
        val result = view.isVolumeButtonCaptureEnabled()
        callback(Result.success(MessageData(Code.SUCCESS, data = result)))
    }

    override fun setBrightnessThreshold(
        brightnessThreshold: Double,
        callback: (Result<MessageData>) -> Unit
    ) {
        view.setBrightnessThreshold(brightnessThreshold)
        callback(Result.success(MessageData(Code.SUCCESS)))
    }

    override fun getBrightnessThreshold(callback: (Result<MessageData>) -> Unit) {
        callback(Result.success(MessageData(Code.SUCCESS, data = view.brightnessThreshold)))
    }

    override fun startImageStream(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }

    override fun stopImageStream(callback: (Result<MessageData>) -> Unit) {
        Log.d(CameraControllerImpl::class.simpleName, "Not yet implemented")
    }
}