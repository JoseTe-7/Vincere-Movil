package io.github.instantreplay.replay_capture_android

import android.Manifest
import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.util.Log
import android.view.WindowManager
import android.net.Uri
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.view.TextureRegistry
import io.github.instantreplay.replay_capture_android.buffer.RingBuffer
import io.github.instantreplay.replay_capture_android.outbox.Outbox
import io.github.instantreplay.replay_capture_android.recording.MediaStorePartStore
import io.github.instantreplay.replay_capture_android.recording.LegacyFilePartStore
import io.github.instantreplay.replay_capture_android.recording.SessionRecorder
import java.io.File
import java.util.concurrent.Executors

class ReplayCaptureAndroidPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.RequestPermissionsResultListener,
    CaptureHostApi {

    private lateinit var context: Context
    private lateinit var textures: TextureRegistry
    private lateinit var messenger: BinaryMessenger
    private lateinit var events: CaptureEventsApi
    private var youtubeChannel: MethodChannel? = null
    private var youtubePlayer: ExoPlayer? = null
    // Invalidates an in-flight yt-dlp lookup if the screen is closed before it completes.
    @Volatile private var youtubeRequestGeneration = 0L
    @Volatile private var youtubeDownloadProcessId: String? = null
    private val youtubeResolver = Executors.newSingleThreadExecutor { r ->
        Thread(r, "vh-youtube-resolver").apply { isDaemon = true }
    }
    private lateinit var outbox: Outbox
    private lateinit var recorder: SessionRecorder
    private val mainHandler = Handler(Looper.getMainLooper())

    private var activityBinding: ActivityPluginBinding? = null
    private val activity: Activity? get() = activityBinding?.activity
    private var pendingPermission: ((Result<Boolean>) -> Unit)? = null

    private var engine: CaptureEngine? = null
    private var live: LiveStreamer? = null
    private var preview: TextureRegistry.SurfaceProducer? = null
    private var previewEnabled = true

    /**
     * With the screen off or the app in the background Flutter stops consuming preview frames, and
     * drawing into them stalls the GL pipeline until the HQ recording drops frames. Measured on the
     * reference phone: ~5 lost frames per second after screen-off. So the preview is detached then.
     */
    private var appVisible = true
    private var liveAttached = false
    private val showPreview get() = previewEnabled && appVisible

    private val lifecycle = object : Application.ActivityLifecycleCallbacks {
        override fun onActivityStarted(a: Activity) = onVisibility(a, true)
        override fun onActivityStopped(a: Activity) = onVisibility(a, false)
        override fun onActivityCreated(a: Activity, state: Bundle?) = Unit
        override fun onActivityResumed(a: Activity) = Unit
        override fun onActivityPaused(a: Activity) = Unit
        override fun onActivitySaveInstanceState(a: Activity, state: Bundle) = Unit
        override fun onActivityDestroyed(a: Activity) = Unit
    }

    private fun onVisibility(a: Activity, visible: Boolean) {
        if (a !== activity || appVisible == visible) return
        appVisible = visible
        applyPreview()
    }
    private var ring: RingBuffer? = null
    private var ringWindowSeconds = 0
    private val thermalPolicy = ThermalPolicy()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        textures = binding.textureRegistry
        messenger = binding.binaryMessenger
        events = CaptureEventsApi(messenger)
        MethodChannel(messenger, "vincerehandball/live_ice").setMethodCallHandler { call, result ->
            if (call.method == "set") {
                LiveIce.set(call.arguments as? List<*>)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        youtubeChannel = MethodChannel(messenger, "vincerehandball/youtube_live").also { channel ->
            channel.setMethodCallHandler(::handleYoutubeMethod)
        }
        // Warm the yt-dlp runtime before the user requests a live stream or a finished video.
        // This moves Python/native initialization out of the first visible connection attempt.
        youtubeResolver.execute {
            try {
                YoutubeDL.getInstance().init(context)
                Log.i(TAG, "yt-dlp runtime pre-initialized")
            } catch (error: Throwable) {
                Log.w(TAG, "yt-dlp pre-initialization failed; it will retry on demand", error)
            }
        }
        val outboxDir = File(context.getExternalFilesDir(null) ?: context.filesDir, "outbox")
        outbox = Outbox(outboxDir) { clip -> mainHandler.post { events.onClipChanged(clip) {} } }
        val partStore = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStorePartStore(context.contentResolver)
        } else {
            @Suppress("DEPRECATION")
            val movies = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES)
            LegacyFilePartStore(context, File(movies, "VincereHandball"))
        }
        recorder = SessionRecorder(
            store = partStore,
            stateDir = File(context.filesDir, "recording"),
            freeBytes = ::sharedFreeBytes,
            onStatus = { status -> mainHandler.post { events.onRecording(status) {} } },
            onSaved = { saved -> mainHandler.post { events.onRecordingSaved(saved) {} } },
        )
        CaptureHostApi.setUp(messenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        youtubeRequestGeneration++
        youtubeDownloadProcessId?.let { processId ->
            try { YoutubeDL.getInstance().destroyProcessById(processId) } catch (_: Exception) { }
        }
        youtubeDownloadProcessId = null
        stopCapture()
        youtubeChannel?.setMethodCallHandler(null)
        youtubeChannel = null
        youtubeResolver.shutdownNow()
        outbox.release()
        recorder.release()
    }

    private fun handleYoutubeMethod(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "connect" -> {
                val url = call.argument<String>("url")?.trim().orEmpty()
                if (!isYoutubeUrl(url)) {
                    result.error("invalid_url", "Introduce un enlace válido de YouTube.", null)
                    return
                }
                if (engine != null) {
                    result.error("busy", "Detén primero la captura actual.", null)
                    return
                }
                val crop = ExternalCrop.fromKey(call.argument<String>("crop"))
                val requestGeneration = ++youtubeRequestGeneration
                Log.i(TAG, "YouTube connect requested; crop=${crop.key}")
                youtubeResolver.execute {
                    try {
                        Log.i(TAG, "Initializing yt-dlp runtime")
                        // The same yt-dlp extraction path used by the desktop application, but
                        // executed on-device so no second PC or camera endpoint is required.
                        YoutubeDL.getInstance().init(context)
                        Log.i(TAG, "yt-dlp runtime initialized; resolving live URL")
                        val request = YoutubeDLRequest(url).apply {
                            addOption(
                                "-f",
                                "best[protocol^=m3u8][height<=720][fps<=30][vcodec^=avc1]/" +
                                    "bestvideo[protocol^=m3u8][height<=720][fps<=30][vcodec^=avc1]/" +
                                    "best[protocol^=m3u8][height<=720][fps<=30]/" +
                                    "bestvideo[protocol^=m3u8][height<=720][fps<=30]/" +
                                    "best[height<=720][fps<=30][vcodec^=avc1]/" +
                                    "bestvideo[height<=720][fps<=30][vcodec^=avc1]/" +
                                    "best[height<=720][fps<=30]/bestvideo[height<=720][fps<=30]/" +
                                    "best[height<=720]/best",
                            )
                            addOption("--extractor-args", "youtube:player_client=android,web,mweb")
                            addOption("--no-playlist")
                            addOption("--extractor-retries", "2")
                            addOption("--retries", "2")
                            addOption("--socket-timeout", "12")
                            addOption("--no-warnings")
                        }
                        val info = YoutubeDL.getInstance().getInfo(request)
                        Log.i(TAG, "yt-dlp resolution completed; title=${info.title.orEmpty()}")
                        val streamUrl = info.url?.takeIf { it.isNotBlank() }
                            ?: throw IllegalStateException("yt-dlp no ha devuelto una URL de vídeo reproducible")
                        mainHandler.post {
                            if (requestGeneration != youtubeRequestGeneration) {
                                result.error("cancelled", "Conexión cancelada.", null)
                                return@post
                            }
                            try {
                                Log.i(TAG, "Starting external capture pipeline; crop=${crop.key}")
                                val textureId = startExternalCapture(streamUrl, crop)
                                Log.i(TAG, "External capture started; textureId=$textureId")
                                result.success(mapOf("textureId" to textureId, "title" to (info.title ?: "Directo de YouTube")))
                            } catch (e: LinkageError) {
                                Log.e(TAG, "Native linkage failure while starting YouTube capture", e)
                                stopCapture()
                                result.error(
                                    "youtube_native_runtime_error",
                                    "No se pudo cargar un componente nativo de YouTube: ${e.message ?: e.javaClass.simpleName}",
                                    null,
                                )
                            } catch (e: Exception) {
                                Log.e(TAG, "Failed to start YouTube capture", e)
                                stopCapture()
                                result.error("youtube_start_failed", e.message ?: "No se pudo iniciar el directo", null)
                            }
                        }
                    } catch (e: LinkageError) {
                        Log.e(TAG, "Native linkage failure in yt-dlp runtime", e)
                        mainHandler.post {
                            if (requestGeneration == youtubeRequestGeneration) {
                                result.error(
                                    "youtube_native_runtime_error",
                                    "No se pudo cargar el runtime nativo de yt-dlp: ${e.message ?: e.javaClass.simpleName}",
                                    null,
                                )
                            } else {
                                result.error("cancelled", "Conexión cancelada.", null)
                            }
                        }
                    } catch (e: Exception) {
                        Log.e(TAG, "yt-dlp failed to resolve YouTube URL", e)
                        mainHandler.post {
                            if (requestGeneration == youtubeRequestGeneration) {
                                result.error("youtube_resolve_failed", youtubeErrorMessage(e), null)
                            } else {
                                result.error("cancelled", "Conexión cancelada.", null)
                            }
                        }
                    }
                }
            }
            "downloadVideo" -> {
                val url = call.argument<String>("url")?.trim().orEmpty()
                if (!isYoutubeUrl(url)) {
                    result.error("invalid_url", "Introduce un enlace válido de YouTube.", null)
                    return
                }
                val requestGeneration = ++youtubeRequestGeneration
                youtubeResolver.execute {
                    try {
                        if (requestGeneration != youtubeRequestGeneration) {
                            throw IllegalStateException("Descarga cancelada.")
                        }
                        YoutubeDL.getInstance().init(context)
                        if (requestGeneration != youtubeRequestGeneration) {
                            throw IllegalStateException("Descarga cancelada.")
                        }
                        context.cacheDir.listFiles()
                            ?.filter { it.name.startsWith("youtube_finished.") }
                            ?.forEach { it.delete() }
                        val request = YoutubeDLRequest(url).apply {
                            addOption("-f", "best[height<=720]/best")
                            // android_vr has recently returned CDN 403s for some videos.
                            // The standard android client avoids that path and is the current
                            // fallback recommended by yt-dlp for this specific failure.
                            addOption("--extractor-args", "youtube:player_client=android")
                            addOption("--no-playlist")
                            addOption("--no-warnings")
                            addOption("--socket-timeout", "20")
                            addOption("--retries", "2")
                            addOption("--extractor-retries", "2")
                            addOption("--print", "before_dl:VHTITLE:%(title)s")
                            addOption("--print", "after_move:VHPATH:%(filepath)s")
                            addOption("-o", File(context.cacheDir, "youtube_finished.%(ext)s").absolutePath)
                        }
                        val processId = "vincerehandball_youtube_finished_$requestGeneration"
                        youtubeDownloadProcessId = processId
                        if (requestGeneration != youtubeRequestGeneration) {
                            youtubeDownloadProcessId = null
                            throw IllegalStateException("Descarga cancelada.")
                        }
                        val response = YoutubeDL.getInstance().execute(request, processId) { progress, etaSeconds, line ->
                            mainHandler.post {
                                youtubeChannel?.invokeMethod(
                                    "downloadProgress",
                                    mapOf(
                                        "progress" to progress.toDouble().takeIf { it >= 0.0 },
                                        "etaSeconds" to etaSeconds.takeIf { it >= 0 },
                                        "line" to line,
                                    ),
                                )
                            }
                            Unit
                        }
                        if (youtubeDownloadProcessId == processId) youtubeDownloadProcessId = null
                        val outputLines = response.out.lineSequence().toList()
                        val title = outputLines.firstOrNull { it.startsWith("VHTITLE:") }
                            ?.removePrefix("VHTITLE:")?.trim()?.takeIf { it.isNotBlank() } ?: "Vídeo de YouTube"
                        val printedPath = outputLines.firstOrNull { it.startsWith("VHPATH:") }
                            ?.removePrefix("VHPATH:")?.trim()
                        val candidates = listOfNotNull(
                            printedPath?.let(::File),
                            File(context.cacheDir, "youtube_finished.mp4"),
                            File(context.cacheDir, "youtube_finished.webm"),
                            File(context.cacheDir, "youtube_finished.mkv"),
                        )
                        val downloaded = candidates.firstOrNull { it.isFile && it.length() > 0L }
                            ?: throw IllegalStateException("No se ha encontrado el vídeo descargado en formato reproducible")
                        mainHandler.post {
                            if (requestGeneration != youtubeRequestGeneration) {
                                downloaded.delete()
                                result.error("cancelled", "Descarga cancelada.", null)
                            } else {
                                result.success(mapOf("path" to downloaded.absolutePath, "title" to title))
                            }
                        }
                    } catch (error: Throwable) {
                        youtubeDownloadProcessId = null
                        context.cacheDir.listFiles()
                            ?.filter { it.name.startsWith("youtube_finished.") }
                            ?.forEach { it.delete() }
                        Log.e(TAG, "Failed to download finished YouTube video", error)
                        mainHandler.post {
                            if (requestGeneration == youtubeRequestGeneration) {
                                result.error("youtube_download_failed", youtubeDownloadErrorMessage(error as? Exception ?: Exception(error)), null)
                            } else {
                                result.error("cancelled", "Descarga cancelada.", null)
                            }
                        }
                    }
                }
            }
            "cancelDownload" -> {
                youtubeRequestGeneration++
                youtubeDownloadProcessId?.let { processId ->
                    try {
                        YoutubeDL.getInstance().destroyProcessById(processId)
                    } catch (error: Exception) {
                        Log.w(TAG, "Could not stop the finished-video download", error)
                    }
                }
                youtubeDownloadProcessId = null
                result.success(null)
            }
            "disconnect" -> {
                youtubeRequestGeneration++
                stopCapture()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun isYoutubeUrl(raw: String): Boolean = try {
        val uri = Uri.parse(raw)
        uri.scheme == "https" && uri.host?.lowercase() in setOf(
            "youtube.com", "www.youtube.com", "m.youtube.com", "youtu.be", "gaming.youtube.com",
        )
    } catch (_: Exception) {
        false
    }

    private fun youtubeDownloadErrorMessage(error: Exception): String {
        val detail = error.message.orEmpty()
        return when {
            detail.contains("private", ignoreCase = true) || detail.contains("members-only", ignoreCase = true) ->
                "El vídeo es privado o requiere una cuenta autorizada."
            detail.contains("age", ignoreCase = true) ->
                "YouTube exige una comprobación de edad para este vídeo."
            detail.isNotBlank() -> detail
            else -> "No se pudo descargar el vídeo de YouTube. Comprueba el enlace y la conexión."
        }
    }

    private fun youtubeErrorMessage(error: Exception): String {
        val detail = error.message.orEmpty()
        return when {
            detail.contains("not live", ignoreCase = true) -> "El enlace no corresponde a un directo disponible."
            detail.contains("private", ignoreCase = true) || detail.contains("members-only", ignoreCase = true) ->
                "El directo es privado o requiere una cuenta autorizada."
            detail.contains("age", ignoreCase = true) -> "YouTube exige una comprobación de edad para este directo."
            detail.isNotBlank() -> detail
            else -> "No se pudo obtener el vídeo de YouTube. Comprueba el enlace y la conexión."
        }
    }

    /** Starts the existing H.264 ring-buffer pipeline, with Media3 decoding the external stream. */
    private fun startExternalCapture(streamUrl: String, crop: ExternalCrop): Long {
        if (engine != null) throw IllegalStateException("Ya hay otra captura activa")
        val config = CaptureConfig(width = 1280, height = 720, fps = 30, bitrate = 4_000_000, windowSeconds = 75)
        val activeRing = ringFor(config.windowSeconds)
        val producer = textures.createSurfaceProducer().apply { setSize(PREVIEW_WIDTH, PREVIEW_HEIGHT) }
        val capture = CaptureEngine(context, config, activeRing, ::emit)
        var player: ExoPlayer? = null
        try {
            val inputSurface = capture.startExternal(crop)
            if (showPreview) capture.setPreviewSurface(producer.surface, PREVIEW_WIDTH, PREVIEW_HEIGHT)
            player = ExoPlayer.Builder(context).build().apply {
                setVideoSurface(inputSurface)
                addListener(object : Player.Listener {
                    override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
                        val message = "Error reproduciendo el directo: ${error.message ?: error.errorCodeName}"
                        emit(mapOf("type" to "error", "message" to message))
                        mainHandler.post { youtubeChannel?.invokeMethod("playbackError", message) }
                    }
                })
                val itemBuilder = MediaItem.Builder().setUri(streamUrl)
                if (streamUrl.contains("m3u8", ignoreCase = true) ||
                    streamUrl.contains("manifest/hls", ignoreCase = true)) {
                    itemBuilder.setMimeType(MimeTypes.APPLICATION_M3U8)
                }
                setMediaItem(itemBuilder.build())
                playWhenReady = true
                prepare()
            }
        } catch (e: Exception) {
            player?.release()
            capture.release()
            producer.release()
            throw e
        } catch (e: LinkageError) {
            player?.release()
            capture.release()
            producer.release()
            throw e
        }
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() {
                if (showPreview) engine?.setPreviewSurface(producer.surface, PREVIEW_WIDTH, PREVIEW_HEIGHT)
            }
            override fun onSurfaceCleanup() {
                engine?.setPreviewSurface(null, 0, 0)
            }
        })
        engine = capture
        live = null // Local review does not need to start the WebRTC stack.
        liveAttached = false
        preview = producer
        youtubePlayer = player
        outbox.attach(activeRing)
        recorder.attach(activeRing, config.bitrate)
        CaptureService.start(context, mediaPlayback = true)
        activity?.window?.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        thermalPolicy.reset()
        applyThermal(capture.currentThermalStatus)
        return producer.id()
    }

    // region CaptureHostApi

    override fun requestPermission(callback: (Result<Boolean>) -> Unit) {
        val missing = requiredCapturePermissions().filterNot(::hasPermission)
        if (missing.isEmpty()) return callback(Result.success(true))
        val host = activity
            ?: return callback(Result.failure(FlutterError("no_activity", "Plugin is not attached to an activity")))
        // A second request while the system dialog is still up would never be answered; settle the
        // earlier one with the current state so its caller does not hang.
        pendingPermission?.invoke(Result.success(hasRequiredCapturePermissions()))
        pendingPermission = callback
        host.requestPermissions(missing.toTypedArray(), PERMISSION_REQUEST)
    }

    override fun supportedProfiles(): List<CaptureProfile> = Profiles.supported(context)

    override fun start(request: StartRequest): StartResult {
        if (engine != null) throw FlutterError("busy", "Capture already running")
        if (!hasRequiredCapturePermissions()) {
            throw FlutterError("permission", "Camera and storage permissions not granted")
        }
        val profile = supportedProfiles().firstOrNull { it.id == request.profileId }
            ?: throw FlutterError("profile", "Profile ${request.profileId} is not supported on this device")

        val config = CaptureConfig(
            width = profile.width.toInt(),
            height = profile.height.toInt(),
            fps = profile.fps.toInt(),
            bitrate = profile.bitrate.toInt(),
            windowSeconds = request.windowSeconds.toInt(),
        )
        val ring = ringFor(config.windowSeconds)
        val producer = textures.createSurfaceProducer().apply { setSize(PREVIEW_WIDTH, PREVIEW_HEIGHT) }
        val capture = CaptureEngine(context, config, ring, ::emit)
        var streamer: LiveStreamer? = null

        try {
            capture.start()
            if (showPreview) capture.setPreviewSurface(producer.surface, PREVIEW_WIDTH, PREVIEW_HEIGHT)
            streamer = LiveStreamer(context, ::emit)
        } catch (e: Exception) {
            capture.release()
            streamer?.release()
            producer.release()
            throw FlutterError("start_failed", e.message)
        }
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() {
                if (showPreview) engine?.setPreviewSurface(producer.surface, PREVIEW_WIDTH, PREVIEW_HEIGHT)
            }

            override fun onSurfaceCleanup() {
                engine?.setPreviewSurface(null, 0, 0)
            }
        })

        engine = capture
        live = streamer
        preview = producer
        outbox.attach(ring)
        recorder.attach(ring, config.bitrate)
        CaptureService.start(context)
        activity?.window?.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        // The engine only reports changes; a phone that is already hot must degrade from the start.
        thermalPolicy.reset()
        applyThermal(capture.currentThermalStatus)

        return StartResult(
            textureId = producer.id(),
            encoder = capture.encoderName,
            highProfile = capture.highProfile,
            sensorOrientation = capture.sensorOrientation.toLong(),
        )
    }

    override fun stop() = stopCapture()

    override fun setPreviewEnabled(enabled: Boolean) {
        previewEnabled = enabled
        applyPreview()
    }

    private fun applyPreview() {
        val producer = preview ?: return
        engine?.setPreviewSurface(if (showPreview) producer.surface else null, PREVIEW_WIDTH, PREVIEW_HEIGHT)
    }

    override fun saveClip(request: SaveRequest, callback: (Result<ClipInfo>) -> Unit) {
        outbox.save(request) { result -> mainHandler.post { callback(result) } }
    }

    override fun listClips(): List<ClipInfo> = outbox.list()

    override fun getClip(id: String): ClipInfo? = outbox.get(id)

    override fun ackClip(id: String, sha256: String): Boolean = outbox.ack(id, sha256)

    override fun liveOffer(viewerId: String, codec: String, callback: (Result<String>) -> Unit) {
        val streamer = live ?: return callback(Result.failure(FlutterError("not_running", "Capture is not running")))
        updateLiveOutput(attach = true)
        streamer.createOffer(viewerId, codec) { r ->
            mainHandler.post { callback(r.recoverCatching { throw FlutterError("offer_failed", it.message) }) }
        }
    }

    override fun liveAnswer(viewerId: String, sdp: String, callback: (Result<Unit>) -> Unit) {
        val streamer = live ?: return callback(Result.failure(FlutterError("not_running", "Capture is not running")))
        streamer.setAnswer(viewerId, sdp) { r ->
            mainHandler.post { callback(r.recoverCatching { throw FlutterError("answer_failed", it.message) }) }
        }
    }

    override fun liveAddIceCandidate(viewerId: String, candidate: String, sdpMid: String?, sdpMLineIndex: Long?) {
        live?.addIceCandidate(viewerId, candidate, sdpMid, sdpMLineIndex?.toInt())
    }

    override fun liveClose(viewerId: String) {
        live?.close(viewerId)
        updateLiveOutput(attach = false)
    }

    /** The live surface is only fed while someone watches: the copy costs GPU time the HQ path needs. */
    private fun updateLiveOutput(attach: Boolean) {
        val streamer = live ?: return
        val want = attach || streamer.viewerCount > 0
        if (want == liveAttached) return
        liveAttached = want
        engine?.setLiveSurface(if (want) streamer.surface else null, LiveStreamer.WIDTH, LiveStreamer.HEIGHT)
    }

    override fun liveStats(callback: (Result<List<LiveViewerStats>>) -> Unit) {
        val streamer = live ?: return callback(Result.success(emptyList()))
        streamer.stats { stats -> mainHandler.post { callback(Result.success(stats.map(::toLiveStats))) } }
    }

    override fun recordingStatus(): RecordingStatus = recorder.currentStatus()

    override fun recordStart(includeSeconds: Long, callback: (Result<RecordingStatus>) -> Unit) {
        recorder.start(includeSeconds) { r -> mainHandler.post { callback(r) } }
    }

    override fun recordPause(callback: (Result<RecordingStatus>) -> Unit) {
        recorder.pause { r -> mainHandler.post { callback(r) } }
    }

    override fun recordStop(callback: (Result<RecordingSaved?>) -> Unit) {
        recorder.stop { r -> mainHandler.post { callback(r) } }
    }

    override fun recoverRecordings(callback: (Result<List<RecordingSaved>>) -> Unit) {
        recorder.recover { r -> mainHandler.post { callback(r) } }
    }

    /** Free space on shared storage, where Movies/VincereHandball lives. */
    @Suppress("DEPRECATION")
    private fun sharedFreeBytes(): Long = StatFs(Environment.getExternalStorageDirectory().path).availableBytes

    // endregion

    /**
     * One ring per window size, kept across starts so a clip still waiting for its post-roll keeps
     * its fragments; each start is a new epoch instead.
     */
    private fun ringFor(windowSeconds: Int): RingBuffer {
        val existing = ring
        if (existing != null && ringWindowSeconds == windowSeconds) {
            existing.newEpoch()
            return existing
        }
        return RingBuffer(File(context.cacheDir, "ring"), windowSeconds * 1_000_000L).also {
            ring = it
            ringWindowSeconds = windowSeconds
        }
    }

    private fun stopCapture() {
        // Release the decoder before its SurfaceTexture is torn down by CaptureEngine.
        youtubePlayer?.let { player ->
            try { player.clearVideoSurface() } catch (_: Exception) { }
            player.release()
        }
        youtubePlayer = null
        // Ends the epoch so saves waiting for a post-roll that will never come stop waiting now.
        ring?.newEpoch()
        // Engine first: it stops drawing into the live surface before the streamer is released.
        engine?.release()
        engine = null
        live?.release()
        live = null
        liveAttached = false
        preview?.release()
        preview = null
        outbox.attach(null)
        // Closes the open part; a recording continues in a new part when capture starts again.
        recorder.detach()
        CaptureService.stop(context)
        activity?.window?.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    /** Engine events arrive as maps from background threads; forward them typed on the main thread. */
    private fun emit(event: Map<String, Any?>) {
        mainHandler.post {
            when (event["type"]) {
                "stats" -> events.onStats(toStats(event)) {}
                "thermal" -> applyThermal(event["status"] as Int)
                "camera" -> events.onCameraState(event["state"] as String) {}
                "error" -> events.onError(event["message"] as String) {}
                "live" -> events.onLiveState(event["viewer"] as String, event["state"] as String) {}
                "live_ice" -> events.onLiveIceCandidate(
                    event["viewer"] as String,
                    event["candidate"] as String,
                    event["sdpMid"] as String?,
                    (event["sdpMLineIndex"] as Int?)?.toLong(),
                ) {}
            }
        }
    }

    /**
     * Applies in-process effects up to the escalated action (SPEC §3.6). Lowering fps or resolution
     * needs a capture restart with another profile, which the Dart side does on the event.
     */
    private fun applyThermal(status: Int) {
        val action = thermalPolicy.onStatus(status) ?: return
        if (action.ordinal >= ThermalAction.PREVIEW_OFF.ordinal) setPreviewEnabled(false)
        if (action.ordinal >= ThermalAction.REDUCE_LIVE_BITRATE.ordinal) live?.setMaxBitrate(THERMAL_LIVE_BITRATE)
        if (action == ThermalAction.STOP_LIVE) {
            live?.closeAll()
            updateLiveOutput(attach = false)
        }
        events.onThermal(ThermalEvent(status = status.toLong(), action = action)) {}
    }

    private fun toStats(e: Map<String, Any?>): CaptureStats {
        val (clips, bytes) = outbox.stats()
        fun long(key: String) = (e[key] as Number?)?.toLong() ?: 0L
        return CaptureStats(
            encodedFrames = long("encodedFrames"),
            fps = (e["fps"] as Number?)?.toDouble() ?: 0.0,
            gaps = long("gaps"),
            cameraGaps = long("cameraGaps"),
            glGaps = long("glGaps"),
            bufferMs = long("bufferMs"),
            bufferBytes = long("bufferBytes"),
            outboxClips = clips,
            outboxBytes = bytes,
            thermalStatus = long("thermalStatus"),
            thermalHeadroom = (e["thermalHeadroom"] as Number?)?.toDouble(),
            batteryTempC = (e["batteryTempC"] as Number?)?.toDouble(),
            batteryPercent = (e["batteryPercent"] as Number?)?.toLong(),
            plugged = e["plugged"] == true,
            recording = recorder.currentStatus(),
        )
    }

    private fun toLiveStats(m: Map<String, Any?>) = LiveViewerStats(
        viewerId = m["viewer"] as String,
        codec = m["codec"] as String?,
        encoderImplementation = m["encoderImplementation"] as String?,
        framesPerSecond = (m["framesPerSecond"] as String?)?.toDoubleOrNull(),
        frameWidth = (m["frameWidth"] as String?)?.toDoubleOrNull()?.toLong(),
        frameHeight = (m["frameHeight"] as String?)?.toDoubleOrNull()?.toLong(),
        qualityLimitationReason = m["qualityLimitationReason"] as String?,
    )

    // region Permissions / ActivityAware

    private fun requiredCapturePermissions(): List<String> = buildList {
        add(Manifest.permission.CAMERA)
        // Shared Movies/VincereHandball files on Android 8.1/9 use legacy external storage.
        if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.P) {
            add(Manifest.permission.READ_EXTERNAL_STORAGE)
            add(Manifest.permission.WRITE_EXTERNAL_STORAGE)
        }
    }

    private fun hasPermission(permission: String) =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun hasRequiredCapturePermissions() = requiredCapturePermissions().all(::hasPermission)

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        pendingPermission?.invoke(Result.success(hasRequiredCapturePermissions()))
        pendingPermission = null
        return true
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
        binding.activity.application.registerActivityLifecycleCallbacks(lifecycle)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        activityBinding?.let {
            it.removeRequestPermissionsResultListener(this)
            it.activity.application.unregisterActivityLifecycleCallbacks(lifecycle)
        }
        activityBinding = null
    }

    // endregion

    private companion object {
        const val TAG = "ReplayCaptureYoutube"
        const val PERMISSION_REQUEST = 4207
        const val PREVIEW_WIDTH = 1280
        const val PREVIEW_HEIGHT = 720
        const val THERMAL_LIVE_BITRATE = 1_500_000
    }
}
