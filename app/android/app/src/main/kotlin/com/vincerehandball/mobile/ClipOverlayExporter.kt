package com.vincerehandball.mobile

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.media.MediaMetadataRetriever
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import androidx.media3.common.MediaItem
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

/** Burns clip metadata and optional 5-second notes slides into an exported MP4. */
@OptIn(UnstableApi::class)
object ClipOverlayExporter {
    data class Label(val name: String, val color: Int)

    fun export(
        context: Context,
        input: String,
        output: String,
        title: String,
        tags: List<Label>,
        introVideos: List<String>,
        notes: String,
        notesAfterClip: Boolean,
        showTitle: Boolean,
        showTags: Boolean,
        onSuccess: (String) -> Unit,
        onFailure: (Throwable) -> Unit,
    ) {
        val inputFile = File(input)
        if (!inputFile.isFile) {
            onFailure(IOException("El vídeo de origen no existe"))
            return
        }
        File(output).parentFile?.mkdirs()
        File(output).delete()

        var noteSlideFile: File? = null
        val overlay = ClipTextOverlay(title, tags, showTitle, showTags)
        val completed = AtomicBoolean(false)
        val transformerRef = AtomicReference<Transformer?>(null)
        fun finish(error: Throwable?) {
            if (!completed.compareAndSet(false, true)) return
            transformerRef.set(null)
            try {
                overlay.release()
            } catch (releaseError: Throwable) {
                if (error == null) {
                    File(output).delete()
                    noteSlideFile?.delete()
                    onFailure(IOException("No se pudo liberar la superposición: ${releaseError.message}", releaseError))
                    return
                }
            }
            noteSlideFile?.delete()
            if (error != null) {
                File(output).delete()
                onFailure(error)
            } else if (!File(output).isFile || File(output).length() <= 0L) {
                onFailure(IOException("La exportación no ha generado un vídeo válido"))
            } else {
                onSuccess(output)
            }
        }

        try {
            val clipEffects = if (showTitle || (showTags && tags.isNotEmpty())) {
                Effects(emptyList(), listOf(OverlayEffect(listOf(overlay))))
            } else {
                Effects(emptyList(), emptyList())
            }
            val clipItem = EditedMediaItem.Builder(MediaItem.fromUri(inputFile.toURI().toString()))
                .setEffects(clipEffects)
                .build()

            val sequenceItems = mutableListOf<EditedMediaItem>()
            for (path in introVideos) {
                val intro = File(path)
                if (!intro.isFile || intro.length() <= 0L) throw IOException("No se encuentra un vídeo de intro: $path")
                sequenceItems += EditedMediaItem.Builder(MediaItem.fromUri(intro.toURI().toString())).build()
            }

            val hasNotes = notes.isNotBlank()
            if (hasNotes) {
                noteSlideFile = createNotesSlide(inputFile, output, title, notes)
                val noteMedia = MediaItem.Builder()
                    .setUri(noteSlideFile!!.toURI().toString())
                    .setImageDurationMs(5_000)
                    .build()
                val noteItem = EditedMediaItem.Builder(noteMedia)
                    .setFrameRate(30)
                    .build()
                if (!notesAfterClip) sequenceItems += noteItem
            }

            sequenceItems += clipItem
            if (hasNotes && notesAfterClip) {
                val noteFile = noteSlideFile
                    ?: throw IOException("No se ha podido crear la diapositiva de notas")
                val noteMedia = MediaItem.Builder()
                    .setUri(noteFile.toURI().toString())
                    .setImageDurationMs(5_000)
                    .build()
                sequenceItems += EditedMediaItem.Builder(noteMedia).setFrameRate(30).build()
            }

            val transformer = Transformer.Builder(context.applicationContext)
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                        finish(null)
                    }

                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException,
                    ) {
                        finish(IOException("No se pudieron renderizar las herramientas de exportación: ${exportException.message}", exportException))
                    }
                })
                .build()
            transformerRef.set(transformer)
            if (sequenceItems.size == 1) {
                transformer.start(sequenceItems.single(), output)
            } else {
                val sequence = EditedMediaItemSequence.withAudioAndVideoFrom(sequenceItems)
                val composition = Composition.Builder(listOf(sequence)).build()
                transformer.start(composition, output)
            }
        } catch (error: Throwable) {
            noteSlideFile?.delete()
            finish(error)
        }
    }

    /** Creates a brand-consistent slide matching the source video's orientation. */
    private fun createNotesSlide(input: File, output: String, title: String, notes: String): File {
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
                width = (orientedWidth * scale).toInt().coerceAtLeast(1)
                height = (orientedHeight * scale).toInt().coerceAtLeast(1)
            }
        } finally {
            retriever.release()
        }

        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val scale = width / 1280f
        val background = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, width.toFloat(), height.toFloat(),
                intArrayOf(Color.rgb(6, 20, 38), Color.rgb(10, 35, 66), Color.rgb(18, 54, 92)),
                null,
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), background)

        val margin = 68f * scale
        val card = RectF(margin, margin, width - margin, height - margin)
        val cardPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xD90B1A2C.toInt() }
        canvas.drawRoundRect(card, 28f * scale, 28f * scale, cardPaint)
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2f * scale
            color = 0x8846BFE5.toInt()
        }
        canvas.drawRoundRect(card, 28f * scale, 28f * scale, borderPaint)
        val accentPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF25C3E8.toInt() }
        canvas.drawRoundRect(RectF(card.left, card.top, card.left + 8f * scale, card.bottom), 4f * scale, 4f * scale, accentPaint)

        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF8EDCFF.toInt()
            textSize = 22f * scale
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
        }
        canvas.drawText("VINCERE HANDBALL  /  NOTAS DEL ENTRENAMIENTO", card.left + 48f * scale, card.top + 68f * scale, labelPaint)

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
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

        val separatorPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF28527A.toInt() }
        val separatorY = card.top + 250f * scale
        canvas.drawRoundRect(RectF(card.left + 88f * scale, separatorY, card.right - 88f * scale, separatorY + 2f * scale), 1f, 1f, separatorPaint)

        val notesPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFFEAF2FA.toInt()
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

        val file = File("$output.notes.png")
        file.parentFile?.mkdirs()
        FileOutputStream(file).use { stream ->
            if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)) throw IOException("No se pudo guardar la diapositiva de notas")
        }
        bitmap.recycle()
        return file
    }

    private class ClipTextOverlay(
        private val title: String,
        private val tags: List<Label>,
        private val showTitle: Boolean,
        private val showTags: Boolean,
    ) : CanvasOverlay(true) {
        private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            textAlign = Paint.Align.LEFT
        }
        private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)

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
                    canvas.drawRoundRect(RectF(left, top, left + width, top + height), radius, radius, backgroundPaint)
                    val baseline = top + (height - (textPaint.ascent() + textPaint.descent())) / 2f
                    canvas.drawText(text, left + horizontalPad, baseline, textPaint)
                    left += width + 10f * scale
                }
            }

            if (showTitle && title.isNotBlank()) {
                val maxWidth = canvas.width * 0.38f - margin - horizontalPad * 2
                val text = fitText(title, maxWidth)
                if (text.isNotBlank()) {
                    val width = textPaint.measureText(text) + horizontalPad * 2
                    val right = canvas.width - margin
                    backgroundPaint.color = 0xE6071426.toInt()
                    canvas.drawRoundRect(RectF(right - width, top, right, top + height), radius, radius, backgroundPaint)
                    val baseline = top + (height - (textPaint.ascent() + textPaint.descent())) / 2f
                    canvas.drawText(text, right - width + horizontalPad, baseline, textPaint)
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
