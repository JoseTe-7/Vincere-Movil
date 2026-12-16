package com.vincerehandball.mobile

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Path
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.media.MediaMetadataRetriever
import android.os.Handler
import android.util.Log
import android.os.Looper
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.CanvasOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

/** Burns clip metadata, optional notes slides and timed drawing freeze-frames into an MP4. */
@OptIn(UnstableApi::class)
object ClipOverlayExporter {
    data class Label(val name: String, val color: Int)
    /** [holdMs] overrides the global pause for this drawing (per-layer freeze duration). */
    data class Drawing(
        val atMs: Long,
        val endMs: Long?,
        val strokes: List<ClipEditExporter.Stroke>,
        val holdMs: Long? = null,
        /** Non-null for a `window` layer: shown over [atMs, windowEndMs), never pauses the video. */
        val windowEndMs: Long? = null,
    )
    data class IntroSlide(
        val path: String,
        val isVideo: Boolean,
        val template: String,
        val backgroundColor: Int,
        val accentColor: Int,
        val textColor: Int,
        val logoPath: String?,
        val title: String,
    )

    fun export(
        context: Context,
        input: String,
        output: String,
        title: String,
        tags: List<Label>,
        introVideos: List<String>,
        introSlides: List<IntroSlide>,
        notes: String,
        notesAfterClip: Boolean,
        showTitle: Boolean,
        showTags: Boolean,
        drawings: List<Drawing>,
        drawingPauseSeconds: Int,
        includeWatermark: Boolean,
        notesTemplate: String,
        notesBackgroundColor: Int,
        notesAccentColor: Int,
        notesTextColor: Int,
        notesBackgroundImagePath: String?,
        notesLogoPath: String?,
        bitmaps: List<ClipEditExporter.BitmapLayer> = emptyList(),
        onSuccess: (String) -> Unit,
        onFailure: (Throwable) -> Unit,
    ) {
        val inputFile = File(input)
        if (!inputFile.isFile || inputFile.length() <= 0L) {
            onFailure(IOException("El vídeo de origen no existe o está vacío"))
            return
        }
        File(output).parentFile?.mkdirs()
        File(output).delete()

        var noteSlideFile: File? = null
        val drawingSlideFiles = mutableListOf<File>()
        // Intermediate PNGs go to cacheDir (not next to the output); cleaned in cleanupGeneratedFiles.
        val tempBase = File(File(context.cacheDir, "clip_export").apply { mkdirs() }, "${System.nanoTime()}_${File(output).name}").path
        // PNG decoding (watermark, bitmap layers) happens on the worker thread below.
        var watermarkHolder: Bitmap? = null
        var loadedHolder: List<ClipEditExporter.LoadedBitmap> = emptyList()
        val uniqueTags = tags.distinctBy { it.name.trim().lowercase(java.util.Locale.ROOT) }
        val overlays = mutableListOf<ClipTextOverlay>()
        val editOverlays = mutableListOf<ClipEditExporter.EditOverlay>()
        val customLogoBitmaps = mutableListOf<Bitmap>()
        val diagnostics = ExportEncoders.Diagnostics()
        val completed = AtomicBoolean(false)
        val transformerRef = AtomicReference<Transformer?>(null)
        fun cleanupGeneratedFiles() {
            noteSlideFile?.delete()
            drawingSlideFiles.forEach { it.delete() }
        }
        fun finish(error: Throwable?) {
            if (!completed.compareAndSet(false, true)) return
            transformerRef.set(null)
            try {
                overlays.forEach { it.release() }
                editOverlays.forEach { it.release() }
                customLogoBitmaps.forEach { if (!it.isRecycled) it.recycle() }
                watermarkHolder?.recycle()
                ClipEditExporter.BitmapLayers.recycle(loadedHolder)
            } catch (releaseError: Throwable) {
                if (error == null) {
                    File(output).delete()
                    cleanupGeneratedFiles()
                    onFailure(IOException("No se pudo liberar la superposición: ${releaseError.message}", releaseError))
                    return
                }
            }
            cleanupGeneratedFiles()
            if (error != null) {
                File(output).delete()
                onFailure(error)
            } else if (!File(output).isFile || File(output).length() <= 0L) {
                onFailure(IOException("La exportación no ha generado un vídeo válido"))
            } else {
                onSuccess(output)
            }
        }

        // Preparing slides and freeze-frame stills (getFrameAtTime + PNG encoding) is slow, so it runs
        // off the platform thread; the Transformer itself is built and started back on the main looper.
        val sequenceBuilders = mutableListOf<() -> EditedMediaItem>()
        val main = Handler(Looper.getMainLooper())
        Thread {
        try {
            val watermark = if (includeWatermark) {
                loadWatermark(context)
                    ?: throw IOException("No se pudo cargar el logo oficial de VincereHandball")
            } else null
            watermarkHolder = watermark
            val loadedBitmaps = ClipEditExporter.BitmapLayers.load(bitmaps)
            loadedHolder = loadedBitmaps
            var overlay = ClipTextOverlay(title, uniqueTags, showTitle, showTags, includeWatermark, watermark)
            overlays += overlay
            // `window` layers are drawn over the moving video with their visibility range and motion
            // track (same renderer and rule as the clip editor); only `freeze` layers pause it.
            val windowStrokes = drawings.filter { it.windowEndMs != null }.flatMap { it.strokes }
            // Bitmap layers: `freeze` ones are painted on the held still; every other one (window or no
            // visibility) rides the moving video through the same overlay as window strokes.
            val freezeBitmaps = loadedBitmaps.filter { it.layer.visibility?.kind == "freeze" }
            val videoBitmaps = loadedBitmaps - freezeBitmaps.toSet()
            val textEffects = includeWatermark || showTitle || (showTags && tags.isNotEmpty())
            fun clipEffectsAt(sourceStartMs: Long): Effects {
                val video = mutableListOf<androidx.media3.common.Effect>()
                if (textEffects) video += OverlayEffect(listOf(overlay))
                if (windowStrokes.isNotEmpty() || videoBitmaps.isNotEmpty()) {
                    val windowOverlay = ClipEditExporter.EditOverlay("", emptyList(), windowStrokes, null, sourceStartMs, 1f, videoBitmaps)
                    editOverlays += windowOverlay
                    video += OverlayEffect(listOf(windowOverlay))
                }
                return Effects(emptyList(), video)
            }
            fun clipSegment(startMs: Long?, endMs: Long?): EditedMediaItem {
                val mediaBuilder = MediaItem.Builder().setUri(inputFile.toURI().toString())
                if (startMs != null && endMs != null) {
                    if (endMs <= startMs) throw IOException("Un segmento de dibujo tiene duración cero")
                    mediaBuilder.setClippingConfiguration(
                        MediaItem.ClippingConfiguration.Builder()
                            .setStartPositionMs(startMs)
                            .setEndPositionMs(endMs)
                            .build(),
                    )
                }
                return EditedMediaItem.Builder(mediaBuilder.build()).setEffects(clipEffectsAt(startMs ?: 0L)).build()
            }

            for (path in introVideos) {
                val intro = File(path)
                if (!intro.isFile || intro.length() <= 0L) throw IOException("No se encuentra un vídeo de intro: $path")
                sequenceBuilders += {
                    val introEffects = if (includeWatermark && watermark != null) {
                        val introOverlay = ClipTextOverlay("", emptyList(), false, false, true, watermark)
                        overlays += introOverlay
                        Effects(emptyList(), listOf(OverlayEffect(listOf(introOverlay))))
                    } else Effects(emptyList(), emptyList())
                    EditedMediaItem.Builder(MediaItem.fromUri(intro.toURI().toString()))
                        .setEffects(introEffects)
                        .build()
                }
            }
            introSlides.forEachIndexed { index, slide ->
                val slideFile = File(slide.path)
                if (!slideFile.isFile || slideFile.length() <= 0L) {
                    throw IOException("No se encuentra el contenido de intro: ${slide.path}")
                }
                if (slide.isVideo) {
                    val customLogo = slide.logoPath?.takeIf { File(it).isFile }?.let { decodeSampledBitmap(it, 256, 256) }
                    if (customLogo != null) customLogoBitmaps += customLogo
                    sequenceBuilders += {
                        val introOverlay = ClipTextOverlay(
                            slide.title,
                            emptyList(),
                            slide.title.isNotBlank(),
                            false,
                            includeWatermark,
                            watermark,
                            customLogo,
                        )
                        overlays += introOverlay
                        val introEffects = Effects(emptyList(), listOf(OverlayEffect(listOf(introOverlay))))
                        EditedMediaItem.Builder(MediaItem.fromUri(slideFile.toURI().toString()))
                            .setEffects(introEffects)
                            .build()
                    }
                } else {
                    val still = createIntroSlide(inputFile, tempBase, index, slide, includeWatermark, watermark)
                    drawingSlideFiles += still
                    val stillMedia = MediaItem.Builder()
                        .setUri(still.toURI().toString())
                        .setImageDurationMs(5_000)
                        .build()
                    sequenceBuilders += { EditedMediaItem.Builder(stillMedia).setFrameRate(30).build() }
                }
            }

            val hasNotes = notes.isNotBlank()
            if (hasNotes) {
                noteSlideFile = createNotesSlide(
                    inputFile, tempBase, title, notes, notesTemplate, notesBackgroundColor,
                    notesAccentColor, notesTextColor, notesBackgroundImagePath, notesLogoPath,
                    includeWatermark, watermark,
                )
                val noteMedia = MediaItem.Builder()
                    .setUri(noteSlideFile!!.toURI().toString())
                    .setImageDurationMs(5_000)
                    .build()
                val noteItem = EditedMediaItem.Builder(noteMedia).setFrameRate(30).build()
                if (!notesAfterClip) sequenceBuilders += { noteItem }
            }

            // A freeze-only bitmap layer (text with no stroke drawing at its instant) still pauses the video.
            val strokeDrawings = drawings.filter { it.strokes.isNotEmpty() && it.windowEndMs == null }
            val bitmapOnlyFreezes = freezeBitmaps
                .mapNotNull { it.layer.visibility?.atMs }
                .distinct()
                .filter { at -> strokeDrawings.none { it.atMs == at } }
                .map { Drawing(it, null, emptyList()) }
            val orderedDrawings = (strokeDrawings + bitmapOnlyFreezes).sortedBy { it.atMs }
            if (orderedDrawings.isEmpty()) {
                sequenceBuilders += { clipSegment(null, null) }
            } else {
                val retriever = MediaMetadataRetriever()
                val durationMs: Long
                try {
                    retriever.setDataSource(inputFile.absolutePath)
                    durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                        ?.toLongOrNull()?.takeIf { it > 0L }
                        ?: throw IOException("No se pudo determinar la duración del vídeo para insertar los dibujos")
                } finally {
                    retriever.release()
                }
                var cursorMs = 0L
                val pauseMs = drawingPauseSeconds.coerceIn(1, 5) * 1_000L
                orderedDrawings.forEachIndexed { index, drawing ->
                    val atMs = drawing.atMs.coerceIn(0L, (durationMs - 1L).coerceAtLeast(0L))
                    if (atMs > cursorMs) {
                        val from = cursorMs
                        sequenceBuilders += { clipSegment(from, atMs) }
                    }
                    val still = createDrawingFreezeFrame(
                        inputFile,
                        tempBase,
                        index,
                        atMs,
                        // Window layers active at this instant stay visible during the hold.
                        ClipEditExporter.orderByZ(drawing.strokes + ClipEditExporter.heldStrokes(windowStrokes, atMs)),
                        loadedBitmaps,
                        drawing.atMs,
                        title,
                        uniqueTags,
                        showTitle,
                        showTags,
                        includeWatermark,
                        watermark,
                    )
                    drawingSlideFiles += still
                    val stillMedia = MediaItem.Builder()
                        .setUri(still.toURI().toString())
                        .setImageDurationMs(drawing.holdMs ?: pauseMs)
                        .build()
                    sequenceBuilders += { EditedMediaItem.Builder(stillMedia).setFrameRate(30).build() }
                    // Replace the selected source frame rather than inserting a still before it.
                    // endMs comes from the frame timeline. For older sidecars, starting 1 ms
                    // after atMs excludes the selected sample without assuming a nominal FPS.
                    val frameEndMs = drawing.endMs
                        ?.takeIf { it > atMs }
                        ?.coerceAtMost(durationMs)
                        ?: (atMs + 1L).coerceAtMost(durationMs)
                    cursorMs = maxOf(cursorMs, frameEndMs)
                }
                if (cursorMs < durationMs) {
                    val tailFrom = cursorMs
                    sequenceBuilders += { clipSegment(tailFrom, durationMs) }
                }
            }

            if (hasNotes && notesAfterClip) {
                val noteFile = noteSlideFile
                    ?: throw IOException("No se ha podido crear la diapositiva de notas")
                val noteMedia = MediaItem.Builder()
                    .setUri(noteFile.toURI().toString())
                    .setImageDurationMs(5_000)
                    .build()
                sequenceBuilders += { EditedMediaItem.Builder(noteMedia).setFrameRate(30).build() }
            }

            // Build once here so invalid segments still fail off the main thread, as before.
            val sourceSize = StillFrames.readOrientedSize(inputFile.absolutePath)
            val firstItems = sequenceBuilders.map { it() }
            if (firstItems.isEmpty()) throw IOException("No hay segmentos que exportar")

            fun startAttempt(items: List<EditedMediaItem>, attempt: Int) {
                val builder = Transformer.Builder(context.applicationContext)
                    .setVideoMimeType(MimeTypes.VIDEO_H264)
                    .setAudioMimeType(MimeTypes.AUDIO_AAC)
                    .addListener(object : Transformer.Listener {
                        override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                            finish(null)
                        }

                        override fun onError(
                            composition: Composition,
                            exportResult: ExportResult,
                            exportException: ExportException,
                        ) {
                            val next = ExportEncoders.nextAttempt(attempt, exportException)
                            if (next == null) {
                                Log.e("ClipOverlayExporter", "Exportación fallida tras ${attempt + 1} intento(s): ${ExportEncoders.describe(exportException, ExportEncoders.configFor(attempt), diagnostics)}", exportException)
                                finish(ExportEncoders.finalError("No se pudieron renderizar las herramientas de exportación", exportException, attempt + 1))
                                return
                            }
                            Log.w("ClipOverlayExporter", "Fallo en el intento $attempt, reintentando con el $next: ${ExportEncoders.describe(exportException, ExportEncoders.configFor(attempt), diagnostics)}", exportException)
                            if (completed.get()) return
                            try {
                                // Release the failed attempt's single-use GL overlays and partial MP4;
                                // generated slides/stills stay until finish() cleans them.
                                transformerRef.set(null)
                                File(output).delete()
                                overlays.forEach { try { it.release() } catch (_: Throwable) {} }
                                editOverlays.forEach { try { it.release() } catch (_: Throwable) {} }
                                overlays.clear()
                                editOverlays.clear()
                                overlay = ClipTextOverlay(title, uniqueTags, showTitle, showTags, includeWatermark, watermark)
                                overlays += overlay
                                startAttempt(sequenceBuilders.map { ExportEncoders.applyAudioPolicy(it(), next) }, next)
                            } catch (retryError: Throwable) {
                                Log.e("ClipOverlayExporter", "No se pudo reintentar la exportación", retryError)
                                finish(retryError)
                            }
                        }
                    })
                val transformer = ExportEncoders.configure(builder, context, attempt, diagnostics).build()
                transformerRef.set(transformer)
                val capEffects = ExportEncoders.compositionEffects(attempt, sourceSize?.first ?: 0, sourceSize?.second ?: 0)
                if (items.size == 1 && capEffects == null) {
                    transformer.start(items.single(), output)
                } else {
                    val sequence = if (ExportEncoders.configFor(attempt).removeAudio) EditedMediaItemSequence.Builder().addItems(items).build() else EditedMediaItemSequence.withAudioAndVideoFrom(items)
                    val composition = Composition.Builder(listOf(sequence))
                        .setTransmuxVideo(false)
                        .apply { capEffects?.let { setEffects(it) } }
                        .build()
                    transformer.start(composition, output)
                }
            }

            main.post {
                try {
                    startAttempt(firstItems, 0)
                } catch (error: Throwable) {
                    cleanupGeneratedFiles()
                    finish(error)
                }
            }
        } catch (error: Throwable) {
            main.post {
                cleanupGeneratedFiles()
                finish(error)
            }
        }
        }.start()
    }

    /** Creates a still of the marked frame with the coach's normalized strokes burned into it. */
    private fun createDrawingFreezeFrame(
        input: File,
        output: String,
        index: Int,
        atMs: Long,
        strokes: List<ClipEditExporter.Stroke>,
        bitmaps: List<ClipEditExporter.LoadedBitmap>,
        drawingAtMs: Long,
        title: String,
        tags: List<Label>,
        showTitle: Boolean,
        showTags: Boolean,
        includeWatermark: Boolean,
        watermark: Bitmap?,
    ): File {
        val retriever = MediaMetadataRetriever()
        var sourceFrame: Bitmap? = null
        var annotatedFrame: Bitmap? = null
        try {
            retriever.setDataSource(input.absolutePath)
            val durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 1L
            sourceFrame = retriever.getFrameAtTime(
                atMs.coerceAtMost((durationMs - 1).coerceAtLeast(0L)) * 1_000L,
                MediaMetadataRetriever.OPTION_CLOSEST,
            ) ?: throw IOException("No se pudo capturar el fotograma del dibujo ${index + 1}")
            val rotation = StillFrames.readRotation(retriever)
            val source = sourceFrame ?: throw IOException("No se pudo preparar el fotograma ${index + 1}")

            // Same shared preparation as ClipEditExporter freeze stills: upright (rotated once by the
            // metadata) and even-sized. Only the oriented copy and the raw frame coexist, briefly.
            val target = StillFrames.orient(source, rotation)
            annotatedFrame = target
            source.recycle()
            sourceFrame = null

            val canvas = Canvas(target)
            val baseWidth = (minOf(target.width, target.height) * 0.012f).coerceIn(3f, 12f)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
                this.strokeWidth = baseWidth
            }
            ClipEditExporter.BitmapLayers.paintWithStrokes(
                canvas, bitmaps, strokes, target.width.toFloat(), target.height.toFloat(), drawingAtMs, true,
            ) { _, stroke ->
                // Same width/opacity mapping as ClipEditExporter.EditOverlay.
                val strokeWidth = if (stroke.width == null) baseWidth else (baseWidth * stroke.width / 5f).coerceIn(2f, 36f)
                paint.strokeWidth = strokeWidth
                val alpha = (Color.alpha(stroke.color) * stroke.opacity.coerceIn(0f, 1f)).toInt().coerceIn(0, 255)
                paint.color = Color.argb(alpha, Color.red(stroke.color), Color.green(stroke.color), Color.blue(stroke.color))
                if (stroke.points.size == 1) {
                    val point = stroke.points.single()
                    canvas.drawCircle(point.x * target.width, point.y * target.height, strokeWidth / 2f, paint)
                } else {
                    val path = Path().apply {
                        moveTo(stroke.points.first().x * target.width, stroke.points.first().y * target.height)
                        stroke.points.drop(1).forEach { lineTo(it.x * target.width, it.y * target.height) }
                    }
                    canvas.drawPath(path, paint)
                }
            }

            // Keep the selected title and labels visible while the video is frozen on the drawing.
            val scale = (target.width / 1280f).coerceAtLeast(0.55f)
            val margin = 28f * scale
            val top = 24f * scale
            val barHeight = 50f * scale
            val pad = 18f * scale
            val radius = 12f * scale
            val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = 25f * scale
                typeface = Typeface.create("sans-serif", Typeface.BOLD)
            }
            val background = Paint(Paint.ANTI_ALIAS_FLAG)
            if (showTags) {
                var left = margin
                val maxLeft = target.width * 0.58f
                for (tag in tags) {
                    val maxTextWidth = maxLeft - left - pad * 2
                    if (maxTextWidth <= 0f) break
                    var label = tag.name
                    while (label.isNotEmpty() && text.measureText(label) > maxTextWidth) label = label.dropLast(1)
                    if (label.isBlank()) continue
                    val width = text.measureText(label) + pad * 2
                    background.color = (tag.color and 0x00FFFFFF) or 0xD9000000.toInt()
                    canvas.drawRoundRect(RectF(left, top, left + width, top + barHeight), radius, radius, background)
                    text.color = if (Color.luminance(tag.color) > 0.48f) Color.BLACK else Color.WHITE
                    val baseline = top + (barHeight - (text.ascent() + text.descent())) / 2f
                    canvas.drawText(label, left + pad, baseline, text)
                    left += width + 10f * scale
                }
            }
            // drawWatermark already renders the clip title next to the official logo. Do not
            // paint the title a second time here; labels remain painted once on the freeze frame.
            if (includeWatermark && watermark != null) {
                drawWatermark(canvas, watermark, target.width, target.height, title, showTitle)
            } else if (showTitle && title.isNotBlank()) {
                val maxTextWidth = target.width * 0.38f - margin - pad * 2
                var label = title
                while (label.isNotEmpty() && text.measureText(label) > maxTextWidth) label = label.dropLast(1)
                if (label.isNotBlank()) {
                    val width = text.measureText(label) + pad * 2
                    val right = target.width - margin
                    background.color = 0xE6071426.toInt()
                    canvas.drawRoundRect(RectF(right - width, top, right, top + barHeight), radius, radius, background)
                    text.color = Color.WHITE
                    val baseline = top + (barHeight - (text.ascent() + text.descent())) / 2f
                    canvas.drawText(label, right - width + pad, baseline, text)
                }
            }

            val file = File("$output.drawing_$index.png")
            file.parentFile?.mkdirs()
            FileOutputStream(file).use { stream ->
                if (!target.compress(Bitmap.CompressFormat.PNG, 100, stream)) {
                    throw IOException("No se pudo guardar el fotograma con el dibujo ${index + 1}")
                }
            }
            return file
        } finally {
            retriever.release()
            sourceFrame?.let { if (!it.isRecycled) it.recycle() }
            annotatedFrame?.let { if (!it.isRecycled) it.recycle() }
        }
    }

    private fun createIntroSlide(
        input: File,
        output: String,
        index: Int,
        slide: IntroSlide,
        includeWatermark: Boolean,
        watermark: Bitmap?,
    ): File {
        val retriever = MediaMetadataRetriever()
        var width = 1280
        var height = 720
        try {
            retriever.setDataSource(input.absolutePath)
            val sourceWidth = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull()
            val sourceHeight = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull()
            val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            if (sourceWidth != null && sourceHeight != null && sourceWidth > 0 && sourceHeight > 0) {
                val orientedWidth = if (rotation == 90 || rotation == 270) sourceHeight else sourceWidth
                val orientedHeight = if (rotation == 90 || rotation == 270) sourceWidth else sourceHeight
                val scale = 1280f / maxOf(orientedWidth, orientedHeight).toFloat()
                width = evenDimension((orientedWidth * scale).toInt())
                height = evenDimension((orientedHeight * scale).toInt())
            }
        } finally {
            retriever.release()
        }
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            val canvas = Canvas(bitmap)
            val scale = width / 1280f
            val sourceImage = decodeSampledBitmap(slide.path, width, height)
            if (sourceImage != null) {
                try {
                    drawCover(canvas, sourceImage, width, height)
                    canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), Paint().apply { color = 0x99071426.toInt() })
                } finally {
                    sourceImage.recycle()
                }
            } else {
                val background = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = slide.backgroundColor
                    shader = if (slide.template == "sports_card") LinearGradient(
                        0f, 0f, width.toFloat(), height.toFloat(),
                        intArrayOf(slide.backgroundColor, slide.accentColor, slide.backgroundColor), null, Shader.TileMode.CLAMP,
                    ) else null
                }
                canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), background)
            }
            if (slide.template == "tactical_board") {
                val line = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = 0x66FFFFFF
                    style = Paint.Style.STROKE
                    strokeWidth = 2f * scale
                }
                val court = RectF(width * .12f, height * .12f, width * .88f, height * .88f)
                canvas.drawRoundRect(court, 8f * scale, 8f * scale, line)
                canvas.drawLine(width / 2f, court.top, width / 2f, court.bottom, line)
                canvas.drawCircle(width / 2f, height / 2f, height * .18f, line)
            }
            val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = slide.textColor
                textSize = 58f * scale
                typeface = Typeface.create("sans-serif", Typeface.BOLD)
                textAlign = Paint.Align.CENTER
            }
            val title = slide.title.ifBlank { "Presentación" }
            val titleWidth = (width * .72f).toInt()
            val layout = StaticLayout.Builder.obtain(title, 0, title.length, TextPaint(titlePaint), titleWidth)
                .setAlignment(Layout.Alignment.ALIGN_CENTER)
                .setIncludePad(false)
                .setMaxLines(2)
                .setEllipsize(android.text.TextUtils.TruncateAt.END)
                .build()
            val titleTop = (height - layout.height) / 2f
            val titleBox = RectF(width * .12f, titleTop - 48f * scale, width * .88f, titleTop + layout.height + 48f * scale)
            canvas.drawRoundRect(
                titleBox,
                24f * scale, 24f * scale, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xB8071426.toInt() },
            )
            if (slide.template == "scoreboard_tv") {
                canvas.drawRoundRect(
                    RectF(titleBox.left + 14f * scale, titleBox.top + 14f * scale, titleBox.left + 24f * scale, titleBox.bottom - 14f * scale),
                    5f * scale, 5f * scale, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = slide.accentColor },
                )
            }
            canvas.save()
            canvas.translate(width / 2f, titleTop)
            layout.draw(canvas)
            canvas.restore()
            if (slide.logoPath != null && File(slide.logoPath).isFile) {
                decodeSampledBitmap(slide.logoPath, 256, 256)?.let { logo ->
                    val logoSize = 92f * scale
                    try {
                        canvas.drawBitmap(logo, null, RectF(42f * scale, height - logoSize - 42f * scale, 42f * scale + logoSize, height - 42f * scale), Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
                    } finally {
                        logo.recycle()
                    }
                }
            }
            if (includeWatermark && watermark != null) drawWatermark(canvas, watermark, width, height, slide.title, true)
            val file = File("$output.intro_$index.png")
            file.parentFile?.mkdirs()
            FileOutputStream(file).use { stream ->
                if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)) throw IOException("No se pudo guardar la diapositiva de intro")
            }
            return file
        } finally {
            if (!bitmap.isRecycled) bitmap.recycle()
        }
    }

    private fun loadWatermark(context: Context): Bitmap? = try {
        context.assets.open("flutter_assets/assets/branding/vincere_mark.png").use { BitmapFactory.decodeStream(it) }
    } catch (_: Throwable) {
        null
    }

    private fun drawWatermark(canvas: Canvas, logo: Bitmap, width: Int, height: Int, title: String, showTitle: Boolean) {
        val scale = (width / 1280f).coerceAtLeast(0.55f)
        val margin = 28f * scale
        val top = 24f * scale
        val boxHeight = 50f * scale
        val logoSize = minOf(boxHeight * 1.08f, width * 0.075f)
        val left = width - margin - logoSize
        if (showTitle && title.isNotBlank()) {
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textSize = 25f * scale
                typeface = Typeface.create("sans-serif", Typeface.BOLD)
            }
            val pad = 18f * scale
            val right = left - 10f * scale
            val maxWidth = (width * 0.38f - margin - pad * 2).coerceAtMost(right - margin)
            var value = title
            while (value.isNotEmpty() && paint.measureText(value) > maxWidth) value = value.dropLast(1)
            if (value.isNotBlank()) {
                val textWidth = paint.measureText(value)
                val boxWidth = textWidth + pad * 2
                val rect = RectF(right - boxWidth, top, right, top + boxHeight)
                canvas.drawRoundRect(rect, 12f * scale, 12f * scale, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xE6071426.toInt() })
                val baseline = top + (boxHeight - (paint.ascent() + paint.descent())) / 2f
                canvas.drawText(value, rect.left + pad, baseline, paint)
            }
        }
        val targetTop = top - (logoSize - boxHeight) / 2f
        canvas.drawBitmap(logo, null, RectF(left, targetTop, left + logoSize, targetTop + logoSize), Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
    }

    /** Decodes large user-selected backgrounds/logos close to their rendered dimensions. */
    private fun decodeSampledBitmap(path: String, maxWidth: Int, maxHeight: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (bounds.outWidth / sample > maxWidth.coerceAtLeast(1) * 2 ||
            bounds.outHeight / sample > maxHeight.coerceAtLeast(1) * 2
        ) {
            sample *= 2
        }
        return BitmapFactory.decodeFile(
            path,
            BitmapFactory.Options().apply {
                inSampleSize = sample
                inPreferredConfig = Bitmap.Config.ARGB_8888
            },
        )
    }

    private fun drawCover(canvas: Canvas, bitmap: Bitmap, width: Int, height: Int) {
        val scale = maxOf(width.toFloat() / bitmap.width, height.toFloat() / bitmap.height)
        val scaledWidth = bitmap.width * scale
        val scaledHeight = bitmap.height * scale
        val destination = RectF(
            (width - scaledWidth) / 2f,
            (height - scaledHeight) / 2f,
            (width + scaledWidth) / 2f,
            (height + scaledHeight) / 2f,
        )
        canvas.drawBitmap(bitmap, null, destination, Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
    }

    private fun evenDimension(value: Int): Int {
        val safe = value.coerceAtLeast(2)
        return if (safe % 2 == 0) safe else safe - 1
    }

    /** Creates a brand-consistent slide matching the source video's orientation. */
    private fun createNotesSlide(
        input: File,
        output: String,
        title: String,
        notes: String,
        template: String,
        backgroundColor: Int,
        accentColor: Int,
        textColor: Int,
        backgroundImagePath: String?,
        logoPath: String?,
        includeWatermark: Boolean,
        watermark: Bitmap?,
    ): File {
        val retriever = MediaMetadataRetriever()
        var width = 1280
        var height = 720
        try {
            retriever.setDataSource(input.absolutePath)
            val sourceWidth = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull()
            val sourceHeight = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull()
            val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            if (sourceWidth != null && sourceHeight != null && sourceWidth > 0 && sourceHeight > 0) {
                val orientedWidth = if (rotation == 90 || rotation == 270) sourceHeight else sourceWidth
                val orientedHeight = if (rotation == 90 || rotation == 270) sourceWidth else sourceHeight
                val scale = 1280f / maxOf(orientedWidth, orientedHeight).toFloat()
                width = evenDimension((orientedWidth * scale).toInt())
                height = evenDimension((orientedHeight * scale).toInt())
            }
        } finally {
            retriever.release()
        }

        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        try {
            val scale = width / 1280f
            val customBackground = backgroundImagePath?.let { path ->
                if (File(path).isFile) decodeSampledBitmap(path, width, height) else null
            }
            if (customBackground != null) {
                try {
                    drawCover(canvas, customBackground, width, height)
                    canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), Paint().apply { color = 0x99000000.toInt() })
                } finally {
                    customBackground.recycle()
                }
            } else {
                val bg = backgroundColor
                val background = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    shader = when (template) {
                        "minimal_dark", "scoreboard_tv" -> null
                        "sports_card" -> LinearGradient(
                            0f, 0f, width.toFloat(), height.toFloat(),
                            intArrayOf(bg, accentColor, bg), null, Shader.TileMode.CLAMP,
                        )
                        else -> LinearGradient(
                            0f, 0f, width.toFloat(), height.toFloat(),
                            intArrayOf(bg, 0xFF10253D.toInt(), 0xFF07111E.toInt()), null, Shader.TileMode.CLAMP,
                        )
                    }
                    color = bg
                }
                canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), background)
            }

            val compactTemplate = template == "minimal_dark" || template == "scoreboard_tv"
            val margin = if (compactTemplate) 42f * scale else 68f * scale
            val card = RectF(margin, margin, width - margin, height - margin)
            if (!compactTemplate) {
                val cardPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xD9071426.toInt() }
                canvas.drawRoundRect(card, 28f * scale, 28f * scale, cardPaint)
                val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.STROKE
                    strokeWidth = 2f * scale
                    color = (accentColor and 0x00FFFFFF) or 0x88000000.toInt()
                }
                canvas.drawRoundRect(card, 28f * scale, 28f * scale, borderPaint)
                val accentPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accentColor }
                canvas.drawRoundRect(RectF(card.left, card.top, card.left + 8f * scale, card.bottom), 4f * scale, 4f * scale, accentPaint)
            }
            if (template == "tactical_board") {
                val line = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = 0x557CE5B4
                    style = Paint.Style.STROKE
                    strokeWidth = 2f * scale
                }
                val court = RectF(width * .12f, height * .12f, width * .88f, height * .88f)
                canvas.drawRoundRect(court, 8f * scale, 8f * scale, line)
                canvas.drawLine(width / 2f, court.top, width / 2f, court.bottom, line)
                canvas.drawCircle(width / 2f, height / 2f, height * .18f, line)
            }

            val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = 0xFF8EDCFF.toInt()
                textSize = 22f * scale
                typeface = Typeface.create("sans-serif", Typeface.BOLD)
            }
            val headerText = "VINCERE HANDBALL  /  NOTAS DEL ENTRENAMIENTO"
            if (template == "scoreboard_tv") {
                // Broadcast-style strip: accent block with its label + the header on a dark bar.
                val bar = RectF(card.left, card.top, card.right, card.top + 76f * scale)
                canvas.drawRoundRect(bar, 14f * scale, 14f * scale, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xF0071426.toInt() })
                val block = RectF(bar.left, bar.top, bar.left + 230f * scale, bar.bottom)
                canvas.drawRoundRect(block, 14f * scale, 14f * scale, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accentColor })
                val accentLuma = (0.299f * Color.red(accentColor) + 0.587f * Color.green(accentColor) + 0.114f * Color.blue(accentColor)) / 255f
                val blockPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (accentLuma > 0.6f) Color.BLACK else Color.WHITE
                    textSize = 24f * scale
                    typeface = Typeface.create("sans-serif", Typeface.BOLD)
                    textAlign = Paint.Align.CENTER
                }
                val blockBaseline = bar.centerY() - (blockPaint.ascent() + blockPaint.descent()) / 2f
                canvas.drawText("ANÁLISIS", block.centerX(), blockBaseline, blockPaint)
                val headerBaseline = bar.centerY() - (labelPaint.ascent() + labelPaint.descent()) / 2f
                canvas.drawText(headerText, block.right + 24f * scale, headerBaseline, labelPaint)
            } else {
                canvas.drawText(headerText, card.left + 48f * scale, card.top + 68f * scale, labelPaint)
            }

            val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textColor
                textSize = 44f * scale
                typeface = Typeface.create("sans-serif", Typeface.BOLD)
            }
            val safeTitle = title.ifBlank { "Análisis del clip" }
            val titleLayout = StaticLayout.Builder.obtain(safeTitle, 0, safeTitle.length, TextPaint(titlePaint), (card.width() - 112f * scale).toInt())
                .setAlignment(Layout.Alignment.ALIGN_CENTER)
                .setIncludePad(false)
                .setMaxLines(2)
                .setEllipsize(android.text.TextUtils.TruncateAt.END)
                .build()
            canvas.save()
            canvas.translate(card.left + 56f * scale, card.top + 118f * scale)
            titleLayout.draw(canvas)
            canvas.restore()

            val separatorPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accentColor }
            val separatorY = card.top + 250f * scale
            canvas.drawRoundRect(RectF(card.left + 88f * scale, separatorY, card.right - 88f * scale, separatorY + 2f * scale), 1f, 1f, separatorPaint)

            val notesPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textColor
                textSize = 28f * scale
                typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            }
            val notesLayout = StaticLayout.Builder.obtain(notes.trim(), 0, notes.trim().length, notesPaint, (card.width() - 150f * scale).toInt())
                .setAlignment(Layout.Alignment.ALIGN_CENTER)
                .setLineSpacing(6f * scale, 1f)
                .setIncludePad(false)
                .setMaxLines(5)
                .setEllipsize(android.text.TextUtils.TruncateAt.END)
                .build()
            val contentTop = separatorY + 28f * scale
            val contentBottom = card.bottom - 74f * scale
            val notesTop = contentTop + ((contentBottom - contentTop - notesLayout.height).coerceAtLeast(0f) / 2f)
            canvas.save()
            canvas.translate(card.left + 75f * scale, notesTop)
            notesLayout.draw(canvas)
            canvas.restore()

            val footerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = 0xFF8BA4BE.toInt()
                textSize = 18f * scale
                typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            }
            val footer = "VINCEREHANDBALL"
            canvas.drawText(footer, (width - footerPaint.measureText(footer)) / 2f, card.bottom - 40f * scale, footerPaint)
            logoPath?.takeIf { File(it).isFile }?.let { path ->
                decodeSampledBitmap(path, 256, 256)?.let { logo ->
                    val maxSide = 76f * scale
                    val target = RectF(card.right - maxSide - 24f * scale, card.top + 18f * scale, card.right - 24f * scale, card.top + 18f * scale + maxSide)
                    try {
                        canvas.drawBitmap(logo, null, target, Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
                    } finally {
                        logo.recycle()
                    }
                }
            }
            if (includeWatermark && watermark != null) drawWatermark(canvas, watermark, width, height, "", false)

            val file = File("$output.notes.png")
            file.parentFile?.mkdirs()
            FileOutputStream(file).use { stream ->
                if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)) throw IOException("No se pudo guardar la diapositiva de notas")
            }
            return file
        } finally {
            if (!bitmap.isRecycled) bitmap.recycle()
        }
    }

    private class ClipTextOverlay(
        private val title: String,
        private val tags: List<Label>,
        private val showTitle: Boolean,
        private val showTags: Boolean,
        private val includeWatermark: Boolean,
        private val watermark: Bitmap?,
        private val customLogo: Bitmap? = null,
    ) : CanvasOverlay(true) {
        private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            textAlign = Paint.Align.LEFT
        }
        private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val logoPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        private val logoBackdropPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x99071426.toInt() }
        // Reused every frame: onDraw must not allocate.
        private val rect = RectF()

        override fun onDraw(canvas: Canvas, presentationTimeUs: Long) {
            canvas.drawColor(Color.TRANSPARENT, android.graphics.PorterDuff.Mode.CLEAR)
            val scale = (canvas.width / 1280f).coerceAtLeast(0.55f)
            val margin = 28f * scale
            val top = 24f * scale
            val height = 50f * scale
            val horizontalPad = 18f * scale
            val radius = 12f * scale
            textPaint.textSize = 25f * scale

            if (showTags) {
                var left = margin
                val maxLeft = canvas.width * 0.58f
                for (tag in tags) {
                    val available = maxLeft - left - horizontalPad * 2
                    if (available <= 0f) break
                    val text = fitText(tag.name, available)
                    if (text.isBlank()) continue
                    val width = textPaint.measureText(text) + horizontalPad * 2
                    backgroundPaint.color = (tag.color and 0x00FFFFFF) or 0xD9000000.toInt()
                    textPaint.color = if (Color.luminance(tag.color) > 0.48f) Color.BLACK else Color.WHITE
                    rect.set(left, top, left + width, top + height)
                    canvas.drawRoundRect(rect, radius, radius, backgroundPaint)
                    val baseline = top + (height - (textPaint.ascent() + textPaint.descent())) / 2f
                    canvas.drawText(text, left + horizontalPad, baseline, textPaint)
                    left += width + 10f * scale
                }
            }

            val logoSize = if (includeWatermark && watermark != null) minOf(height * 1.08f, canvas.width * 0.075f) else 0f
            val logoLeft = canvas.width - margin - logoSize
            if (showTitle && title.isNotBlank()) {
                val right = if (logoSize > 0f) logoLeft - 10f * scale else canvas.width - margin
                val maxWidth = (canvas.width * 0.38f - margin - horizontalPad * 2).coerceAtMost(right - margin)
                val text = fitText(title, maxWidth)
                if (text.isNotBlank()) {
                    val width = textPaint.measureText(text) + horizontalPad * 2
                    backgroundPaint.color = 0xE6071426.toInt()
                    textPaint.color = Color.WHITE
                    rect.set(right - width, top, right, top + height)
                    canvas.drawRoundRect(rect, radius, radius, backgroundPaint)
                    val baseline = top + (height - (textPaint.ascent() + textPaint.descent())) / 2f
                    canvas.drawText(text, right - width + horizontalPad, baseline, textPaint)
                }
            }
            if (logoSize > 0f && watermark != null) {
                rect.set(logoLeft, top - (logoSize - height) / 2f, logoLeft + logoSize, top - (logoSize - height) / 2f + logoSize)
                canvas.drawBitmap(watermark, null, rect, logoPaint)
            }
            customLogo?.takeUnless { it.isRecycled }?.let { logo ->
                val logoWidth = minOf(canvas.width * 0.12f, height * 2.2f)
                val logoHeight = logoWidth * logo.height / logo.width.toFloat()
                val maxHeight = canvas.height * 0.16f
                val fittedWidth = if (logoHeight > maxHeight) logoWidth * maxHeight / logoHeight else logoWidth
                val fittedHeight = minOf(logoHeight, maxHeight)
                val left = margin
                val bottom = canvas.height - margin
                val tl = left
                val tt = bottom - fittedHeight
                val tr = left + fittedWidth
                rect.set(tl - 10f * scale, tt - 10f * scale, tr + 10f * scale, bottom + 10f * scale)
                canvas.drawRoundRect(rect, 10f * scale, 10f * scale, logoBackdropPaint)
                rect.set(tl, tt, tr, bottom)
                canvas.drawBitmap(logo, null, rect, logoPaint)
            }
        }

        private fun fitText(value: String, maxWidth: Float): String {
            if (maxWidth <= 0f) return ""
            if (textPaint.measureText(value) <= maxWidth) return value
            val suffix = "…"
            var end = value.length
            while (end > 0 && textPaint.measureText(value.substring(0, end) + suffix) > maxWidth) end--
            return if (end == 0) "" else value.substring(0, end).trimEnd() + suffix
        }
    }
}
