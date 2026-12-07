package com.vincerehandball.mobile

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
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
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File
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
    data class Stroke(val color: Int, val points: List<PointF>)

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
        val overlay = if (hasOverlay) EditOverlay(title, tags, strokes, watermark) else null
        val completed = AtomicBoolean(false)
        val transformerRef = AtomicReference<Transformer?>(null)
        fun finish(error: Throwable?) {
            if (!completed.compareAndSet(false, true)) return
            transformerRef.set(null)
            try {
                overlay?.release()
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

        try {
            val mediaItem = MediaItem.Builder()
                .setUri(inputFile.toURI().toString())
                .setClippingConfiguration(
                    MediaItem.ClippingConfiguration.Builder()
                        .setStartPositionMs(startMs)
                        .setEndPositionMs(endMs)
                        .build(),
                )
                .build()
            val effects = Effects(emptyList(), if (overlay != null) listOf(OverlayEffect(listOf(overlay))) else emptyList())
            val edited = EditedMediaItem.Builder(mediaItem).setEffects(effects).build()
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
            transformer.start(edited, output)
        } catch (error: Throwable) {
            finish(error)
        }
    }

    private class EditOverlay(
        private val title: String,
        private val tags: List<Label>,
        private val strokes: List<Stroke>,
        private val watermark: Bitmap?,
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
            strokePaint.strokeWidth = (canvas.width.coerceAtMost(canvas.height) * 0.012f).coerceIn(3f, 12f)
            for (stroke in strokes) {
                if (stroke.points.isEmpty()) continue
                strokePaint.color = stroke.color
                val path = Path().apply {
                    moveTo(stroke.points.first().x * canvas.width, stroke.points.first().y * canvas.height)
                    for (point in stroke.points.drop(1)) lineTo(point.x * canvas.width, point.y * canvas.height)
                }
                if (stroke.points.size == 1) {
                    canvas.drawCircle(
                        stroke.points[0].x * canvas.width,
                        stroke.points[0].y * canvas.height,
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
