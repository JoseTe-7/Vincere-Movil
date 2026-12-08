package com.vincerehandball.mobile

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.audio.SpeedChangingAudioProcessor
import androidx.media3.common.audio.SpeedProvider
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.PorterDuff
import android.graphics.RectF
import android.graphics.Typeface
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.CanvasOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.SpeedChangeEffect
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

/**
 * Creates a new trimmed MP4 with persistent freehand annotations burned into every frame.
 *
 * Saving into the library must produce a *clean* clip: callers pass no [title], no [tags] and
 * `includeWatermark = false`, so only the trim and the drawings are baked in. Labels, the clip name,
 * notes slides, intros and the Vincere mark are applied later, when the clip is exported.
 */
@OptIn(UnstableApi::class)
object ClipEditExporter {
    data class Label(val name: String, val color: Int)
    /**
     * [width] is the editor's logical thickness (default 5); null means legacy payload.
     *
     * Dynamic telestrator (all optional; without them the stroke is static): [track] moves the
     * element, [startMs] is where the drawing's own time 0 sits on the trimmed clip's timeline,
     * [anchor] the position it was drawn at and [group] ties together the strokes of one element
     * (an arrow, a spotlight approximation) so members without their own [track] follow the master's.
     */
    data class Stroke(
        val color: Int,
        val points: List<PointF>,
        val width: Float? = null,
        val opacity: Float = 1f,
        val track: MotionTrack? = null,
        val startMs: Long = 0L,
        val anchor: PointF? = null,
        val role: String? = null,
        val group: String? = null,
    )

    /**
     * Position of an element over time. Mirrors the Dart `MotionTrack` (see its NATIVE CONTRACT):
     * clamped outside the key range, linear below 4 keys, centripetal Catmull-Rom (alpha 0.5,
     * Barry-Goldman form) from 4 keys, result clamped to 0..1.
     */
    class MotionTrack(input: List<Key>) {
        data class Key(val t: Long, val x: Double, val y: Double)

        val keys: List<Key> = run {
            val sorted = input
                .filter { it.t >= 0L && it.x.isFinite() && it.y.isFinite() }
                .map { Key(it.t, it.x.coerceIn(0.0, 1.0), it.y.coerceIn(0.0, 1.0)) }
                .sortedBy { it.t }
            val out = ArrayList<Key>()
            for (k in sorted) {
                if (out.isNotEmpty() && out.last().t == k.t) out[out.size - 1] = k else out.add(k)
            }
            out
        }

        val isEmpty get() = keys.isEmpty()

        /** Position (x, y) in frame fractions at [tMs] of the element's own clock. */
        fun at(tMs: Long): DoubleArray {
            if (keys.isEmpty()) return doubleArrayOf(0.0, 0.0)
            if (tMs <= keys.first().t) return doubleArrayOf(keys.first().x, keys.first().y)
            if (tMs >= keys.last().t) return doubleArrayOf(keys.last().x, keys.last().y)
            var lo = 0
            var hi = keys.size - 1
            while (hi - lo > 1) {
                val mid = (lo + hi) ushr 1
                if (keys[mid].t <= tMs) lo = mid else hi = mid
            }
            val a = keys[lo]
            val b = keys[hi]
            val u = (tMs - a.t).toDouble() / (b.t - a.t).toDouble()
            if (keys.size < 4) return doubleArrayOf(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u)
            val p0 = if (lo > 0) doubleArrayOf(keys[lo - 1].x, keys[lo - 1].y) else doubleArrayOf(2 * a.x - b.x, 2 * a.y - b.y)
            val p3 = if (hi + 1 < keys.size) doubleArrayOf(keys[hi + 1].x, keys[hi + 1].y) else doubleArrayOf(2 * b.x - a.x, 2 * b.y - a.y)
            val r = catmullRom(p0, doubleArrayOf(a.x, a.y), doubleArrayOf(b.x, b.y), p3, u)
            return doubleArrayOf(r[0].coerceIn(0.0, 1.0), r[1].coerceIn(0.0, 1.0))
        }

        private fun knot(a: DoubleArray, b: DoubleArray) =
            Math.sqrt(Math.max(Math.hypot(b[0] - a[0], b[1] - a[1]), 1e-6))

        private fun catmullRom(p0: DoubleArray, p1: DoubleArray, p2: DoubleArray, p3: DoubleArray, u: Double): DoubleArray {
            val k0 = 0.0
            val k1 = k0 + knot(p0, p1)
            val k2 = k1 + knot(p1, p2)
            val k3 = k2 + knot(p2, p3)
            val k = k1 + (k2 - k1) * u
            fun mix(a: DoubleArray, b: DoubleArray, ka: Double, kb: Double): DoubleArray {
                val wa = (kb - k) / (kb - ka)
                val wb = (k - ka) / (kb - ka)
                return doubleArrayOf(a[0] * wa + b[0] * wb, a[1] * wa + b[1] * wb)
            }
            val a1 = mix(p0, p1, k0, k1)
            val a2 = mix(p1, p2, k1, k2)
            val a3 = mix(p2, p3, k2, k3)
            val b1 = mix(a1, a2, k0, k2)
            val b2 = mix(a2, a3, k1, k3)
            return mix(b1, b2, k1, k2)
        }
    }

    /** What moves a stroke: its own motion or, for group members without one, the group master's. */
    private class Motion(val track: MotionTrack, val startMs: Long, val ax: Double, val ay: Double)

    private fun motionOf(strokes: List<Stroke>): List<Motion?> {
        val byGroup = HashMap<String, Motion>()
        fun build(s: Stroke, t: MotionTrack): Motion {
            val anchor = s.anchor
            val ax = anchor?.x?.toDouble() ?: t.keys.first().x
            val ay = anchor?.y?.toDouble() ?: t.keys.first().y
            return Motion(t, s.startMs, ax, ay)
        }
        for (s in strokes) {
            val t = s.track ?: continue
            if (t.isEmpty) continue
            val g = s.group ?: continue
            if (!byGroup.containsKey(g)) byGroup[g] = build(s, t)
        }
        return strokes.map { s ->
            val t = s.track
            when {
                t != null && !t.isEmpty -> build(s, t)
                s.group != null -> byGroup[s.group]
                else -> null
            }
        }
    }

    // Times below are relative to the trimmed clip (before speed changes are applied).
    data class SpeedSegment(val startMs: Long, val endMs: Long, val rate: Float)
    data class FreezePoint(val atMs: Long, val holdMs: Long)
    data class Analysis(
        val speedSegments: List<SpeedSegment> = emptyList(),
        val freezePoints: List<FreezePoint> = emptyList(),
    ) {
        val isEmpty get() = speedSegments.isEmpty() && freezePoints.isEmpty()
    }

    /** A stretch of the output: either playback of source [startMs, endMs) at [rate], or a held frame. */
    sealed class Piece {
        data class Play(val startMs: Long, val endMs: Long, val rate: Float) : Piece()
        data class Freeze(val atMs: Long, val holdMs: Long) : Piece()
    }

    /** Splits the trimmed clip at every speed boundary and freeze point. Never returns an empty list. */
    fun plan(lengthMs: Long, analysis: Analysis?): List<Piece> {
        if (analysis == null || lengthMs <= 0L) return listOf(Piece.Play(0L, maxOf(lengthMs, 0L), 1f))
        val segments = analysis.speedSegments
            .map { SpeedSegment(it.startMs.coerceIn(0L, lengthMs), it.endMs.coerceIn(0L, lengthMs), it.rate) }
            .filter { it.endMs > it.startMs && it.rate > 0f }
        val freezes = analysis.freezePoints
            .filter { it.holdMs > 0L }
            .map { FreezePoint(it.atMs.coerceIn(0L, lengthMs), it.holdMs) }
        val cuts = sortedSetOf(0L, lengthMs)
        segments.forEach { cuts += it.startMs; cuts += it.endMs }
        freezes.forEach { cuts += it.atMs }
        val bounds = cuts.toList()
        val pieces = mutableListOf<Piece>()
        fun addFreezesAt(ms: Long) = freezes.filter { it.atMs == ms }.forEach { pieces += Piece.Freeze(it.atMs, it.holdMs) }
        addFreezesAt(0L)
        for (i in 0 until bounds.size - 1) {
            val a = bounds[i]
            val b = bounds[i + 1]
            val rate = segments.lastOrNull { it.startMs <= a && b <= it.endMs }?.rate ?: 1f
            pieces += Piece.Play(a, b, rate)
            addFreezesAt(b)
        }
        return pieces
    }

    private fun constantSpeed(rate: Float) = object : SpeedProvider {
        override fun getSpeed(timeUs: Long): Float = rate
        override fun getNextSpeedChangeTimeUs(timeUs: Long): Long = C.TIME_UNSET
    }

    fun export(
        context: Context,
        input: String,
        output: String,
        startMs: Long,
        endMs: Long,
        title: String,
        tags: List<Label>,
        strokes: List<Stroke>,
        includeWatermark: Boolean = true,
        analysis: Analysis? = null,
        onSuccess: (String) -> Unit,
        onFailure: (Throwable) -> Unit,
    ) {
        val inputFile = File(input)
        if (!inputFile.isFile || inputFile.length() <= 0L) {
            onFailure(IOException("El vídeo original no existe o está vacío"))
            return
        }
        if (startMs < 0L || endMs <= startMs) {
            onFailure(IllegalArgumentException("El intervalo de recorte no es válido"))
            return
        }
        File(output).parentFile?.mkdirs()
        File(output).delete()

        val watermark = if (!includeWatermark) null else try {
            context.assets.open("flutter_assets/assets/branding/vincere_mark.png").use {
                BitmapFactory.decodeStream(it) ?: throw IOException("El logo oficial está vacío o no se puede decodificar")
            }
        } catch (error: Throwable) {
            onFailure(IOException("No se pudo cargar el logo oficial de VincereHandball", error))
            return
        }
        // Only draw an overlay when there is something to draw: a plain trim needs no GL effect.
        val hasOverlay = strokes.isNotEmpty() || watermark != null || title.isNotBlank() || tags.isNotEmpty()
        val pieces = plan(endMs - startMs, analysis)
        val hasFreeze = pieces.any { it is Piece.Freeze }
        // One overlay per output item: its clock restarts with every item, so each knows where in
        // the source (and at what rate) its frames come from to place moving drawings.
        val overlays = mutableListOf<EditOverlay>()
        val freezeFrames = mutableListOf<File>()
        val completed = AtomicBoolean(false)
        val transformerRef = AtomicReference<Transformer?>(null)
        fun finish(error: Throwable?) {
            if (!completed.compareAndSet(false, true)) return
            transformerRef.set(null)
            freezeFrames.forEach { it.delete() }
            try {
                overlays.forEach { it.release() }
                watermark?.recycle()
            } catch (releaseError: Throwable) {
                if (error == null) {
                    File(output).delete()
                    onFailure(IOException("No se pudo liberar la anotación: ${releaseError.message}", releaseError))
                    return
                }
            }
            if (error != null) {
                File(output).delete()
                onFailure(error)
            } else if (!File(output).isFile || File(output).length() <= 0L) {
                onFailure(IOException("El recorte no ha generado un MP4 válido"))
            } else {
                onSuccess(output)
            }
        }

        fun overlayEffects(sourceStartMs: Long, rate: Float): List<OverlayEffect> {
            if (!hasOverlay) return emptyList()
            val overlay = EditOverlay(title, tags, strokes, watermark, sourceStartMs, rate)
            overlays += overlay
            return listOf(OverlayEffect(listOf(overlay)))
        }

        fun playItem(piece: Piece.Play): EditedMediaItem {
            val mediaItem = MediaItem.Builder()
                .setUri(inputFile.toURI().toString())
                .setClippingConfiguration(
                    MediaItem.ClippingConfiguration.Builder()
                        .setStartPositionMs(startMs + piece.startMs)
                        .setEndPositionMs(startMs + piece.endMs)
                        .build(),
                )
                .build()
            val sped = piece.rate != 1f
            val video = (if (sped) listOf(SpeedChangeEffect(piece.rate)) else emptyList()) +
                overlayEffects(piece.startMs, piece.rate)
            val audio = if (sped) listOf(SpeedChangingAudioProcessor(constantSpeed(piece.rate))) else emptyList()
            return EditedMediaItem.Builder(mediaItem).setEffects(Effects(audio, video)).build()
        }

        // A freeze is a still image of the source frame shown for holdMs (no audio: the sequence
        // forces an audio track so the gap is silent). Must run off the main thread.
        fun freezeItem(piece: Piece.Freeze, index: Int): EditedMediaItem {
            val retriever = MediaMetadataRetriever()
            val frame = try {
                retriever.setDataSource(input)
                val atUs = (startMs + maxOf(piece.atMs - 1L, 0L)) * 1000L
                retriever.getFrameAtTime(atUs, MediaMetadataRetriever.OPTION_CLOSEST)
                    ?: throw IOException("No se pudo extraer el fotograma para congelar")
            } finally {
                retriever.release()
            }
            val file = File(File(output).parentFile, ".freeze_${System.nanoTime()}_$index.png")
            freezeFrames += file
            try {
                FileOutputStream(file).use { frame.compress(Bitmap.CompressFormat.PNG, 100, it) }
            } finally {
                frame.recycle()
            }
            return EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(file)))
                .setDurationUs(piece.holdMs * 1000L)
                .setFrameRate(30)
                .setEffects(Effects(emptyList(), overlayEffects(piece.atMs, 0f)))
                .build()
        }

        fun startTransformer(items: List<EditedMediaItem>) {
            val sequence = EditedMediaItemSequence.Builder().addItems(items)
                .apply { if (hasFreeze) experimentalSetForceAudioTrack(true) }
                .build()
            val transformer = Transformer.Builder(context.applicationContext)
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) = finish(null)
                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException,
                    ) = finish(IOException("No se pudo guardar el recorte: ${exportException.message}", exportException))
                })
                .build()
            transformerRef.set(transformer)
            transformer.start(Composition.Builder(listOf(sequence)).build(), output)
        }

        try {
            if (!hasFreeze) {
                startTransformer(pieces.map { playItem(it as Piece.Play) })
            } else {
                val main = Handler(Looper.getMainLooper())
                Thread {
                    try {
                        val items = pieces.mapIndexed { index, piece ->
                            when (piece) {
                                is Piece.Play -> playItem(piece)
                                is Piece.Freeze -> freezeItem(piece, index)
                            }
                        }
                        main.post {
                            try {
                                startTransformer(items)
                            } catch (error: Throwable) {
                                finish(error)
                            }
                        }
                    } catch (error: Throwable) {
                        main.post { finish(error) }
                    }
                }.start()
            }
        } catch (error: Throwable) {
            finish(error)
        }
    }

    private class EditOverlay(
        private val title: String,
        private val tags: List<Label>,
        private val strokes: List<Stroke>,
        private val watermark: Bitmap?,
        private val sourceStartMs: Long,
        /** Source ms advanced per output ms; 0 while a frame is held. */
        private val rate: Float,
    ) : CanvasOverlay(true) {
        private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            textAlign = Paint.Align.LEFT
        }
        private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        private val motions: List<Motion?> = motionOf(strokes)

        override fun onDraw(canvas: Canvas, presentationTimeUs: Long) {
            canvas.drawColor(Color.TRANSPARENT, PorterDuff.Mode.CLEAR)
            val scale = (canvas.width / 1280f).coerceAtLeast(0.55f)
            val margin = 28f * scale
            val top = 24f * scale
            val height = 50f * scale
            val horizontalPad = 18f * scale
            val radius = 12f * scale
            textPaint.textSize = 25f * scale

            var left = margin
            val maxLeft = canvas.width * 0.58f
            for (tag in tags) {
                val available = maxLeft - left - horizontalPad * 2
                if (available <= 0f) break
                val text = fitText(tag.name, available)
                if (text.isBlank()) continue
                val width = textPaint.measureText(text) + horizontalPad * 2
                backgroundPaint.color = tag.color
                canvas.drawRoundRect(RectF(left, top, left + width, top + height), radius, radius, backgroundPaint)
                val baseline = top + (height - (textPaint.ascent() + textPaint.descent())) / 2f
                canvas.drawText(text, left + horizontalPad, baseline, textPaint)
                left += width + 10f * scale
            }
            if (title.isNotBlank()) {
                val logoSize = if (watermark != null) minOf(height * 1.08f, canvas.width * 0.075f) else 0f
                val logoLeft = canvas.width - margin - logoSize
                val right = if (logoSize > 0f) logoLeft - 10f * scale else canvas.width - margin
                val maxWidth = (canvas.width * 0.38f - margin - horizontalPad * 2).coerceAtMost(right - margin)
                val text = fitText(title, maxWidth)
                if (text.isNotBlank()) {
                    val width = textPaint.measureText(text) + horizontalPad * 2
                    backgroundPaint.color = 0xE6071426.toInt()
                    canvas.drawRoundRect(RectF(right - width, top, right, top + height), radius, radius, backgroundPaint)
                    val baseline = top + (height - (textPaint.ascent() + textPaint.descent())) / 2f
                    canvas.drawText(text, right - width + horizontalPad, baseline, textPaint)
                }
            }
            if (watermark != null) {
                val logoSize = minOf(height * 1.08f, canvas.width * 0.075f)
                val left = canvas.width - margin - logoSize
                val topLogo = top - (logoSize - height) / 2f
                canvas.drawBitmap(watermark, null, RectF(left, topLogo, left + logoSize, topLogo + logoSize), Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
            }

            // Points are normalized to the visible video area, so the annotations scale with it.
            val baseWidth = (canvas.width.coerceAtMost(canvas.height) * 0.012f).coerceIn(3f, 12f)
            // Source time on the trimmed clip's timeline; a held frame has rate 0, so moving
            // elements stay put while the picture is frozen.
            val sourceMs = sourceStartMs + (presentationTimeUs / 1000f * rate).toLong()
            for ((index, stroke) in strokes.withIndex()) {
                if (stroke.points.isEmpty()) continue
                val motion = motions[index]
                var dx = 0f
                var dy = 0f
                if (motion != null) {
                    val pos = motion.track.at(sourceMs - motion.startMs)
                    dx = ((pos[0] - motion.ax) * canvas.width).toFloat()
                    dy = ((pos[1] - motion.ay) * canvas.height).toFloat()
                }
                // Editor width 5 maps to the legacy thickness; legacy payloads (null) keep it as is.
                strokePaint.strokeWidth = if (stroke.width == null) baseWidth else (baseWidth * stroke.width / 5f).coerceIn(2f, 36f)
                val alpha = (Color.alpha(stroke.color) * stroke.opacity.coerceIn(0f, 1f)).toInt().coerceIn(0, 255)
                strokePaint.color = Color.argb(alpha, Color.red(stroke.color), Color.green(stroke.color), Color.blue(stroke.color))
                val path = Path().apply {
                    moveTo(stroke.points.first().x * canvas.width + dx, stroke.points.first().y * canvas.height + dy)
                    for (point in stroke.points.drop(1)) lineTo(point.x * canvas.width + dx, point.y * canvas.height + dy)
                }
                if (stroke.points.size == 1) {
                    canvas.drawCircle(
                        stroke.points[0].x * canvas.width + dx,
                        stroke.points[0].y * canvas.height + dy,
                        strokePaint.strokeWidth / 2f,
                        strokePaint,
                    )
                } else {
                    canvas.drawPath(path, strokePaint)
                }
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
