package com.craftlineinteractive.docscanner

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.display.DisplayManager
import android.media.MediaActionSound
import android.os.Handler
import android.os.Looper
import android.util.Size
import android.view.Display
import android.view.Surface
import androidx.annotation.OptIn
import androidx.camera.camera2.interop.Camera2CameraInfo
import androidx.camera.camera2.interop.ExperimentalCamera2Interop
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.CameraState
import androidx.camera.core.DisplayOrientedMeteringPointFactory
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.File
import java.util.concurrent.Executors

/**
 * The camera of the scan screen, on CameraX.
 *
 * Photos are written straight to the file the app names. Small upright frames
 * are handed out one at a time and only when asked for, so nothing queues up.
 * CameraX stops with the activity and starts again with it.
 */
@OptIn(ExperimentalCamera2Interop::class)
class ScanCamera(
    private val context: Context,
    private val owner: LifecycleOwner,
    engine: FlutterEngine,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler, SensorEventListener {
    private val textures: TextureRegistry = engine.renderer
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val sound by lazy { MediaActionSound() }

    private var events: EventChannel.EventSink? = null
    private var provider: ProcessCameraProvider? = null
    private var camera: Camera? = null
    private var producer: TextureRegistry.SurfaceProducer? = null
    private var preview: Preview? = null
    private var still: ImageCapture? = null
    private var analysis: ImageAnalysis? = null
    private var front = false
    private var focalLong: Double? = null
    private var sensorAspect = 4.0 / 3.0

    /** Rises with every open and close, so late answers can be dropped. */
    private var session = 0

    @Volatile
    private var wanted: MethodChannel.Result? = null

    /** Volume keys take a photo while the camera is open and this is set. */
    private var volumeKeys = false

    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var levelAt = 0L
    private var leanX = 0.0
    private var leanY = 0.0

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    /** How far the phone leans, about ten times a second. */
    override fun onSensorChanged(event: SensorEvent) {
        if (event.timestamp - levelAt < 90_000_000L) return
        levelAt = event.timestamp
        val g = SensorManager.GRAVITY_EARTH.toDouble()
        leanX = event.values[0] / g
        leanY = event.values[1] / g
        events?.success(
            mapOf(
                "type" to "level",
                "x" to (event.values[0] / g).coerceIn(-1.0, 1.0),
                "y" to (event.values[1] / g).coerceIn(-1.0, 1.0),
            ),
        )
    }

    init {
        val messenger = engine.dartExecutor.binaryMessenger
        MethodChannel(messenger, METHODS).setMethodCallHandler(this)
        EventChannel(messenger, EVENTS).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
        events = sink
    }

    override fun onCancel(arguments: Any?) {
        events = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "open" -> open(call.argument<Boolean>("front") == true, result)
                "close" -> {
                    close()
                    result.success(null)
                }
                "layout" -> result.success(layout())
                "frame" -> frame(result)
                "capture" -> capture(
                    call.argument<String>("path")!!,
                    call.argument<Boolean>("sound") == true,
                    result,
                )
                "flash" -> {
                    still?.flashMode = when (call.argument<String>("mode")) {
                        "on" -> ImageCapture.FLASH_MODE_ON
                        "auto" -> ImageCapture.FLASH_MODE_AUTO
                        else -> ImageCapture.FLASH_MODE_OFF
                    }
                    result.success(null)
                }
                "zoom" -> {
                    camera?.cameraControl?.setZoomRatio(call.argument<Double>("ratio")!!.toFloat())
                    result.success(null)
                }
                "focus" -> focus(
                    call.argument<Double>("x")!!,
                    call.argument<Double>("y")!!,
                    call.argument<Boolean>("sound") == true,
                    result,
                )
                "volumeKeys" -> {
                    volumeKeys = call.argument<Boolean>("on") == true
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("CAMERA_FAILED", e.javaClass.simpleName, null)
        }
    }

    /** True when the key was used to take a photo. */
    fun onVolumeKey(first: Boolean): Boolean {
        if (!volumeKeys || camera == null || events == null) return false
        if (first) events?.success(mapOf("type" to "volume"))
        return true
    }

    private fun open(wantFront: Boolean, result: MethodChannel.Result) {
        close()
        val mine = session
        val future = ProcessCameraProvider.getInstance(context)
        future.addListener({
            if (mine != session) {
                result.error("CLOSED", null, null)
                return@addListener
            }
            try {
                val p = future.get()
                provider = p
                val back = p.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA)
                val selfie = p.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA)
                if (!back && !selfie) {
                    result.error("NO_CAMERA", null, null)
                    return@addListener
                }
                front = if (wantFront) selfie else !back
                bind(p)
                result.success(layout()!! + mapOf("canSwitch" to (back && selfie)))
            } catch (e: Exception) {
                close()
                val none = e is java.util.concurrent.ExecutionException
                result.error(if (none) "NO_CAMERA" else "CAMERA_FAILED", e.javaClass.simpleName, null)
            }
        }, context.mainExecutor)
    }

    private fun sizes(size: Size) = ResolutionSelector.Builder()
        .setAspectRatioStrategy(AspectRatioStrategy.RATIO_4_3_FALLBACK_AUTO_STRATEGY)
        .setResolutionStrategy(
            ResolutionStrategy(size, ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER),
        )
        .build()

    private fun bind(p: ProcessCameraProvider) {
        val rotation = displayRotation()
        val surface = textures.createSurfaceProducer()
        producer = surface
        val view = Preview.Builder()
            .setResolutionSelector(sizes(Size(1440, 1080)))
            .setTargetRotation(rotation)
            .build()
        view.setSurfaceProvider(context.mainExecutor) { request ->
            surface.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
                override fun onSurfaceAvailable() = Unit
                override fun onSurfaceCleanup() {
                    request.invalidate()
                }
            })
            surface.setSize(request.resolution.width, request.resolution.height)
            val target: Surface = surface.forcedNewSurface
            request.provideSurface(target, worker) { target.release() }
        }
        val photo = ImageCapture.Builder()
            .setCaptureMode(ImageCapture.CAPTURE_MODE_MAXIMIZE_QUALITY)
            .setJpegQuality(95)
            .setResolutionSelector(
                ResolutionSelector.Builder()
                    .setAspectRatioStrategy(AspectRatioStrategy.RATIO_4_3_FALLBACK_AUTO_STRATEGY)
                    .setResolutionStrategy(ResolutionStrategy.HIGHEST_AVAILABLE_STRATEGY)
                    .build(),
            )
            .setTargetRotation(rotation)
            .build()
        val frames = ImageAnalysis.Builder()
            .setResolutionSelector(sizes(Size(640, 480)))
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
            .setTargetRotation(rotation)
            .build()
        frames.setAnalyzer(worker, ::analyze)
        val facing =
            if (front) CameraSelector.DEFAULT_FRONT_CAMERA else CameraSelector.DEFAULT_BACK_CAMERA
        p.unbindAll()
        val c = p.bindToLifecycle(owner, facing, view, photo, frames)
        camera = c
        preview = view
        still = photo
        analysis = frames
        readLens(c)
        sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let {
            sensors.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
        c.cameraInfo.cameraState.removeObservers(owner)
        val mine = session
        c.cameraInfo.cameraState.observe(owner) { state ->
            if (mine == session) report(state)
        }
    }

    private fun report(state: CameraState) {
        val problem = when (state.error?.code) {
            null -> null
            CameraState.ERROR_CAMERA_IN_USE, CameraState.ERROR_MAX_CAMERAS_IN_USE -> "inUse"
            CameraState.ERROR_CAMERA_DISABLED, CameraState.ERROR_DO_NOT_DISTURB_MODE_ENABLED -> "blocked"
            CameraState.ERROR_OTHER_RECOVERABLE_ERROR -> null
            else -> "failed"
        }
        events?.success(
            mapOf(
                "type" to "state",
                "open" to (state.type == CameraState.Type.OPEN),
                "problem" to problem,
            ),
        )
    }

    /** How far the lens is from the sensor, in long sides of the photo. */
    private fun readLens(c: Camera) {
        focalLong = null
        sensorAspect = 4.0 / 3.0
        try {
            val info = Camera2CameraInfo.from(c.cameraInfo)
            info.getCameraCharacteristic(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE)?.let {
                if (it.width() > 0 && it.height() > 0) sensorAspect = it.width().toDouble() / it.height()
            }
            val lens = info
                .getCameraCharacteristic(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)
            val area = info.getCameraCharacteristic(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)
            if (lens != null && lens.isNotEmpty() && area != null && area.width > 0) {
                focalLong = lens[0].toDouble() / area.width
            }
        } catch (e: Exception) {
            // Only a help for the page's shape.
        }
    }

    /**
     * How the phone is held, so that a photo taken sideways is upright although
     * the screen does not turn. Lying flat it cannot be told: the screen counts.
     */
    private fun heldRotation(): Int = when {
        leanX > 0.6 && leanX > Math.abs(leanY) -> Surface.ROTATION_90
        leanX < -0.6 && -leanX > Math.abs(leanY) -> Surface.ROTATION_270
        leanY < -0.6 -> Surface.ROTATION_180
        else -> displayRotation()
    }

    private fun displayRotation(): Int {
        val manager = context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
        return manager.getDisplay(Display.DEFAULT_DISPLAY)?.rotation ?: Surface.ROTATION_0
    }

    /** Size and turn of the preview for the way the screen is held now. */
    private fun layout(): Map<String, Any?>? {
        val c = camera ?: return null
        val surface = producer ?: return null
        val rotation = displayRotation()
        preview?.targetRotation = rotation
        still?.targetRotation = rotation
        analysis?.targetRotation = rotation
        val size = preview?.resolutionInfo?.resolution ?: return null
        val applied = surface.handlesCropAndRotation()
        val turn = if (applied) {
            (360 - rotation * 90) % 360
        } else {
            c.cameraInfo.getSensorRotationDegrees(rotation)
        }
        val natural = c.cameraInfo.getSensorRotationDegrees(Surface.ROTATION_0)
        // A texture that applies the turn shows the picture as the phone's
        // natural position sees it.
        val swapped = applied && natural % 180 != 0
        return mapOf(
            "texture" to surface.id(),
            "width" to if (swapped) size.height else size.width,
            "height" to if (swapped) size.width else size.height,
            "turn" to turn,
            "mirror" to (front && !applied),
            "front" to front,
            "hasFlash" to c.cameraInfo.hasFlashUnit(),
            "minZoom" to (c.cameraInfo.zoomState.value?.minZoomRatio ?: 1f).toDouble(),
            "maxZoom" to (c.cameraInfo.zoomState.value?.maxZoomRatio ?: 1f).toDouble(),
            "sensorAspect" to sensorAspect,
        )
    }

    private fun frame(result: MethodChannel.Result) {
        wanted?.success(null)
        wanted = null
        if (camera == null) result.success(null) else wanted = result
    }

    private fun analyze(image: ImageProxy) {
        image.use {
            val answer = wanted ?: return
            wanted = null
            val frame = try {
                small(it)
            } catch (e: Exception) {
                null
            }
            main.post { answer.success(frame) }
        }
    }

    /** An upright copy with three bytes a pixel, 512 on the long side. */
    private fun small(image: ImageProxy): Map<String, Any> {
        val plane = image.planes[0]
        val data = plane.buffer
        val w = image.width
        val h = image.height
        val turn = image.imageInfo.rotationDegrees
        val scale = minOf(1.0, 512.0 / maxOf(w, h))
        val sideways = turn % 180 != 0
        val outW = Math.round((if (sideways) h else w) * scale).toInt()
        val outH = Math.round((if (sideways) w else h) * scale).toInt()
        val out = ByteArray(outW * outH * 3)
        val step = plane.pixelStride
        val row = plane.rowStride
        // Where the first pixel of the copy lies in the frame, and how to go
        // right and down from there. 16 bits after the point.
        val one = ((1.0 / scale) * 65536).toInt()
        val half = one / 2
        val lastX = (w shl 16) - half
        val lastY = (h shl 16) - half
        val (sx, sy) = when (turn) {
            90 -> half to lastY
            180 -> lastX to lastY
            270 -> lastX to half
            else -> half to half
        }
        val (rx, ry) = when (turn) {
            90 -> 0 to -one
            180 -> -one to 0
            270 -> 0 to one
            else -> one to 0
        }
        val (dx, dy) = when (turn) {
            90 -> one to 0
            180 -> 0 to -one
            270 -> -one to 0
            else -> 0 to one
        }
        var at = 0
        for (y in 0 until outH) {
            var px = sx + dx * y
            var py = sy + dy * y
            for (x in 0 until outW) {
                val fx = (px shr 16).coerceIn(0, w - 1)
                val fy = (py shr 16).coerceIn(0, h - 1)
                val i = fy * row + fx * step
                out[at++] = data.get(i)
                out[at++] = data.get(i + 1)
                out[at++] = data.get(i + 2)
                px += rx
                py += ry
            }
        }
        return mapOf("rgb" to out, "width" to outW, "height" to outH)
    }

    private fun capture(path: String, withSound: Boolean, result: MethodChannel.Result) {
        val photo = still
        val c = camera
        if (photo == null || c == null) {
            result.error("CLOSED", null, null)
            return
        }
        photo.targetRotation = heldRotation()
        val zoom = (c.cameraInfo.zoomState.value?.zoomRatio ?: 1f).toDouble()
        val focal = focalLong?.let { it * zoom }
        photo.takePicture(
            ImageCapture.OutputFileOptions.Builder(File(path)).build(),
            context.mainExecutor,
            object : ImageCapture.OnImageSavedCallback {
                override fun onCaptureStarted() {
                    if (withSound) sound.play(MediaActionSound.SHUTTER_CLICK)
                }

                override fun onImageSaved(saved: ImageCapture.OutputFileResults) =
                    result.success(mapOf("focal" to focal))

                override fun onError(e: ImageCaptureException) = result.error(
                    when (e.imageCaptureError) {
                        ImageCapture.ERROR_FILE_IO -> "FILE"
                        ImageCapture.ERROR_CAMERA_CLOSED -> "CLOSED"
                        else -> "CAPTURE_FAILED"
                    },
                    null,
                    null,
                )
            },
        )
    }

    /** [x] and [y] are fractions of the upright preview. */
    private fun focus(x: Double, y: Double, withSound: Boolean, result: MethodChannel.Result) {
        val c = camera
        val manager = context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
        val display = manager.getDisplay(Display.DEFAULT_DISPLAY)
        if (c == null || display == null) {
            result.success(false)
            return
        }
        val point = DisplayOrientedMeteringPointFactory(display, c.cameraInfo, 1f, 1f)
            .createPoint(x.toFloat(), y.toFloat())
        val done = c.cameraControl.startFocusAndMetering(FocusMeteringAction.Builder(point).build())
        done.addListener({
            val sharp = try {
                done.get().isFocusSuccessful
            } catch (e: Exception) {
                false
            }
            if (sharp && withSound) sound.play(MediaActionSound.FOCUS_COMPLETE)
            result.success(sharp)
        }, context.mainExecutor)
    }

    /** Lets go of the camera. Safe to call at any time. */
    fun close() {
        session++
        sensors.unregisterListener(this)
        wanted?.success(null)
        wanted = null
        camera?.cameraInfo?.cameraState?.removeObservers(owner)
        analysis?.clearAnalyzer()
        provider?.unbindAll()
        producer?.release()
        camera = null
        producer = null
        preview = null
        still = null
        analysis = null
    }

    private companion object {
        const val METHODS = "com.craftlineinteractive.docscanner/camera"
        const val EVENTS = "com.craftlineinteractive.docscanner/camera_events"
    }
}
