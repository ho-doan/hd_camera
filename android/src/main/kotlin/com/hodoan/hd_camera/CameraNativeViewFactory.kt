package com.hodoan.hd_camera

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.hardware.camera2.CameraCharacteristics
import android.media.AudioManager
import android.os.Build
import android.os.Environment
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import android.util.Size
import android.view.KeyEvent
import android.view.Surface
import android.view.TextureView
import android.view.View
import androidx.camera.core.Camera
import androidx.camera.core.CameraInfo
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCapture.ScreenFlash
import androidx.camera.core.ImageCapture.ScreenFlashListener
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.video.ExperimentalPersistentRecording
import androidx.camera.video.FallbackStrategy
import androidx.camera.video.FileOutputOptions
import androidx.camera.video.Quality
import androidx.camera.video.QualitySelector
import androidx.camera.video.Recorder
import androidx.camera.video.Recording
import androidx.camera.video.VideoCapture
import androidx.camera.video.VideoCapture.withOutput
import androidx.camera.video.VideoRecordEvent
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.concurrent.ExecutorService
import kotlin.math.abs

enum class ResolutionPreset(val width: Int, val height: Int) {
    LOW(640, 480),
    MEDIUM(1280, 720),
    HIGH(1920, 1080),
    VERY_HIGH(2560, 1440),
    ULTRA_HIGH(3840, 2160),
    MAX(4032, 3024);

    companion object {
        fun fromString(name: String): ResolutionPreset {
            return try {
                when (name.uppercase()) {
                    "VERY_HIGH" -> VERY_HIGH
                    "ULTRA_HIGH" -> ULTRA_HIGH
                    else -> valueOf(name.uppercase())
                }
            } catch (e: IllegalArgumentException) {
                MEDIUM // Default fallback
            }
        }
    }
}

interface ICameraPermissionRequest {
    fun requestPermission(): Boolean
    fun iLifecycleOwner(): LifecycleOwner?
}

class CameraNativeViewFactory(
    private val messenger: BinaryMessenger,
    private val iCameraPermissionRequest: ICameraPermissionRequest,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val creationParams = args as? Map<String?, Any?>
        return CameraNativeView(
            context,
            viewId,
            creationParams,
            messenger,
            iCameraPermissionRequest
        )
    }
}

class CameraNativeView(
    context: Context,
    viewId: Int,
    creationParams: Map<String?, Any?>?,
    private val messenger: BinaryMessenger,
    iCameraPermissionRequest: ICameraPermissionRequest,
) : PlatformView {

    private val cameraView: CameraView =
        CameraView(context, messenger, iCameraPermissionRequest)

    init {
        // Set the view ID for controller registration
        cameraView.setViewId(viewId)

        // Initialize camera view with parameters if provided
        creationParams?.let { params ->
            // Handle any initialization parameters here
            // For example: camera resolution, flash mode, etc.
        }
    }

    override fun getView(): View {
        return cameraView
    }

    override fun dispose() {
        cameraView.release()
    }
}

@SuppressLint("ViewConstructor")
class CameraView(
    context: Context,
    private val messenger: BinaryMessenger,
    private val iCameraPermissionRequest: ICameraPermissionRequest,
) : TextureView(context) {

    private var imageCapture: ImageCapture? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private var isRecording = false
    private var currentZoom = 1.0
    private var maxZoom = 1.0
    private var currentFlashMode = "off"
    private var viewId: Int = 0

    private var currentResolutionPreset = ResolutionPreset.MEDIUM
    private var availableResolutions: List<ResolutionPreset> = emptyList()

    private var videoCapture: VideoCapture<Recorder>? = null
    private var recording: Recording? = null
    private var imageAnalysis: ImageAnalysis? = null
    private var isImageStreamActive = false
    private var isPaused = false
    private var volumeButtonCaptureEnabled = false
    private var audioManager: AudioManager? = null
    private var vibrator: Vibrator? = null
    private var volumeButtonCaptureStream: io.flutter.plugin.common.EventChannel.EventSink? = null
    private var brightnessThreshold = 0.3 // 30% brightness threshold

    private var quality = Quality.HD
    private var qualityDefault = Quality.HD

    private lateinit var cameraExecutor: ExecutorService
    private var cameraSelector: CameraSelector = CameraSelector.DEFAULT_BACK_CAMERA

    private var isRecordingVideo = false
    private var lastResolutionPreset: ResolutionPreset? = null
    private var lastQuality: Quality = Quality.HIGHEST

    init {
        if (allPermissionsGranted()) {
            setupCamera()
        } else {
            requestPermissions()
        }
    }

    companion object {
        private const val TAG = "CameraXApp"
        private const val FILENAME_FORMAT = "yyyy-MM-dd-HH-mm-ss-SSS"
        val REQUIRED_PERMISSIONS =
            mutableListOf(
                Manifest.permission.CAMERA,
                Manifest.permission.RECORD_AUDIO
            ).apply {
                if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.P) {
                    add(Manifest.permission.WRITE_EXTERNAL_STORAGE)
                }
            }.toTypedArray()
    }

    fun setViewId(id: Int) {
        viewId = id
        // Register with controller plugin
        CameraControllerPlugin().registerCameraView(id, this)
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (recording != null || isRecording) return super.onKeyDown(keyCode, event)
        when (keyCode) {
            KeyEvent.KEYCODE_VOLUME_UP, KeyEvent.KEYCODE_VOLUME_DOWN -> {
                // Provide haptic feedback
                vibrator?.let { v ->
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        v.vibrate(
                            VibrationEffect.createOneShot(
                                50,
                                VibrationEffect.DEFAULT_AMPLITUDE
                            )
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        v.vibrate(50)
                    }
                }

                volumeButtonCaptureStream?.let {

                    capturePhoto { imagePath ->
                        if (imagePath != null) {
                            Log.d(
                                TAG,
                                "================ Photo captured via volume button: $imagePath"
                            )
                            // Send event to Flutter
                            it.success(imagePath)
                            // Additional haptic feedback for successful capture
                            vibrator?.let { v ->
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                    v.vibrate(
                                        VibrationEffect.createOneShot(
                                            100,
                                            VibrationEffect.DEFAULT_AMPLITUDE
                                        )
                                    )
                                } else {
                                    @Suppress("DEPRECATION")
                                    v.vibrate(100)
                                }
                            }
                        } else {
                            Log.e(TAG, "Failed to capture photo via volume button")
                            volumeButtonCaptureStream?.error(
                                "CAPTURE_ERROR",
                                "Failed to capture photo",
                                null
                            )
                        }
                    }
                    return true // Consume the event
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    private fun requestPermissions() =
        iCameraPermissionRequest.requestPermission()

    private fun allPermissionsGranted() = REQUIRED_PERMISSIONS.all {
        ContextCompat.checkSelfPermission(
            context, it
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun getResolutionForQuality(quality: Quality): Size {
        return when (quality) {
            Quality.SD -> Size(720, 480)
            Quality.HD -> Size(1280, 720)
            Quality.FHD -> Size(1920, 1080)
            Quality.UHD -> Size(3840, 2160)
            Quality.LOWEST -> Size(640, 480)
            else -> Size(1920, 1080)
        }
    }

    private fun getPresetForQuality(quality: Quality): ResolutionPreset {
        return when (quality) {
            Quality.SD -> ResolutionPreset.LOW
            Quality.HD -> ResolutionPreset.MEDIUM
            Quality.FHD -> ResolutionPreset.HIGH
            Quality.UHD -> ResolutionPreset.ULTRA_HIGH
            Quality.LOWEST -> ResolutionPreset.LOW
            else -> ResolutionPreset.HIGH
        }
    }

    private fun getCurrentPreviewSize(): Size {
        return if (isRecordingVideo) getResolutionForQuality(quality) else Size(
            currentResolutionPreset.width,
            currentResolutionPreset.height
        )
    }

    private fun getCurrentPreset(): ResolutionPreset {
        return if (isRecordingVideo) getPresetForQuality(quality) else currentResolutionPreset
    }

    private fun setupCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(context)
        cameraProviderFuture.addListener({
            cameraProvider = cameraProviderFuture.get()
            val preview = Preview.Builder().build().also {
                it.surfaceProvider = createSurfaceProvider()
            }
            // Create ScreenFlash first if needed
            val screenFlash = if (currentFlashMode == "screen") {
                object : ScreenFlash {
                    override fun apply(
                        expirationTimeMillis: Long,
                        screenFlashListener: ScreenFlashListener
                    ) {
                        // Implement screen flash logic here
                        // For now, just call onCompleted immediately
                        screenFlashListener.onCompleted()
                    }

                    override fun clear() {
                        // Clear screen flash effect
                    }
                }
            } else null

//            val resolutionSelector: ResolutionSelector = ResolutionSelector.Builder()
//                .setResolutionStrategy(
//                    ResolutionStrategy(
//                        size,
//                        ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
//                    )
//                ) // Fallback rule
//                .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
//                .build()

            val previewSize = getCurrentPreviewSize()
            imageCapture = ImageCapture.Builder()
                .setTargetResolution(previewSize)
                .setFlashMode(
                    when (currentFlashMode) {
                        "on" -> ImageCapture.FLASH_MODE_ON
                        "off" -> ImageCapture.FLASH_MODE_OFF
                        "auto" -> ImageCapture.FLASH_MODE_AUTO
                        "screen" -> ImageCapture.FLASH_MODE_SCREEN
                        else -> ImageCapture.FLASH_MODE_AUTO
                    }
                )
                .apply {
                    // Set ScreenFlash before building if needed
                    if (screenFlash != null) {
                        setScreenFlash(screenFlash)
                    }
                }
                .build()
//            val recorder = Recorder.Builder()
//                .setQualitySelector(
//                    QualitySelector.from(
//                        quality,
//                        FallbackStrategy.lowerQualityOrHigherThan(qualityDefault)
//                    )
//                )
//                .build()
//            videoCapture = withOutput(recorder)

            // Create ImageAnalysis for image stream
            imageAnalysis = ImageAnalysis.Builder()
                .setTargetResolution(Size(640, 480))
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()

            val lifecycleOwner = iCameraPermissionRequest.iLifecycleOwner()
            try {
                cameraProvider?.unbindAll()
                camera = cameraProvider?.bindToLifecycle(
                    lifecycleOwner!!,
                    cameraSelector,
                    preview,
                    imageCapture,
//                    videoCapture,
                    imageAnalysis
                )

                MethodChannel(
                    messenger,
                    "hd_camera_flutter_${viewId}"
                ).invokeMethod("onInitialized", {})

                val cameraInfo = camera?.cameraInfo

                val zoomState = cameraInfo?.zoomState?.value

                maxZoom = zoomState?.maxZoomRatio?.toDouble() ?: 1.0

                // Get available resolutions
                availableResolutions = getAvailableResolutions(cameraInfo)
            } catch (exc: Exception) {
                Log.e("CameraXApp", "Use case binding failed", exc)
            }
        }, ContextCompat.getMainExecutor(context))
    }

    private fun createSurfaceProvider(): Preview.SurfaceProvider {
        return Preview.SurfaceProvider { request ->
            if (isAvailable && surfaceTexture != null) {
                val surface = Surface(surfaceTexture)
                request.provideSurface(surface, ContextCompat.getMainExecutor(context)) {
                    surface.release()
                }
            } else {
                addOnLayoutChangeListener(object : OnLayoutChangeListener {
                    override fun onLayoutChange(
                        v: View?, left: Int, top: Int, right: Int, bottom: Int,
                        oldLeft: Int, oldTop: Int, oldRight: Int, oldBottom: Int
                    ) {
                        if (isAvailable && surfaceTexture != null) {
                            val surface = Surface(surfaceTexture)
                            request.provideSurface(
                                surface,
                                ContextCompat.getMainExecutor(context)
                            ) {
                                surface.release()
                            }
                            removeOnLayoutChangeListener(this)
                        }
                    }
                })
            }
        }
    }

    private var camera: Camera? = null

    @SuppressLint("RestrictedApi")
    private fun rebindCamera() {
        if (isRecordingVideo) {
            return rebindCameraForVideo()
        }
        cameraProvider?.unbindAll()
        val preview = Preview.Builder().build().also {
            it.surfaceProvider = createSurfaceProvider()
        }
        // Create ScreenFlash first if needed
        val screenFlash = if (currentFlashMode == "screen") {
            object : ScreenFlash {
                override fun apply(
                    expirationTimeMillis: Long,
                    screenFlashListener: ScreenFlashListener
                ) {
                    // Implement screen flash logic here
                    // For now, just call onCompleted immediately
                    screenFlashListener.onCompleted()
                }

                override fun clear() {
                    // Clear screen flash effect
                }
            }
        } else null

//        val resolutionSelector: ResolutionSelector = ResolutionSelector.Builder()
//            .setResolutionStrategy(
//                ResolutionStrategy(
//                    Size(currentResolutionPreset.width, currentResolutionPreset.height),
//                    ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
//                )
//            ) // Fallback rule
//            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
//            .build()

        Log.d(
            TAG,
            "================ Creating ImageCapture with resolution: ${currentResolutionPreset.width}x${currentResolutionPreset.height}"
        )
        val previewSize = getCurrentPreviewSize()
        imageCapture = ImageCapture.Builder()
            .setTargetResolution(previewSize)
            .setFlashMode(
                when (currentFlashMode) {
                    "on" -> ImageCapture.FLASH_MODE_ON
                    "off" -> ImageCapture.FLASH_MODE_OFF
                    "auto" -> ImageCapture.FLASH_MODE_AUTO
                    "screen" -> ImageCapture.FLASH_MODE_SCREEN
                    else -> ImageCapture.FLASH_MODE_OFF
                }
            )
            .apply {
                // Set ScreenFlash before building if needed
                if (screenFlash != null) {
                    setScreenFlash(screenFlash)
                }
            }
            .build()
        if (recording == null) {
            val recorder = Recorder.Builder()
                .setQualitySelector(
                    QualitySelector.from(
                        quality,
                        FallbackStrategy.lowerQualityOrHigherThan(qualityDefault)
                    )
                )
                .build()
            videoCapture = withOutput(recorder)
        }

        // Recreate ImageAnalysis if needed
        imageAnalysis = ImageAnalysis.Builder()
            .setTargetResolution(Size(640, 480))
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .build()
        val lifecycleOwner = iCameraPermissionRequest.iLifecycleOwner()
        try {
            camera = cameraProvider?.bindToLifecycle(
                lifecycleOwner!!,
                cameraSelector,
                preview,
                imageCapture,
                videoCapture,
                imageAnalysis
            )

            if (currentFlashMode == "torch") {
                camera?.cameraControl?.enableTorch(true)
            } else {
                camera?.cameraControl?.enableTorch(false)
            }

            if (recording != null) {
                recording!!.resume()
            }
        } catch (exc: Exception) {
            Log.e("CameraXApp", "Use case binding failed", exc)
        }
    }

    @SuppressLint("RestrictedApi")
    private fun rebindCameraForVideo() {
        cameraProvider?.unbindAll()
        val preview = Preview.Builder().build().also {
            it.surfaceProvider = createSurfaceProvider()
        }
        // Create ScreenFlash first if needed
        val screenFlash = if (currentFlashMode == "screen") {
            object : ScreenFlash {
                override fun apply(
                    expirationTimeMillis: Long,
                    screenFlashListener: ScreenFlashListener
                ) {
                    // Implement screen flash logic here
                    // For now, just call onCompleted immediately
                    screenFlashListener.onCompleted()
                }

                override fun clear() {
                    // Clear screen flash effect
                }
            }
        } else null

//        val resolutionSelector: ResolutionSelector = ResolutionSelector.Builder()
//            .setResolutionStrategy(
//                ResolutionStrategy(
//                    Size(currentResolutionPreset.width, currentResolutionPreset.height),
//                    ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
//                )
//            ) // Fallback rule
//            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
//            .build()

        Log.d(
            TAG,
            "================ Creating ImageCapture with resolution: ${currentResolutionPreset.width}x${currentResolutionPreset.height}"
        )
        if (recording == null) {
            val recorder = Recorder.Builder()
                .setQualitySelector(
                    QualitySelector.from(
                        quality,
                        FallbackStrategy.lowerQualityOrHigherThan(qualityDefault)
                    )
                )
                .build()
            videoCapture = withOutput(recorder)
        }

        val lifecycleOwner = iCameraPermissionRequest.iLifecycleOwner()
        try {
            camera = cameraProvider?.bindToLifecycle(
                lifecycleOwner!!,
                cameraSelector,
                preview,
//                imageCapture,
                videoCapture,
//                imageAnalysis
            )

            if (currentFlashMode == "torch") {
                camera?.cameraControl?.enableTorch(true)
            } else {
                camera?.cameraControl?.enableTorch(false)
            }

            if (recording != null) {
                recording!!.resume()
            }
        } catch (exc: Exception) {
            Log.e("CameraXApp", "Use case binding failed", exc)
        }
    }

    fun focus(x: Double, y: Double, callback: (Boolean) -> Unit) {
        // Implement focus logic
        callback(true)
    }

    fun capturePhoto(callback: (String?) -> Unit) {
        if (isRecording || recording != null) return callback(null)
        val imageCapture = imageCapture ?: return callback(null)
        Log.d(
            TAG,
            "================ Capturing photo with current resolution: ${currentResolutionPreset.name} (${currentResolutionPreset.width}x${currentResolutionPreset.height})"
        )
        val photoFile = File(
            context.getExternalFilesDir(Environment.DIRECTORY_PICTURES),
            SimpleDateFormat(FILENAME_FORMAT, Locale.US)
                .format(System.currentTimeMillis()) + ".jpg"
        )
        val outputOptions = ImageCapture.OutputFileOptions.Builder(photoFile).build()
        imageCapture.takePicture(
            outputOptions,
            ContextCompat.getMainExecutor(context),
            object : ImageCapture.OnImageSavedCallback {
                override fun onImageSaved(output: ImageCapture.OutputFileResults) {
                    Log.d(
                        TAG,
                        "================ Photo saved successfully: ${photoFile.absolutePath}"
                    )
                    callback(photoFile.absolutePath)
                }

                override fun onError(exc: ImageCaptureException) {
                    Log.e(TAG, "Failed to capture photo", exc)
                    callback(null)
                }
            }
        )
    }

    private var file: File? = null

    fun setQualityVideo(qualityStr: String = "HIGHEST", callback: (Boolean) -> Unit) {
        isRecordingVideo = true
        lastResolutionPreset = currentResolutionPreset
        lastQuality = quality
        // Map qualityStr to Quality
        quality = when (qualityStr.uppercase()) {
            "SD" -> Quality.SD
            "HD" -> Quality.HD
            "FHD" -> Quality.FHD
            "UHD" -> Quality.UHD
            "LOWEST" -> Quality.LOWEST
            else -> Quality.HIGHEST
        }
        dispose()
        setupCamera()
        rebindCamera()
        callback(true)
    }

    @ExperimentalPersistentRecording
    fun startRecording(qualityStr: String = "HIGHEST", callback: (Boolean) -> Unit) {
        val videoCapture = videoCapture ?: return callback(false)
        val videoFile = File(
            context.getExternalFilesDir(Environment.DIRECTORY_MOVIES),
            SimpleDateFormat(FILENAME_FORMAT, Locale.US)
                .format(System.currentTimeMillis()) + ".mp4"
        )
        file = videoFile
        val outputOptions = FileOutputOptions.Builder(videoFile).build()

        val recorder = Recorder.Builder()
            .setQualitySelector(
                QualitySelector.from(
                    quality,
                    FallbackStrategy.lowerQualityOrHigherThan(qualityDefault)
                )
            )
            .build()
        this.videoCapture = withOutput(recorder)

        if (currentFlashMode == "on") {
            camera?.cameraControl?.enableTorch(true)
        }

        if (currentFlashMode == "auto") {
            imageAnalysis?.setAnalyzer(ContextCompat.getMainExecutor(context)) { imageProxy ->
                val brightness = analyzeBrightness(imageProxy)
                val shouldFlash = shouldEnableFlash(brightness)

                if (shouldFlash) {
                    Log.d(
                        TAG,
                        "================ Auto-enabling flash due to low brightness: $brightness"
                    )
                    camera?.cameraControl?.enableTorch(true)
                }
                imageProxy.close()
                imageAnalysis?.clearAnalyzer()
            }
        }

        recording = this.videoCapture?.output
            ?.prepareRecording(context, outputOptions)
            ?.asPersistentRecording()
            ?.withAudioEnabled()
            ?.start(ContextCompat.getMainExecutor(context)) { event ->
                when (event) {
                    is VideoRecordEvent.Start -> {
                        isRecording = true
                        callback(true)
                    }

                    is VideoRecordEvent.Finalize -> {
                        // Recording finished
                        isRecording = false
                    }
                }
            }

        // TODO(ho.doan): recheck this
        //  setup quality => recording == Pending
        //  rebindCamera => recording working
        rebindCamera()
    }

    fun stopRecording(callback: (String?) -> Unit) {
        if (isRecording && recording != null) {
            recording?.stop()
            // The file path will be available in the Finalize event of the startRecording callback
            // You may want to store the file path and return it here, or use a listener pattern
            callback(file?.path)
            recording = null
            isRecording = false
            camera?.cameraControl?.enableTorch(false)
        } else {
            callback(null)
        }
        isRecordingVideo = false
        if (lastResolutionPreset != null) {
            currentResolutionPreset = lastResolutionPreset!!
            rebindCamera()
        }
    }

    fun switchCamera(callback: (Boolean) -> Unit) {
        if (recording != null) {
            recording!!.pause()
        }
        cameraSelector = if (cameraSelector == CameraSelector.DEFAULT_BACK_CAMERA) {
            CameraSelector.DEFAULT_FRONT_CAMERA
        } else {
            CameraSelector.DEFAULT_BACK_CAMERA
        }
        // Re-bind use cases with the new selector
        rebindCamera()
        callback(true)
    }

    fun setFlashMode(mode: String, callback: (Boolean) -> Unit) {
        currentFlashMode = mode
        rebindCamera()
        callback(true)
    }

    fun getFlashMode(): String {
        return currentFlashMode
    }

    fun setZoom(zoom: Double, callback: (Boolean) -> Unit) {
        maxZoom = getMaxZoom()
        if (zoom in 1.0..maxZoom) {
            currentZoom = zoom
            camera?.cameraControl?.setZoomRatio(zoom.toFloat())
            // Implement zoom setting logic
            callback(true)
        } else {
            callback(false)
        }
    }

    fun getZoom(): Double {
        return currentZoom
    }

    fun getMaxZoom(): Double {
        return (camera?.cameraInfo?.zoomState?.value?.maxZoomRatio ?: maxZoom).toDouble()
    }

    fun isRecording(): Boolean {
        return isRecording
    }

    fun startImageStream(callback: (ImageProxy) -> Unit) {
        if (imageAnalysis != null) {
            isImageStreamActive = true
            imageAnalysis?.setAnalyzer(ContextCompat.getMainExecutor(context)) { imageProxy ->
                if (isImageStreamActive) {
                    callback(imageProxy)
                } else {
                    imageProxy.close()
                }
            }
        }
    }

    fun stopImageStream() {
        isImageStreamActive = false
        imageAnalysis?.clearAnalyzer()
    }

    fun isImageStreamActive(): Boolean {
        return isImageStreamActive
    }

    fun setResolutionPreset(preset: ResolutionPreset) {
        Log.d(
            TAG,
            "================ Setting resolution preset to ${preset.name} (${preset.width}x${preset.height})"
        )
        currentResolutionPreset = preset
        // Force rebind to apply new resolution
        rebindCamera()
        // Debug after setting
        debugResolution()
    }

    fun setTargetResolution(width: Int, height: Int) {
        // Get max resolution first
        val maxResolution = getMaxResolution()
        if (maxResolution != null) {
            Log.d(
                TAG,
                "================ Max resolution available: ${maxResolution.width}x${maxResolution.height}"
            )

            // Calculate target resolution based on percentage of max width
            val maxWidth = maxResolution.width
            val maxHeight = maxResolution.height
            val targetWidth = (maxWidth * width / 100)
            val targetHeight = (maxHeight * height / 100)

            Log.d(
                TAG,
                "================ Calculated target resolution: ${targetWidth}x${targetHeight} (${width}% of max width)"
            )

            // Debug the matching process
            debugResolutionMatching(targetWidth, targetHeight)

            // Find the closest preset using multiple criteria
            val closestPreset = ResolutionPreset.values().minByOrNull { preset ->
                // Calculate multiple factors for better matching
                val pixelDiff = abs(preset.width * preset.height - targetWidth * targetHeight)
                val aspectRatioDiff = abs(
                    (preset.width.toDouble() / preset.height.toDouble()) -
                            (targetWidth.toDouble() / targetHeight.toDouble())
                )
                val widthDiff = abs(preset.width - targetWidth)
                val heightDiff = abs(preset.height - targetHeight)

                // Weighted scoring: prioritize aspect ratio, then pixel count, then individual dimensions
                val aspectRatioWeight = 1000.0 // High weight for aspect ratio
                val pixelWeight = 1.0 // Medium weight for total pixels
                val dimensionWeight = 0.1 // Low weight for individual dimensions

                val score = (aspectRatioDiff * aspectRatioWeight) +
                        (pixelDiff * pixelWeight) +
                        ((widthDiff + heightDiff) * dimensionWeight)

                score
            } ?: ResolutionPreset.MEDIUM

            Log.d(
                TAG,
                "================ Setting target resolution to ${targetWidth}x${targetHeight}, using preset: ${closestPreset.name} (${closestPreset.width}x${closestPreset.height})"
            )
            setResolutionPreset(closestPreset)
        } else {
            Log.w(TAG, "Max resolution not available, using default calculation")
            // Fallback to original logic
            debugResolutionMatching(width, height)

            val closestPreset = ResolutionPreset.values().minByOrNull { preset ->
                val pixelDiff = abs(preset.width * preset.height - width * height)
                val aspectRatioDiff = abs(
                    (preset.width.toDouble() / preset.height.toDouble()) -
                            (width.toDouble() / height.toDouble())
                )
                val widthDiff = abs(preset.width - width)
                val heightDiff = abs(preset.height - height)

                val aspectRatioWeight = 1000.0
                val pixelWeight = 1.0
                val dimensionWeight = 0.1

                val score = (aspectRatioDiff * aspectRatioWeight) +
                        (pixelDiff * pixelWeight) +
                        ((widthDiff + heightDiff) * dimensionWeight)

                score
            } ?: ResolutionPreset.MEDIUM

            Log.d(
                TAG,
                "================ Setting target resolution to ${width}x${height}, using preset: ${closestPreset.name} (${closestPreset.width}x${closestPreset.height})"
            )
            setResolutionPreset(closestPreset)
        }
    }

    fun pauseCamera(callback: (Boolean) -> Unit) {
        try {
            if (isRecording && recording != null) {
                recording!!.pause()
            }
            cameraProvider?.unbindAll()
            isPaused = true
            callback(true)
        } catch (exc: Exception) {
            Log.e("CameraXApp", "Failed to pause camera", exc)
            callback(false)
        }
    }

    fun resumeCamera(callback: (Boolean) -> Unit) {
        try {
            if (isPaused) {
                setupCamera()
                isPaused = false
                callback(true)
            } else {
                callback(false)
            }
        } catch (exc: Exception) {
            Log.e("CameraXApp", "Failed to resume camera", exc)
            callback(false)
        }
    }

    fun isPaused(): Boolean {
        return isPaused
    }

    fun getMaxResolution(): Size? {
        return try {
            // Use Camera2 API to get supported resolutions
            val cameraManager =
                context.getSystemService(Context.CAMERA_SERVICE) as android.hardware.camera2.CameraManager
            val cameraIds = cameraManager.cameraIdList

            // Find the correct camera ID based on lens facing
            val targetLensFacing = when (cameraSelector) {
                CameraSelector.DEFAULT_BACK_CAMERA -> CameraCharacteristics.LENS_FACING_BACK
                CameraSelector.DEFAULT_FRONT_CAMERA -> CameraCharacteristics.LENS_FACING_FRONT
                else -> CameraCharacteristics.LENS_FACING_BACK
            }

            val cameraId = cameraIds.find { id ->
                val characteristics = cameraManager.getCameraCharacteristics(id)
                val lensFacing = characteristics.get(CameraCharacteristics.LENS_FACING)
                lensFacing == targetLensFacing
            } ?: cameraIds.firstOrNull() ?: "0"

            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            val streamConfigurationMap =
                characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)

            if (streamConfigurationMap != null) {
                // Get supported sizes for JPEG format
                val supportedSizes = streamConfigurationMap.getOutputSizes(ImageFormat.JPEG)

                if (supportedSizes != null && supportedSizes.isNotEmpty()) {
                    // Find the highest resolution (width * height)
                    val maxResolution = supportedSizes.maxByOrNull { it.width * it.height }
                    if (maxResolution != null) {
                        Size(maxResolution.width, maxResolution.height)
                    } else {
                        Size(4032, 3024) // Default fallback
                    }
                } else {
                    Size(4032, 3024) // Default fallback
                }
            } else {
                Size(4032, 3024) // Default fallback
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error getting max resolution", e)
            Size(4032, 3024) // Default fallback
        }
    }

    fun getCurrentResolutionPreset(): ResolutionPreset {
        return currentResolutionPreset
    }

    fun getAvailableResolutions(): List<ResolutionPreset> {
        return availableResolutions
    }

    fun getCurrentResolution(): Size {
        return Size(currentResolutionPreset.width, currentResolutionPreset.height)
    }

    fun debugResolution() {
        Log.d(
            TAG,
            "================ Current resolution preset: ${currentResolutionPreset.name} (${currentResolutionPreset.width}x${currentResolutionPreset.height})"
        )
        Log.d(
            TAG,
            "================ Available resolutions: ${availableResolutions.map { it.name }}"
        )
        Log.d(TAG, "================ ImageCapture is null: ${imageCapture == null}")
        if (imageCapture != null) {
            Log.d(TAG, "================ ImageCapture created successfully")
        }
    }

    fun debugResolutionMatching(targetWidth: Int, targetHeight: Int) {
        Log.d(TAG, "================ === Resolution Matching Debug ===")
        Log.d(TAG, "================ Target resolution: ${targetWidth}x${targetHeight}")
        Log.d(
            TAG,
            "================ Target aspect ratio: ${targetWidth.toDouble() / targetHeight.toDouble()}"
        )

        ResolutionPreset.values().forEach { preset ->
            val pixelDiff = abs(preset.width * preset.height - targetWidth * targetHeight)
            val aspectRatioDiff = abs(
                (preset.width.toDouble() / preset.height.toDouble()) -
                        (targetWidth.toDouble() / targetHeight.toDouble())
            )
            val widthDiff = abs(preset.width - targetWidth)
            val heightDiff = abs(preset.height - targetHeight)

            val aspectRatioWeight = 1000.0
            val pixelWeight = 1.0
            val dimensionWeight = 0.1

            val score = (aspectRatioDiff * aspectRatioWeight) +
                    (pixelDiff * pixelWeight) +
                    ((widthDiff + heightDiff) * dimensionWeight)

            Log.d(
                TAG, "================ ${preset.name} (${preset.width}x${preset.height}): " +
                        "pixelDiff=$pixelDiff, aspectRatioDiff=${
                            String.format(
                                "%.4f",
                                aspectRatioDiff
                            )
                        }, " +
                        "widthDiff=$widthDiff, heightDiff=$heightDiff, score=${
                            String.format(
                                "%.2f",
                                score
                            )
                        }"
            )
        }
    }

    fun enableVolumeButtonCapture(eventSink: io.flutter.plugin.common.EventChannel.EventSink?) {
        Log.d(TAG, "================ Volume button capture enabled with event stream $eventSink")
        volumeButtonCaptureEnabled = true
        volumeButtonCaptureStream = eventSink
        // Initialize AudioManager for volume control
        audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        // Initialize Vibrator for haptic feedback
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            vibrator = context.getSystemService(Vibrator::class.java)
        } else {
            @Suppress("DEPRECATION")
            vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        this.isFocusable = true
        this.isFocusableInTouchMode = true
        this.requestFocus()
        Log.d(TAG, "================ Volume button capture enabled with event stream")
    }

    fun disableVolumeButtonCapture() {
        volumeButtonCaptureEnabled = false
        volumeButtonCaptureStream = null
        audioManager = null
        vibrator = null
        this.isFocusable = false
        this.isFocusableInTouchMode = false
        this.clearFocus()
        Log.d(TAG, "================ Volume button capture disabled")
    }

    fun isVolumeButtonCaptureEnabled(): Boolean {
        return volumeButtonCaptureEnabled
    }

    private fun analyzeBrightness(imageProxy: ImageProxy): Double {
        val buffer = imageProxy.planes[0].buffer
        val data = ByteArray(buffer.remaining())
        buffer.get(data)

        var totalBrightness = 0.0
        var pixelCount = 0

        // Sample every 10th pixel for performance
        for (i in data.indices step 10) {
            val pixel = data[i].toInt() and 0xFF
            totalBrightness += pixel
            pixelCount++
        }

        val averageBrightness = totalBrightness / pixelCount
        val normalizedBrightness = averageBrightness / 255.0

        Log.d(TAG, "================ Brightness analysis: $normalizedBrightness")
        return normalizedBrightness
    }

    private fun shouldEnableFlash(brightness: Double): Boolean {
        return brightness < brightnessThreshold
    }

    fun setBrightnessThreshold(threshold: Double) {
        brightnessThreshold = threshold
        Log.d(TAG, "================ Brightness threshold set to: $threshold")
    }

    private fun getAvailableResolutions(cameraInfo: CameraInfo?): List<ResolutionPreset> {
        return try {
            // Use Camera2 API to get supported resolutions
            val cameraManager =
                context.getSystemService(Context.CAMERA_SERVICE) as android.hardware.camera2.CameraManager
            val cameraIds = cameraManager.cameraIdList

            // Find the correct camera ID based on lens facing
            val targetLensFacing = when (cameraSelector) {
                CameraSelector.DEFAULT_BACK_CAMERA -> CameraCharacteristics.LENS_FACING_BACK
                CameraSelector.DEFAULT_FRONT_CAMERA -> CameraCharacteristics.LENS_FACING_FRONT
                else -> CameraCharacteristics.LENS_FACING_BACK
            }

            val cameraId = cameraIds.find { id ->
                val characteristics = cameraManager.getCameraCharacteristics(id)
                val lensFacing = characteristics.get(CameraCharacteristics.LENS_FACING)
                lensFacing == targetLensFacing
            } ?: cameraIds.firstOrNull() ?: "0"

            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            val streamConfigurationMap =
                characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)

            if (streamConfigurationMap != null) {
                // Get supported sizes for JPEG format
                val supportedSizes = streamConfigurationMap.getOutputSizes(ImageFormat.JPEG)

                if (supportedSizes != null && supportedSizes.isNotEmpty()) {
                    // Filter available presets based on supported sizes
                    ResolutionPreset.values().filter { preset ->
                        supportedSizes.any { size ->
                            // Check if the preset resolution is supported (with some tolerance)
                            val tolerance = 0.1 // 10% tolerance
                            val widthDiff = abs(size.width - preset.width) / preset.width.toDouble()
                            val heightDiff =
                                abs(size.height - preset.height) / preset.height.toDouble()
                            widthDiff <= tolerance && heightDiff <= tolerance
                        }
                    }
                } else {
                    listOf(ResolutionPreset.MEDIUM) // Default fallback
                }
            } else {
                listOf(ResolutionPreset.MEDIUM) // Default fallback
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error getting available resolutions", e)
            listOf(ResolutionPreset.MEDIUM) // Default fallback
        }
    }

    fun release() {
        // Release camera resources
        CameraControllerPlugin().unregisterCameraView(viewId)
        dispose()
    }

    private fun dispose() {
        cameraProvider?.unbindAll()
        cameraProvider = null
        imageCapture = null
        videoCapture = null
        recording = null
        imageAnalysis = null
        isImageStreamActive = false
        if (::cameraExecutor.isInitialized) {
            cameraExecutor.shutdown()
        }
    }
} 
