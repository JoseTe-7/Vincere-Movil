package com.vincerehandball.mobile

import android.content.Context
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File
import java.io.IOException
import java.util.concurrent.ConcurrentHashMap

/**
 * Joins clips with Media3 Transformer instead of sample-copy MediaMuxer.
 *
 * MediaMuxer requires every clip to have identical encoded formats and drops audio. Transformer
 * transcodes the sequence to one MP4 output, accepts differing input resolutions/profiles and
 * retains available audio. This is required for sessions that mix camera sources and rendered
 * custom overlays.
 */
@OptIn(UnstableApi::class)
object ClipConcat {
    const val CHANNEL = "instant_replay/export"
    const val TAG = "ClipConcat"

    private val activeExports = ConcurrentHashMap<String, Transformer>()

    fun concat(
        context: Context,
        inputs: List<String>,
        output: String,
        onSuccess: (String) -> Unit,
        onFailure: (Throwable) -> Unit,
    ) {
        val outputFile = File(output)
        val transformerKey = outputFile.absoluteFile.toPath().normalize().toString()
        var ownsExportSlot = false
        try {
            if (inputs.isEmpty()) throw IOException("No hay clips seleccionados para exportar")
            val inputFiles = inputs.map { File(it) }
            inputFiles.forEach { file ->
                if (!file.isFile || file.length() <= 0L) {
                    throw IOException("No se encuentra un clip válido para exportar: ${file.path}")
                }
            }
            if (inputFiles.any { it.canonicalFile == outputFile.canonicalFile }) {
                throw IOException("El archivo de salida no puede reemplazar uno de los clips originales")
            }
            outputFile.parentFile?.mkdirs()
            if (outputFile.parentFile?.isDirectory != true) {
                throw IOException("No se pudo preparar la carpeta de exportación")
            }
            val items = inputFiles.map { file ->
                EditedMediaItem.Builder(MediaItem.fromUri(file.toURI().toString())).build()
            }
            val sequence = EditedMediaItemSequence.withAudioAndVideoFrom(items)
            val composition = Composition.Builder(listOf(sequence))
                // Always normalize multiple segments; do not assume matching source codec settings.
                .setTransmuxVideo(false)
                .build()

            lateinit var transformer: Transformer
            transformer = Transformer.Builder(context.applicationContext)
                .setVideoMimeType(MimeTypes.VIDEO_H264)
                .setAudioMimeType(MimeTypes.AUDIO_AAC)
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                        activeExports.remove(transformerKey)
                        if (outputFile.isFile && outputFile.length() > 0L) {
                            onSuccess(outputFile.absolutePath)
                        } else {
                            onFailure(IOException("La unión no ha generado un MP4 válido"))
                        }
                    }

                    override fun onError(
                        composition: Composition,
                        exportResult: ExportResult,
                        exportException: ExportException,
                    ) {
                        activeExports.remove(transformerKey)
                        outputFile.delete()
                        onFailure(IOException("No se pudieron unir los clips: ${exportException.message}", exportException))
                    }
                })
                .build()
            // Acquire ownership atomically before touching an existing output. A second request
            // for the same path must never delete the first request's in-progress MP4.
            if (activeExports.putIfAbsent(transformerKey, transformer) != null) {
                throw IOException("Ya hay una exportación en curso con este nombre")
            }
            ownsExportSlot = true
            if (outputFile.exists() && !outputFile.delete()) {
                throw IOException("No se pudo preparar el archivo de exportación")
            }
            // MethodChannel calls arrive on the main looper; Transformer.start must be invoked there.
            transformer.start(composition, outputFile.absolutePath)
        } catch (error: Throwable) {
            if (ownsExportSlot) {
                activeExports.remove(transformerKey)
                outputFile.delete()
            }
            onFailure(error)
        }
    }
}
