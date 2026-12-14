package com.satria.indostrike

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import androidx.core.content.ContextCompat
import com.google.ar.core.ArCoreApk
import com.google.ar.core.Config
import com.google.ar.core.Frame
import com.google.ar.core.Plane
import com.google.ar.core.Pose
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import java.util.concurrent.ConcurrentHashMap
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import kotlin.math.cos
import kotlin.math.sin

internal data class SceneAnchor(
    val id: String,
    val kind: String,
    val x: Float,
    val y: Float,
    val z: Float,
    val shape: String,
    val color: FloatArray,
    val scale: Float,
    val yaw: Float,
)

internal data class HandsCommand(
    val weaponId: String,
    val state: String,
    val progress: Float,
    val aim: Boolean,
    val color: FloatArray,
)

/**
 * PlatformView yang memegang kamera belakang lewat ARCore.
 * Background = feed kamera asli; objek 3D ditanam di koordinat dunia bersama (shared origin).
 * Flutter hanya mengirim data kecil lewat MethodChannel, bukan gambar/video.
 */
class ArView(
    private val activity: Activity,
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    @Suppress("UNUSED_PARAMETER") creationParams: Map<String, Any?>,
) : PlatformView, GLSurfaceView.Renderer, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val glView = GLSurfaceView(context)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val methodChannel = MethodChannel(messenger, "com.satria.indostrike/ar_$viewId")
    private val frameChannel = EventChannel(messenger, "com.satria.indostrike/ar_frame_$viewId")

    private val background = BackgroundRenderer()
    private val meshRenderer = MeshRenderer()
    private val meshes = HashMap<String, GpuMesh>()

    private var session: Session? = null
    private var fallbackMode = true
    private var sessionRequested = false
    private var surfaceReady = false
    private var width = 1
    private var height = 1

    private val anchors = ConcurrentHashMap<String, SceneAnchor>()
    private var hands = HandsCommand("sendal", "idle", 0f, false, floatArrayOf(0.96f, 0.74f, 0.56f, 1f))
    private var shrinkRadius = 0f
    private var originVisible = true
    private var quality = 1

    private var originX = 0f
    private var originY = 0f
    private var originZ = 0f
    private var originYaw = 0f
    private var originCalibrated = false

    private var fallbackX = 0f
    private var fallbackY = 1.55f
    private var fallbackZ = 0f
    private var fallbackYaw = 0f
    private var fallbackPitch = 0f

    private val viewMatrix = FloatArray(16)
    private val projectionMatrix = FloatArray(16)
    private val viewProjection = FloatArray(16)
    private val model = FloatArray(16)
    private val mvp = FloatArray(16)
    private val handsView = FloatArray(16)
    private val handsProjection = FloatArray(16)
    private val handsViewProjection = FloatArray(16)

    private var eventSink: EventChannel.EventSink? = null
    private var lastFrameEmitMs = 0L
    private var lastPlaneCheckMs = 0L
    private var planeCount = 0
    private var frameCounter = 0
    private var fpsWindowStart = 0L
    private var measuredFps = 60f

    private var pendingHitTest: Pair<Pair<Float, Float>, MethodChannel.Result>? = null

    init {
        glView.setEGLContextClientVersion(2)
        glView.setEGLConfigChooser(8, 8, 8, 8, 16, 0)
        glView.setRenderer(this)
        glView.renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
        glView.preserveEGLContextOnPause = true
        glView.setZOrderOnTop(false)
        methodChannel.setMethodCallHandler(this)
        frameChannel.setStreamHandler(this)
    }

    override fun getView(): android.view.View = glView

    override fun dispose() {
        methodChannel.setMethodCallHandler(null)
        frameChannel.setStreamHandler(null)
        stopSession()
        glView.onPause()
        meshes.values.forEach { it.release() }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodChannel.MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val useFallback = call.argument<Boolean>("fallback") ?: true
                startSession(useFallback)
                result.success(mapOf("fallback" to fallbackMode))
            }
            "stop" -> {
                stopSession()
                result.success(null)
            }
            "resume" -> {
                glView.onResume()
                if (!fallbackMode) {
                    try {
                        session?.resume()
                    } catch (error: Throwable) {
                        Log.w(TAG, "resume gagal", error)
                    }
                }
                result.success(null)
            }
            "pause" -> {
                glView.onPause()
                try {
                    session?.pause()
                } catch (error: Throwable) {
                    Log.w(TAG, "pause gagal", error)
                }
                result.success(null)
            }
            "hitTest" -> {
                val x = (call.argument<Number>("x") ?: 0).toFloat()
                val y = (call.argument<Number>("y") ?: 0).toFloat()
                pendingHitTest = Pair(Pair(x * width, y * height), result)
            }
            "setOrigin" -> {
                originX = (call.argument<Number>("x") ?: 0).toFloat()
                originY = (call.argument<Number>("y") ?: 0).toFloat()
                originZ = (call.argument<Number>("z") ?: 0).toFloat()
                originYaw = (call.argument<Number>("yaw") ?: 0).toFloat()
                originCalibrated = true
                result.success(null)
            }
            "setFallbackPose" -> {
                fallbackX = (call.argument<Number>("x") ?: 0).toFloat()
                fallbackY = (call.argument<Number>("y") ?: 1.55).toFloat()
                fallbackZ = (call.argument<Number>("z") ?: 0).toFloat()
                fallbackYaw = (call.argument<Number>("yaw") ?: 0).toFloat()
                fallbackPitch = (call.argument<Number>("pitch") ?: 0).toFloat()
                result.success(null)
            }
            "setAnchors" -> {
                val list = call.argument<List<Map<String, Any?>>>("anchors").orEmpty()
                val incoming = HashSet<String>()
                for (item in list) {
                    val id = item["id"] as? String ?: continue
                    incoming.add(id)
                    val color = (item["color"] as? List<*>)?.map { (it as Number).toFloat() }?.toFloatArray()
                        ?: floatArrayOf(1f, 1f, 1f, 1f)
                    anchors[id] = SceneAnchor(
                        id = id,
                        kind = item["kind"] as? String ?: "prop",
                        x = (item["x"] as? Number ?: 0).toFloat(),
                        y = (item["y"] as? Number ?: 0).toFloat(),
                        z = (item["z"] as? Number ?: 0).toFloat(),
                        shape = item["shape"] as? String ?: "box",
                        color = color,
                        scale = (item["scale"] as? Number ?: 1).toFloat(),
                        yaw = (item["yaw"] as? Number ?: 0).toFloat(),
                    )
                }
                anchors.keys.retainAll(incoming)
                result.success(null)
            }
            "removeAnchor" -> {
                call.argument<String>("id")?.let { anchors.remove(it) }
                result.success(null)
            }
            "clearAnchors" -> {
                anchors.clear()
                result.success(null)
            }
            "setHands" -> {
                val color = (call.argument<List<*>>("color"))?.map { (it as Number).toFloat() }?.toFloatArray()
                    ?: hands.color
                hands = HandsCommand(
                    weaponId = call.argument<String>("weaponId") ?: "sendal",
                    state = call.argument<String>("state") ?: "idle",
                    progress = (call.argument<Number>("progress") ?: 0).toFloat(),
                    aim = call.argument<Boolean>("aim") ?: false,
                    color = color,
                )
                result.success(null)
            }
            "setShrinkCircle" -> {
                shrinkRadius = (call.argument<Number>("radius") ?: 0).toFloat()
                result.success(null)
            }
            "setOriginMarkerVisible" -> {
                originVisible = call.argument<Boolean>("visible") ?: true
                result.success(null)
            }
            "setQuality" -> {
                quality = (call.argument<Number>("level") ?: 1).toInt().coerceIn(0, 2)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startSession(forceFallback: Boolean) {
        sessionRequested = true
        val permissionGranted = ContextCompat.checkSelfPermission(activity, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        val arCoreReady = try {
            ArCoreApk.getInstance().checkAvailability(activity) == ArCoreApk.Availability.SUPPORTED_INSTALLED
        } catch (error: Throwable) {
            false
        }
        if (forceFallback || !permissionGranted || !arCoreReady) {
            fallbackMode = true
            session?.close()
            session = null
            return
        }
        try {
            val created = Session(activity)
            val config = Config(created)
            config.planeFindingMode = Config.PlaneFindingMode.HORIZONTAL_AND_VERTICAL
            config.updateMode = Config.UpdateMode.LATEST_CAMERA_IMAGE
            config.lightEstimationMode = Config.LightEstimationMode.DISABLED
            config.depthMode = Config.DepthMode.DISABLED
            created.configure(config)
            session = created
            if (surfaceReady && background.textureId >= 0) {
                created.setCameraTextureName(background.textureId)
            }
            created.resume()
            fallbackMode = false
        } catch (error: Throwable) {
            Log.w(TAG, "ARCore tidak bisa dipakai, masuk mode fallback", error)
            session?.close()
            session = null
            fallbackMode = true
        }
    }

    private fun stopSession() {
        try {
            session?.pause()
            session?.close()
        } catch (error: Throwable) {
            Log.w(TAG, "stopSession", error)
        }
        session = null
    }

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        GLES20.glClearColor(0f, 0f, 0f, 0f)
        background.createOnGlThread()
        meshRenderer.createOnGlThread()
        buildMeshes()
        if (session != null && background.textureId >= 0) {
            session?.setCameraTextureName(background.textureId)
        }
        surfaceReady = true
        if (sessionRequested && !fallbackMode) {
            try {
                session?.resume()
            } catch (error: Throwable) {
                Log.w(TAG, "late resume", error)
            }
        }
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        this.width = width
        this.height = height
        GLES20.glViewport(0, 0, width, height)
        session?.setDisplayGeometry(displayRotation(), width, height)
    }

    private fun displayRotation(): Int =
        (activity.getSystemService(Context.WINDOW_SERVICE) as WindowManager).defaultDisplay.rotation

    private fun buildMeshes() {
        meshes["box"] = GpuMesh(MeshFactory.box(1f, 1f, 1f))
        meshes["sarung"] = GpuMesh(MeshFactory.box(0.38f, 0.035f, 0.38f))
        meshes["sendal"] = GpuMesh(MeshFactory.box(0.13f, 0.04f, 0.30f))
        meshes["galon"] = GpuMesh(MeshFactory.cylinder(0.17f, 0.44f, 14, 0.13f))
        meshes["galon_raksasa"] = GpuMesh(MeshFactory.cylinder(0.30f, 0.72f, 16, 0.22f))
        meshes["sapu"] = GpuMesh(MeshFactory.cylinder(0.025f, 0.9f, 8, 0.05f))
        meshes["ember"] = GpuMesh(MeshFactory.cylinder(0.15f, 0.22f, 12, 0.18f))
        meshes["gayung"] = GpuMesh(MeshFactory.cylinder(0.09f, 0.10f, 10, 0.11f))
        meshes["panci"] = GpuMesh(MeshFactory.cylinder(0.17f, 0.13f, 14))
        meshes["botol"] = GpuMesh(MeshFactory.cylinder(0.05f, 0.24f, 10, 0.028f))
        meshes["karet"] = GpuMesh(MeshFactory.ring(0.72f, 1f, 24))
        meshes["bantal"] = GpuMesh(MeshFactory.box(0.18f, 0.12f, 0.42f))
        meshes["sphere"] = GpuMesh(MeshFactory.sphere(0.5f))
        meshes["head"] = GpuMesh(MeshFactory.sphere(0.16f))
        meshes["body"] = GpuMesh(MeshFactory.cylinder(0.19f, 0.55f, 10, 0.15f))
        meshes["hand"] = GpuMesh(MeshFactory.hand())
        meshes["ring"] = GpuMesh(MeshFactory.ring(0.965f, 1f, 72))
        meshes["kotak"] = GpuMesh(MeshFactory.box(0.32f, 0.32f, 0.32f))
        meshes.values.forEach { it.upload() }
    }

    override fun onDrawFrame(gl: GL10?) {
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT or GLES20.GL_DEPTH_BUFFER_BIT)
        val now = System.currentTimeMillis()
        frameCounter++
        if (now - fpsWindowStart > 1000) {
            measuredFps = frameCounter * 1000f / (now - fpsWindowStart).coerceAtLeast(1)
            frameCounter = 0
            fpsWindowStart = now
        }

        val activeSession = session
        var cameraPose: Pose? = null
        var localForward = floatArrayOf(0f, 0f, -1f)
        var localRight = floatArrayOf(1f, 0f, 0f)
        var tracking = "TRACKING"

        if (!fallbackMode && activeSession != null) {
            try {
                activeSession.setDisplayGeometry(displayRotation(), width, height)
                val frame = activeSession.update()
                background.draw(frame)
                val camera = frame.camera
                cameraPose = camera.pose
                if (camera.trackingState == TrackingState.TRACKING) {
                    camera.getViewMatrix(viewMatrix, 0)
                    camera.getProjectionMatrix(projectionMatrix, 0, 0.05f, 80f)
                    val zAxis = FloatArray(3)
                    val xAxis = FloatArray(3)
                    cameraPose.getZAxis(zAxis, 0)
                    cameraPose.getXAxis(xAxis, 0)
                    localForward = floatArrayOf(-zAxis[0], -zAxis[1], -zAxis[2])
                    localRight = floatArrayOf(xAxis[0], xAxis[1], xAxis[2])
                } else {
                    tracking = camera.trackingState.name
                }
                resolveHitTest(frame)
                if (now - lastPlaneCheckMs > 1000) {
                    lastPlaneCheckMs = now
                    planeCount = frame.getUpdatedTrackables(Plane::class.java)
                        .count { it.trackingState == TrackingState.TRACKING }
                }
            } catch (error: Throwable) {
                Log.w(TAG, "ARCore frame error, fallback", error)
                fallbackMode = true
                stopSession()
            }
        } else {
            buildFallbackCamera()
            tracking = "FALLBACK"
        }

        Matrix.multiplyMM(viewProjection, 0, projectionMatrix, 0, viewMatrix, 0)
        buildHandsMatrices()

        meshRenderer.begin()
        drawWorld(now)
        drawHands(now)
        meshRenderer.end()

        if (now - lastFrameEmitMs >= 50) {
            lastFrameEmitMs = now
            emitFrame(cameraPose, localForward, localRight, tracking)
        }
    }

    private fun resolveHitTest(frame: Frame) {
        val pending = pendingHitTest ?: return
        pendingHitTest = null
        val (coords, result) = pending
        val hits = try {
            frame.hitTest(coords.first, coords.second)
        } catch (error: Throwable) {
            emptyList()
        }
        val hit = hits.firstOrNull { hit ->
            val trackable = hit.trackable
            trackable is Plane && trackable.isPoseInPolygon(hit.hitPose)
        } ?: hits.firstOrNull()
        val answer = hit?.hitPose?.let { pose ->
            val local = floatArrayOf(pose.tx(), pose.ty(), pose.tz())
            mapOf("x" to local[0], "y" to local[1], "z" to local[2])
        }
        mainHandler.post { result.success(answer) }
    }

    private fun buildFallbackCamera() {
        val aspect = width.toFloat() / height.toFloat().coerceAtLeast(1f)
        Matrix.perspectiveM(projectionMatrix, 0, 65f, aspect, 0.05f, 100f)
        val cp = cos(fallbackPitch)
        val fx = sin(fallbackYaw) * cp
        val fy = sin(fallbackPitch)
        val fz = -cos(fallbackYaw) * cp
        Matrix.setLookAtM(
            viewMatrix, 0,
            fallbackX, fallbackY, fallbackZ,
            fallbackX + fx, fallbackY + fy, fallbackZ + fz,
            0f, 1f, 0f,
        )
    }

    private fun buildHandsMatrices() {
        val aspect = width.toFloat() / height.toFloat().coerceAtLeast(1f)
        Matrix.perspectiveM(handsProjection, 0, 62f, aspect, 0.01f, 10f)
        Matrix.setIdentityM(handsView, 0)
        Matrix.translateM(handsView, 0, 0f, 0f, -0.9f)
        Matrix.multiplyMM(handsViewProjection, 0, handsProjection, 0, handsView, 0)
    }

    private fun drawWorld(now: Long) {
        val seconds = now / 1000f
        if (shrinkRadius > 0.1f) {
            setModel(originX, 0.015f, originZ, 0f, shrinkRadius, 1f, shrinkRadius)
            Matrix.multiplyMM(mvp, 0, viewProjection, 0, model, 0)
            val alpha = if (quality == 0) 0.55f else 0.75f
            meshes["ring"]?.let { meshRenderer.draw(it, mvp, floatArrayOf(0.95f, 0.12f, 0.12f, alpha)) }
        }
        if (originVisible && originCalibrated) {
            setModel(originX, 0.02f, originZ, 0f, 0.35f, 1f, 0.35f)
            Matrix.multiplyMM(mvp, 0, viewProjection, 0, model, 0)
            meshes["ring"]?.let { meshRenderer.draw(it, mvp, floatArrayOf(1f, 0.85f, 0.1f, 0.9f)) }
        }
        for (anchor in anchors.values) {
            val local = sharedToLocal(anchor.x, anchor.y, anchor.z)
            val spin = if (quality > 0 && (anchor.kind == "projectile" || anchor.kind == "dropbox")) {
                (seconds * 160f) % 360f
            } else {
                0f
            }
            if (anchor.kind == "player") {
                drawPlayer(local, anchor, spin)
                continue
            }
            val mesh = meshes[anchor.shape] ?: meshes["box"] ?: continue
            setModel(
                local[0], local[1], local[2],
                Math.toDegrees(anchor.yaw + originYaw).toFloat() + spin,
                anchor.scale, anchor.scale, anchor.scale,
            )
            Matrix.multiplyMM(mvp, 0, viewProjection, 0, model, 0)
            meshRenderer.draw(mesh, mvp, anchor.color)
        }
    }

    private fun drawPlayer(local: FloatArray, anchor: SceneAnchor, spin: Float) {
        val yaw = Math.toDegrees(anchor.yaw + originYaw).toFloat()
        val scale = anchor.scale
        setModel(local[0], local[1] + 0.62f * scale, local[2], yaw, scale, scale, scale)
        Matrix.multiplyMM(mvp, 0, viewProjection, 0, model, 0)
        meshes["body"]?.let { meshRenderer.draw(it, mvp, anchor.color) }
        setModel(local[0], local[1] + 1.12f * scale, local[2], yaw, scale, scale, scale)
        Matrix.multiplyMM(mvp, 0, viewProjection, 0, model, 0)
        meshes["head"]?.let { meshRenderer.draw(it, mvp, floatArrayOf(0.98f, 0.78f, 0.60f, 1f)) }
        setModel(local[0], local[1] + 0.34f * scale, local[2], yaw + spin * 0.1f, scale, scale, scale)
        Matrix.multiplyMM(mvp, 0, viewProjection, 0, model, 0)
        meshes["sarung"]?.let { meshRenderer.draw(it, mvp, floatArrayOf(0.92f, 0.16f, 0.16f, 1f)) }
    }

    private fun drawHands(now: Long) {
        val seconds = now / 1000f
        val command = hands
        val progress = command.progress.coerceIn(0f, 1f)
        var bob = sin(seconds * 1.9f) * 0.008f
        var lift = 0f
        var inward = 0f
        var thrust = 0f
        var pitch = 0f
        var shake = 0f
        var hide = 0f
        when (command.state) {
            "aim" -> {
                lift = 0.055f
                inward = 0.07f
                bob *= 0.4f
            }
            "throw" -> {
                thrust = sin(progress * Math.PI.toFloat()) * 0.30f
                pitch = -75f * progress
                lift = 0.03f
                inward = 0.07f
            }
            "switch" -> {
                hide = 0.34f * (1f - progress)
            }
            "hit" -> {
                shake = sin(seconds * 55f) * 0.025f * (1f - progress)
            }
            else -> Unit
        }
        val handScale = 0.23f
        val baseY = -0.36f + bob + lift - hide
        val leftX = -0.25f + inward + shake
        val rightX = 0.25f - inward - shake
        val handZ = -0.28f - thrust
        val handColor = command.color

        setModel(leftX, baseY, handZ, 0f, handScale, handScale, handScale)
        Matrix.rotateM(model, 0, pitch, 1f, 0f, 0f)
        Matrix.multiplyMM(mvp, 0, handsViewProjection, 0, model, 0)
        meshes["hand"]?.let { meshRenderer.draw(it, mvp, handColor) }

        setModel(rightX, baseY, handZ, 0f, -handScale, handScale, handScale)
        Matrix.rotateM(model, 0, pitch, 1f, 0f, 0f)
        Matrix.multiplyMM(mvp, 0, handsViewProjection, 0, model, 0)
        meshes["hand"]?.let { meshRenderer.draw(it, mvp, handColor) }

        if (command.state == "throw" && progress > 0.55f) return
        val weaponShape = weaponShape(command.weaponId)
        val weaponColor = weaponColor(command.weaponId)
        val weaponScale = weaponScale(command.weaponId)
        setModel(0f, baseY + 0.09f, handZ - 0.10f, 12f, weaponScale, weaponScale, weaponScale)
        Matrix.rotateM(model, 0, pitch, 1f, 0f, 0f)
        Matrix.multiplyMM(mvp, 0, handsViewProjection, 0, model, 0)
        meshes[weaponShape]?.let { meshRenderer.draw(it, mvp, weaponColor) }
    }

    private fun setModel(
        x: Float, y: Float, z: Float, yawDegrees: Float,
        sx: Float, sy: Float, sz: Float,
    ) {
        Matrix.setIdentityM(model, 0)
        Matrix.translateM(model, 0, x, y, z)
        Matrix.rotateM(model, 0, yawDegrees, 0f, 1f, 0f)
        Matrix.scaleM(model, 0, sx, sy, sz)
    }

    private fun weaponShape(id: String): String = when (id) {
        "sarung" -> "sarung"
        "sendal", "sendal_emas", "ulti_emak" -> "sendal"
        "galon", "galon_raksasa" -> "galon"
        "sapu_lidi", "sapu_shotgun" -> "sapu"
        "ember" -> "ember"
        "gayung" -> "gayung"
        "panci" -> "panci"
        "botol_kecap" -> "botol"
        "karet_gelang" -> "karet"
        "bantal_guling" -> "bantal"
        else -> "box"
    }

    private fun weaponColor(id: String): FloatArray = when (id) {
        "sarung" -> floatArrayOf(0.10f, 0.32f, 0.55f, 1f)
        "sendal", "ulti_emak" -> floatArrayOf(0.10f, 0.45f, 0.85f, 1f)
        "sendal_emas" -> floatArrayOf(1f, 0.80f, 0.12f, 1f)
        "galon", "galon_raksasa" -> floatArrayOf(0.30f, 0.75f, 0.98f, 0.92f)
        "sapu_lidi", "sapu_shotgun" -> floatArrayOf(0.76f, 0.56f, 0.25f, 1f)
        "ember" -> floatArrayOf(0.95f, 0.35f, 0.20f, 1f)
        "gayung" -> floatArrayOf(0.30f, 0.80f, 0.45f, 1f)
        "panci" -> floatArrayOf(0.72f, 0.74f, 0.78f, 1f)
        "botol_kecap" -> floatArrayOf(0.30f, 0.10f, 0.08f, 1f)
        "karet_gelang" -> floatArrayOf(0.95f, 0.25f, 0.40f, 1f)
        "bantal_guling" -> floatArrayOf(0.98f, 0.88f, 0.92f, 1f)
        else -> floatArrayOf(1f, 1f, 1f, 1f)
    }

    private fun weaponScale(id: String): Float = when (id) {
        "galon" -> 1.05f
        "galon_raksasa" -> 1.5f
        "sapu_lidi", "sapu_shotgun" -> 0.75f
        "sarung" -> 1.1f
        else -> 1f
    }

    private fun sharedToLocal(x: Float, y: Float, z: Float): FloatArray {
        val c = cos(originYaw)
        val s = sin(originYaw)
        return floatArrayOf(
            originX + x * c + z * s,
            originY + y,
            originZ - x * s + z * c,
        )
    }

    private fun localToShared(x: Float, y: Float, z: Float): FloatArray {
        val dx = x - originX
        val dy = y - originY
        val dz = z - originZ
        val c = cos(originYaw)
        val s = sin(originYaw)
        return floatArrayOf(dx * c - dz * s, dy, dx * s + dz * c)
    }

    private fun rotateVectorToShared(v: FloatArray): FloatArray {
        val c = cos(originYaw)
        val s = sin(originYaw)
        return floatArrayOf(v[0] * c - v[2] * s, v[1], v[0] * s + v[2] * c)
    }

    private fun FloatArray.toWire(): DoubleArray = DoubleArray(size) { this[it].toDouble() }

    private fun emitFrame(
        pose: Pose?,
        forwardLocal: FloatArray,
        rightLocal: FloatArray,
        tracking: String,
    ) {
        val sink = eventSink ?: return
        val cameraShared = if (pose != null) {
            localToShared(pose.tx(), pose.ty(), pose.tz())
        } else {
            floatArrayOf(fallbackX, fallbackY, fallbackZ)
        }
        val forward = rotateVectorToShared(forwardLocal)
        val right = rotateVectorToShared(rightLocal)
        val payload = mapOf(
            "ts" to System.currentTimeMillis(),
            "tracking" to tracking,
            "fallback" to fallbackMode,
            "fps" to measuredFps,
            "planes" to planeCount,
            "quality" to quality,
            "width" to width,
            "height" to height,
            "camera" to mapOf("x" to cameraShared[0], "y" to cameraShared[1], "z" to cameraShared[2]),
            "forward" to mapOf("x" to forward[0], "y" to forward[1], "z" to forward[2]),
            "right" to mapOf("x" to right[0], "y" to right[1], "z" to right[2]),
            "view" to viewMatrix.toWire(),
            "projection" to projectionMatrix.toWire(),
            "viewProjection" to viewProjection.toWire(),
        )
        mainHandler.post {
            try {
                sink.success(payload)
            } catch (error: Throwable) {
                Log.w(TAG, "frame emit", error)
            }
        }
    }

    private companion object {
        const val TAG = "IndoStrike.ArView"
    }
}
