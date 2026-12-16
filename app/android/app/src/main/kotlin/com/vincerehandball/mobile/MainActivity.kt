package com.vincerehandball.mobile

import android.content.Context
import android.content.pm.PackageManager
import android.content.res.AssetManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    // One executor per Activity instance: shut down in onDestroy, a recreated Activity builds its own.
    private val thumbnailExecutor = Executors.newSingleThreadExecutor()

    override fun onDestroy() {
        thumbnailExecutor.shutdown()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val appContext = applicationContext
        val mainHandler = Handler(Looper.getMainLooper())
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WebBundle.CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "extract" -> WebBundle.executor.execute {
                    try {
                        val path = WebBundle.extract(appContext)
                        mainHandler.post { result.success(path) }
                    } catch (e: Exception) {
                        Log.e(WebBundle.TAG, "Web bundle extraction failed", e)
                        mainHandler.post { result.error("extract_failed", e.message, null) }
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ClipThumbnail.CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "generate" -> {
                    val videoPath = call.argument<String>("videoPath")
                    val outputPath = call.argument<String>("outputPath")
                    val maxEdge = call.argument<Number>("maxEdge")?.toInt()
                    val quality = call.argument<Number>("quality")?.toInt()
                    if (videoPath.isNullOrBlank() || outputPath.isNullOrBlank()) {
                        result.error("invalid_arguments", "Falta la ruta del vídeo o de la miniatura", null)
                    } else {
                        thumbnailExecutor.execute {
                            try {
                                val path = when {
                                    maxEdge != null && quality != null ->
                                        ClipThumbnail.generate(videoPath, outputPath, maxEdge, quality)
                                    maxEdge != null -> ClipThumbnail.generate(videoPath, outputPath, maxEdge)
                                    quality != null ->
                                        ClipThumbnail.generate(videoPath, outputPath, quality = quality)
                                    else -> ClipThumbnail.generate(videoPath, outputPath)
                                }
                                mainHandler.post { result.success(path) }
                            } catch (e: Exception) {
                                Log.w("ClipThumbnail", "Thumbnail generation failed", e)
                                mainHandler.post { result.error("thumbnail_failed", e.message, null) }
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ClipConcat.CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "concat" -> {
                    val replied = AtomicBoolean(false)
                    fun completeSuccess(path: String) {
                        mainHandler.post {
                            if (replied.compareAndSet(false, true)) result.success(path)
                        }
                    }
                    fun completeFailure(error: Throwable) {
                        if (error !is ExportFailure) Log.e(ClipConcat.TAG, "Concat failed", error)
                        mainHandler.post {
                            if (replied.compareAndSet(false, true)) {
                                result.error(
                                    "concat_failed",
                                    error.message ?: "No se pudieron unir los clips",
                                    ExportEncoders.details(error, (error as? ExportFailure)?.attempts ?: -1),
                                )
                            }
                        }
                    }
                    try {
                        val inputs = call.argument<List<String>>("inputs").orEmpty()
                        val output = call.argument<String>("output")
                        if (inputs.isEmpty() || output.isNullOrBlank()) {
                            completeFailure(IllegalArgumentException("Faltan los clips o la ruta de salida"))
                        } else {
                            ClipConcat.concat(
                                appContext,
                                inputs,
                                output,
                                onSuccess = ::completeSuccess,
                                onFailure = ::completeFailure,
                            )
                        }
                    } catch (error: Throwable) {
                        completeFailure(error)
                    }
                }
                "trimAnnotate" -> {
                    val replied = AtomicBoolean(false)
                    fun completeSuccess(path: String) {
                        mainHandler.post {
                            if (replied.compareAndSet(false, true)) result.success(path)
                        }
                    }
                    fun completeFailure(error: Throwable) {
                        // ExportFailure was already logged (with encoder diagnostics) by ClipEditExporter.
                        if (error !is ExportFailure) Log.e("ClipEditExporter", "Trim/annotation export failed: ${ExportEncoders.describe(error)}", error)
                        mainHandler.post {
                            if (replied.compareAndSet(false, true)) {
                                result.error(
                                    "trim_annotate_failed",
                                    error.message ?: "No se pudo guardar el recorte",
                                    ExportEncoders.details(error, (error as? ExportFailure)?.attempts ?: -1),
                                )
                            }
                        }
                    }
                    try {
                        val input = call.argument<String>("input")
                        val output = call.argument<String>("output")
                        val startMs = call.argument<Number>("startMs")?.toLong() ?: 0L
                        val endMs = call.argument<Number>("endMs")?.toLong() ?: 0L
                        val title = call.argument<String>("title").orEmpty()
                        val tags = call.argument<List<Map<String, Any?>>>("tags").orEmpty().mapNotNull { item ->
                            val name = item["name"] as? String ?: return@mapNotNull null
                            val color = (item["color"] as? Number)?.toInt() ?: android.graphics.Color.DKGRAY
                            ClipEditExporter.Label(name, color)
                        }
                        val strokes = call.argument<List<Map<String, Any?>>>("strokes").orEmpty().mapNotNull { item ->
                            TelestratorPayload.parseStroke(item)
                        }
                        val analysis = (call.argument<Map<String, Any?>>("analysis"))?.let { raw ->
                            ClipEditExporter.Analysis(
                                speedSegments = (raw["speedSegments"] as? List<*>).orEmpty().mapNotNull { entry ->
                                    val m = entry as? Map<*, *> ?: return@mapNotNull null
                                    val s = (m["startMs"] as? Number)?.toLong() ?: return@mapNotNull null
                                    val e = (m["endMs"] as? Number)?.toLong() ?: return@mapNotNull null
                                    val r = (m["rate"] as? Number)?.toFloat() ?: return@mapNotNull null
                                    if (e <= s || r <= 0f) null else ClipEditExporter.SpeedSegment(s, e, r)
                                },
                                freezePoints = (raw["freezePoints"] as? List<*>).orEmpty().mapNotNull { entry ->
                                    val m = entry as? Map<*, *> ?: return@mapNotNull null
                                    val at = (m["atMs"] as? Number)?.toLong() ?: return@mapNotNull null
                                    val hold = (m["holdMs"] as? Number)?.toLong() ?: return@mapNotNull null
                                    if (hold <= 0L) null else ClipEditExporter.FreezePoint(at, hold)
                                },
                            )
                        }
                        // Library saves are clean (no labels, title or brand mark); see ClipEditExporter.
                        val includeWatermark = call.argument<Boolean>("includeWatermark") ?: true
                        if (input.isNullOrBlank() || output.isNullOrBlank()) {
                            completeFailure(IllegalArgumentException("Falta la ruta del vídeo de entrada o salida"))
                        } else {
                            ClipEditExporter.export(
                                appContext, input, output, startMs, endMs, title, tags, strokes,
                                includeWatermark = includeWatermark,
                                analysis = analysis,
                                bitmaps = TelestratorPayload.parseBitmaps(call.argument<Any>("bitmaps")),
                                zooms = ZoomPlan.parse(call.argument<Any>("zooms")),
                                onSuccess = ::completeSuccess,
                                onFailure = ::completeFailure,
                            )
                        }
                    } catch (error: Throwable) {
                        completeFailure(error)
                    }
                }
                "overlay" -> {
                    val replied = AtomicBoolean(false)
                    fun completeSuccess(path: String) {
                        mainHandler.post {
                            if (replied.compareAndSet(false, true)) result.success(path)
                        }
                    }
                    fun completeFailure(error: Throwable, code: String = "overlay_failed") {
                        if (error !is ExportFailure) Log.e("ClipOverlayExporter", "Overlay export failed", error)
                        mainHandler.post {
                            if (replied.compareAndSet(false, true)) {
                                result.error(
                                    code,
                                    error.message ?: "No se pudo exportar el vídeo",
                                    ExportEncoders.details(error, (error as? ExportFailure)?.attempts ?: -1),
                                )
                            }
                        }
                    }
                    try {
                        val input = call.argument<String>("input")
                        val output = call.argument<String>("output")
                        val title = call.argument<String>("title").orEmpty()
                        val tags = call.argument<List<Map<String, Any?>>>("tags").orEmpty().mapNotNull { item ->
                            val name = item["name"] as? String ?: return@mapNotNull null
                            val color = (item["color"] as? Number)?.toInt() ?: android.graphics.Color.DKGRAY
                            ClipOverlayExporter.Label(name, color)
                        }
                        val introVideos = call.argument<List<String>>("introVideos").orEmpty()
                        val introSlides = call.argument<List<Map<String, Any?>>>("introSlides").orEmpty().mapNotNull { item ->
                            val path = item["path"] as? String ?: return@mapNotNull null
                            ClipOverlayExporter.IntroSlide(
                                path = path,
                                isVideo = item["isVideo"] as? Boolean ?: false,
                                template = item["template"] as? String ?: "tactical_board",
                                backgroundColor = (item["backgroundColor"] as? Number)?.toInt() ?: 0xFF071426.toInt(),
                                accentColor = (item["accentColor"] as? Number)?.toInt() ?: 0xFF25C3E8.toInt(),
                                textColor = (item["textColor"] as? Number)?.toInt() ?: 0xFFEAF2FA.toInt(),
                                logoPath = item["logoPath"] as? String,
                                title = item["title"] as? String ?: "Presentación",
                            )
                        }
                        val notes = call.argument<String>("notes").orEmpty()
                        val notesAfterClip = call.argument<Boolean>("notesAfterClip") ?: false
                        val showTitle = call.argument<Boolean>("showTitle") ?: true
                        val showTags = call.argument<Boolean>("showTags") ?: true
                        val drawingPauseSeconds = (call.argument<Number>("drawingPauseSeconds")?.toInt() ?: 3).coerceIn(1, 5)
                        val includeWatermark = call.argument<Boolean>("includeWatermark") ?: true
                        val notesTemplate = call.argument<String>("notesTemplate") ?: "tactical_board"
                        val notesBackgroundColor = call.argument<Number>("notesBackgroundColor")?.toInt() ?: 0xFF071426.toInt()
                        val notesAccentColor = call.argument<Number>("notesAccentColor")?.toInt() ?: 0xFF25C3E8.toInt()
                        val notesTextColor = call.argument<Number>("notesTextColor")?.toInt() ?: 0xFFEAF2FA.toInt()
                        val notesBackgroundImagePath = call.argument<String>("notesBackgroundImagePath")
                        val notesLogoPath = call.argument<String>("notesLogoPath")
                        val drawings = call.argument<List<Map<String, Any?>>>("drawings").orEmpty().mapNotNull drawingLoop@{ item ->
                            val atMs = (item["atMs"] as? Number)?.toLong() ?: return@drawingLoop null
                            val endMs = (item["endMs"] as? Number)?.toLong()
                            // Layer timing (spec section 4): `freeze` pauses on its frame for its own hold;
                            // `window` never pauses, its strokes follow their track inside [startMs, endMs).
                            val timing = item["timing"] as? Map<*, *>
                            val isWindow = timing?.get("mode") == "window"
                            val timingStart = (timing?.get("startMs") as? Number)?.toLong()?.coerceAtLeast(0L) ?: atMs.coerceAtLeast(0L)
                            val windowEnd = if (isWindow) {
                                (timing?.get("endMs") as? Number)?.toLong()?.takeIf { it > timingStart } ?: (timingStart + 2_500L)
                            } else null
                            val visibility = if (windowEnd != null) {
                                ClipEditExporter.Visibility("window", startMs = timingStart, endMs = windowEnd)
                            } else null
                            val strokes = (item["strokes"] as? List<*>).orEmpty().mapNotNull { stroke ->
                                val map = stroke as? Map<*, *> ?: return@mapNotNull null
                                TelestratorPayload.parseStroke(
                                    map, startMs = timingStart, visibility = visibility,
                                    layerId = item["id"] as? String,
                                    z = (item["z"] as? Number)?.toInt(),
                                    kind = item["kind"] as? String,
                                )
                            }
                            val timingHold = if (timing?.get("mode") == "freeze") (timing["freezeMs"] as? Number)?.toLong() else null
                            val holdMs = ((item["holdMs"] as? Number)?.toLong() ?: timingHold)
                                ?.takeIf { it > 0L }?.coerceIn(1_000L, 5_000L)
                            if (strokes.isEmpty()) null else ClipOverlayExporter.Drawing(
                                if (windowEnd != null) timingStart else atMs.coerceAtLeast(0L),
                                endMs, strokes, holdMs, windowEndMs = windowEnd,
                            )
                        }
                        if (input.isNullOrBlank() || output.isNullOrBlank()) {
                            completeFailure(IllegalArgumentException("Falta la ruta del vídeo de entrada o salida"), "invalid_arguments")
                        } else {
                            // Transformer runs asynchronously. Marshal the single completion back
                            // to Flutter's platform thread, and report setup exceptions instead of
                            // letting a release build leave the MethodChannel call unresolved.
                            ClipOverlayExporter.export(
                                appContext,
                                input,
                                output,
                                title,
                                tags,
                                introVideos,
                                introSlides,
                                notes,
                                notesAfterClip,
                                showTitle,
                                showTags,
                                drawings,
                                drawingPauseSeconds,
                                includeWatermark,
                                notesTemplate,
                                notesBackgroundColor,
                                notesAccentColor,
                                notesTextColor,
                                notesBackgroundImagePath,
                                notesLogoPath,
                                bitmaps = TelestratorPayload.parseBitmaps(call.argument<Any>("bitmaps")),
                                onSuccess = ::completeSuccess,
                                onFailure = { error -> completeFailure(error) },
                            )
                        }
                    } catch (error: Throwable) {
                        completeFailure(error)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AppDiagnostics.CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "info" -> result.success(AppDiagnostics.info(appContext))
                else -> result.notImplemented()
            }
        }
        // Coach (Viewer) background persistence: foreground service + WakeLock/WifiLock and the
        // battery-optimization exemption screen.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ViewerKeepAliveService.CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> result.success(
                    ViewerKeepAliveService.start(appContext, call.argument<String>("title"), call.argument<String>("text")),
                )
                "stop" -> {
                    ViewerKeepAliveService.stop(appContext)
                    result.success(null)
                }
                "isIgnoringBatteryOptimizations" -> result.success(ViewerKeepAliveService.isIgnoringBatteryOptimizations(appContext))
                "openBatterySettings" -> result.success(ViewerKeepAliveService.openBatterySettings(this))
                else -> result.notImplemented()
            }
        }
        // The native Viewer offers its QR scanner only on devices with a camera.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "instant_replay/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "hasCamera" -> result.success(packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY))
                else -> result.notImplemented()
            }
        }
    }
}

/**
 * Copies the web Viewer bundle (APK `assets/web_viewer/`, added by tool/build_apk.*) to
 * `<filesDir>/web_viewer/` so the Camera's HTTP server can serve it from plain files (SPEC §6).
 *
 * The copy is redone only when the APK changed since the last one (PackageInfo.lastUpdateTime,
 * stored in a marker file next to the bundle).
 */
private object WebBundle {
    const val CHANNEL = "instant_replay/web_bundle"
    const val TAG = "WebBundle"
    private const val ASSET_ROOT = "web_viewer"
    private const val MARKER = "web_viewer.stamp"

    /** Single thread: concurrent calls are serialized instead of copying twice. */
    val executor = Executors.newSingleThreadExecutor()

    /** Returns the absolute bundle directory, or null when the APK has no bundle. */
    fun extract(context: Context): String? {
        val assets = context.assets
        if (!hasAsset(assets, "$ASSET_ROOT/index.html")) {
            Log.i(TAG, "No web bundle in this APK (built without tool/build_apk)")
            return null
        }
        val target = File(context.filesDir, ASSET_ROOT)
        val marker = File(context.filesDir, MARKER)
        val stamp = apkStamp(context)
        if (target.isDirectory && File(target, "index.html").isFile &&
            marker.isFile && marker.readText() == stamp
        ) {
            return target.absolutePath
        }

        // Copy into a temporary directory, then swap, so a crash never leaves a half bundle.
        val tmp = File(context.filesDir, "$ASSET_ROOT.tmp")
        tmp.deleteRecursively()
        copyAssetDir(assets, ASSET_ROOT, tmp)
        marker.delete()
        target.deleteRecursively()
        if (!tmp.renameTo(target)) throw IOException("Cannot rename $tmp to $target")
        marker.writeText(stamp)
        Log.i(TAG, "Extracted web bundle to $target")
        return target.absolutePath
    }

    private fun apkStamp(context: Context): String {
        val pm = context.packageManager
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageInfo(context.packageName, android.content.pm.PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(context.packageName, 0)
        }
        return "${info.lastUpdateTime}"
    }

    private fun hasAsset(assets: AssetManager, path: String): Boolean =
        try {
            assets.open(path).close()
            true
        } catch (_: IOException) {
            false
        }

    /** Recursively copies an asset directory. `list()` returns no children for a file. */
    private fun copyAssetDir(assets: AssetManager, assetPath: String, dest: File) {
        dest.mkdirs()
        for (name in assets.list(assetPath).orEmpty()) {
            val child = "$assetPath/$name"
            val children = assets.list(child)
            if (children != null && children.isNotEmpty()) {
                copyAssetDir(assets, child, File(dest, name))
            } else {
                assets.open(child).use { input ->
                    File(dest, name).outputStream().use { output -> input.copyTo(output) }
                }
            }
        }
    }
}
