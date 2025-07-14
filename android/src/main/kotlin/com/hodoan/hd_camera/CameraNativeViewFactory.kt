package com.hodoan.hd_camera

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.util.Log
import android.util.Size
import android.view.Surface
import android.view.TextureView
import android.view.View
import androidx.camera.core.AspectRatio
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCapture.ScreenFlash
import androidx.camera.core.ImageCapture.ScreenFlashListener
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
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
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.concurrent.ExecutorService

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
    private val context: Context,
    private val viewId: Int,
    private val creationParams: Map<String?, Any?>?,
    private val messenger: BinaryMessenger,
    private val iCameraPermissionRequest: ICameraPermissionRequest,
) : PlatformView {

    private val cameraView: CameraView =
        CameraView(context, iCameraPermissionRequest)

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
    private val iCameraPermissionRequest: ICameraPermissionRequest,
) : TextureView(context) {

    private var imageCapture: ImageCapture? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private var isRecording = false
    private var currentZoom = 1.0
    private var maxZoom = 1.0
    private var currentFlashMode = "off"
    private var viewId: Int = 0

    private var size = Size(1920, 1080)

    private var videoCapture: VideoCapture<Recorder>? = null
    private var recording: Recording? = null
    private var imageAnalysis: ImageAnalysis? = null
    private var isImageStreamActive = false

    private lateinit var cameraExecutor: ExecutorService
    private var cameraSelector: CameraSelector = CameraSelector.DEFAULT_BACK_CAMERA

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

    private fun requestPermissions() =
        iCameraPermissionRequest.requestPermission()

    private fun allPermissionsGranted() = REQUIRED_PERMISSIONS.all {
        ContextCompat.checkSelfPermission(
            context, it
        ) == PackageManager.PERMISSION_GRANTED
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

            val resolutionSelector: ResolutionSelector = ResolutionSelector.Builder()
                .setResolutionStrategy(
                    ResolutionStrategy(
                        size,
                        ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
                    )
                ) // Fallback rule
                .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
                .build()

            imageCapture = ImageCapture.Builder()
                .setResolutionSelector(resolutionSelector)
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
            val recorder = Recorder.Builder()
                .setQualitySelector(
                    QualitySelector.from(
                        Quality.HIGHEST,
                        FallbackStrategy.lowerQualityOrHigherThan(Quality.SD)
                    )
                )
                .build()
            videoCapture = withOutput(recorder)

            val resolutionSelector2: ResolutionSelector = ResolutionSelector.Builder()
                .setResolutionStrategy(
                    ResolutionStrategy(
                        size,
                        ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
                    )
                ) // Fallback rule
                .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
                .build()

            // Create ImageAnalysis for image stream
            imageAnalysis = ImageAnalysis.Builder()
                .setTargetResolution(Size(640, 480))
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()
                .also {
                    it.setAnalyzer(ContextCompat.getMainExecutor(context)) { imageProxy ->
                        // Process image here
                        imageProxy.close()
                    }
                }

            val lifecycleOwner = iCameraPermissionRequest.iLifecycleOwner()
            try {
                cameraProvider?.unbindAll()
                val camera = cameraProvider?.bindToLifecycle(
                    lifecycleOwner!!,
                    cameraSelector,
                    preview,
                    imageCapture,
                    videoCapture,
                    imageAnalysis
                )

                val cameraInfo = camera?.cameraInfo

                val zoomState = cameraInfo?.zoomState?.value

                maxZoom = zoomState?.maxZoomRatio?.toDouble() ?: 1.0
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

    private fun rebindCamera() {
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

        val resolutionSelector: ResolutionSelector = ResolutionSelector.Builder()
            .setResolutionStrategy(
                ResolutionStrategy(
                    size,
                    ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
                )
            ) // Fallback rule
            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
            .build()

        imageCapture = ImageCapture.Builder()
            .setResolutionSelector(resolutionSelector)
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
        if (recording == null) {
            val recorder = Recorder.Builder()
                .setQualitySelector(
                    QualitySelector.from(
                        Quality.HIGHEST,
                        FallbackStrategy.lowerQualityOrHigherThan(Quality.SD)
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
            .also {
                it.setAnalyzer(ContextCompat.getMainExecutor(context)) { imageProxy ->
                    // Process image here
                    imageProxy.close()
                }
            }
        val lifecycleOwner = iCameraPermissionRequest.iLifecycleOwner()
        try {
            cameraProvider?.bindToLifecycle(
                lifecycleOwner!!,
                cameraSelector,
                preview,
                imageCapture,
                videoCapture,
                imageAnalysis
            )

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
        val imageCapture = imageCapture ?: return callback(null)
        val photoFile = File(
            context.getExternalFilesDir(Environment.DIRECTORY_PICTURES),
            SimpleDateFormat("yyyy-MM-dd-HH-mm-ss-SSS", Locale.US)
                .format(System.currentTimeMillis()) + ".jpg"
        )
        val outputOptions = ImageCapture.OutputFileOptions.Builder(photoFile).build()
        imageCapture.takePicture(
            outputOptions,
            ContextCompat.getMainExecutor(context),
            object : ImageCapture.OnImageSavedCallback {
                override fun onImageSaved(output: ImageCapture.OutputFileResults) {
                    callback(photoFile.absolutePath)
                }

                override fun onError(exc: ImageCaptureException) {
                    callback(null)
                }
            }
        )
    }

    private var file: File? = null

    @ExperimentalPersistentRecording
    fun startRecording(callback: (Boolean) -> Unit) {
        val videoCapture = videoCapture ?: return callback(false)
        val videoFile = File(
            context.getExternalFilesDir(Environment.DIRECTORY_MOVIES),
            SimpleDateFormat("yyyy-MM-dd-HH-mm-ss-SSS", Locale.US)
                .format(System.currentTimeMillis()) + ".mp4"
        )
//        val videoFile = File(
//            context.cacheDir,
//            SimpleDateFormat("yyyy-MM-dd-HH-mm-ss-SSS", Locale.US)
//                .format(System.currentTimeMillis()) + ".mp4"
//        )
        file = videoFile
        val outputOptions = FileOutputOptions.Builder(videoFile).build()

        recording = videoCapture.output
            .prepareRecording(context, outputOptions)
            .asPersistentRecording()
            .withAudioEnabled()
            .start(ContextCompat.getMainExecutor(context)) { event ->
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
    }

    fun stopRecording(callback: (String?) -> Unit) {
        if (isRecording && recording != null) {
            recording?.stop()
            // The file path will be available in the Finalize event of the startRecording callback
            // You may want to store the file path and return it here, or use a listener pattern
            callback(file?.path)
            recording = null
            isRecording = false
        } else {
            callback(null)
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
        if (zoom in 1.0..maxZoom) {
            currentZoom = zoom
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
        return maxZoom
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

    fun setTargetResolution(width: Int, height: Int) {
        size = Size(width, height)
        rebindCamera()
    }

    fun release() {
        // Release camera resources
        CameraControllerPlugin().unregisterCameraView(viewId)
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
