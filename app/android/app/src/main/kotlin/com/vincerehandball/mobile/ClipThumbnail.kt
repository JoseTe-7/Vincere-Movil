package com.vincerehandball.mobile

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.PixelFormat
import android.media.ImageReader
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/** Creates and caches a JPEG preview from a locally stored MP4. Works on minSdk 27. */
internal object ClipThumbnail {
    const val CHANNEL = "vincere_handball/clip_thumbnail"
    private const val TAG = "ClipThumbnail"
    private const val MAX_EDGE = 640
    private const val DEFAULT_QUALITY = 84

    /** Factor de escala (<= 1.0) para que el lado mayor no supere [maxEdge]. */
    internal fun scaleFor(width: Int, height: Int, maxEdge: Int): Double {
        val longest = maxOf(width, height)
        if (longest <= 0 || maxEdge <= 0) return 1.0
        return minOf(1.0, maxEdge.toDouble() / longest)
    }

    /** Dimensiones objetivo (ancho, alto) respetando el aspecto, mínimo 1 px. */
    internal fun targetSize(width: Int, height: Int, maxEdge: Int): Pair<Int, Int> {
        val scale = scaleFor(width, height, maxEdge)
        return Pair(
            (width * scale).toInt().coerceAtLeast(1),
            (height * scale).toInt().coerceAtLeast(1)
        )
    }

    /** Dimensiones tal como se ven en pantalla: intercambia ancho/alto con rotación 90/270. */
    internal fun displaySize(width: Int, height: Int, rotation: Int): Pair<Int, Int> {
        val r = ((rotation % 360) + 360) % 360
        return if (r == 90 || r == 270) Pair(height, width) else Pair(width, height)
    }

    /** Tamaño destino a pedir al retriever a partir de las dimensiones codificadas y la rotación. */
    internal fun targetSizeFor(width: Int, height: Int, rotation: Int, maxEdge: Int): Pair<Int, Int> {
        val (w, h) = displaySize(width, height, rotation)
        return targetSize(w, h, maxEdge)
    }

    /** Sidecar con los parámetros usados, para invalidar la caché si cambian. */
    internal fun paramsTag(maxEdge: Int, quality: Int) = "$maxEdge:$quality"

    fun generate(
        videoPath: String,
        outputPath: String,
        maxEdge: Int = MAX_EDGE,
        quality: Int = DEFAULT_QUALITY
    ): String {
        val edge = if (maxEdge > 0) maxEdge else MAX_EDGE
        val q = quality.coerceIn(1, 100)
        val video = File(videoPath)
        require(video.isFile && video.length() > 0L) { "El vídeo no existe o está vacío" }

        val output = File(outputPath)
        output.parentFile?.let { parent ->
            if (!parent.exists() && !parent.mkdirs()) throw IOException("No se pudo crear la carpeta de miniaturas")
        }
        val tagFile = File(output.parentFile, output.name + ".params")
        val tag = paramsTag(edge, q)
        val cachedTag = try { if (tagFile.isFile) tagFile.readText() else null } catch (_: IOException) { null }
        if (cachedTag == tag && isValidJpeg(output)) return output.absolutePath
        tagFile.delete()
        if (output.exists() && !output.delete()) throw IOException("No se pudo eliminar la miniatura dañada")

        val frame = extractWithRetriever(video, edge) ?: extractWithCodec(video)
            ?: throw IOException("Android no ha podido decodificar ningún fotograma del MP4 (${video.length()} bytes)")

        val bitmap = if (scaleFor(frame.width, frame.height, edge) < 1.0) {
            val (tw, th) = targetSize(frame.width, frame.height, edge)
            Bitmap.createScaledBitmap(frame, tw, th, true).also { if (it !== frame) frame.recycle() }
        } else frame

        val temporary = File(output.parentFile, output.name + ".part")
        try {
            FileOutputStream(temporary).use { stream ->
                if (!bitmap.compress(Bitmap.CompressFormat.JPEG, q, stream)) {
                    throw IOException("No se pudo codificar la miniatura")
                }
                stream.fd.sync()
            }
            if (output.exists() && !output.delete()) throw IOException("No se pudo reemplazar la miniatura anterior")
            if (!temporary.renameTo(output)) throw IOException("No se pudo guardar la miniatura")
        } finally {
            bitmap.recycle()
            if (temporary.exists()) temporary.delete()
        }
        if (!isValidJpeg(output)) throw IOException("La miniatura creada no es un JPEG válido")
        try { tagFile.writeText(tag) } catch (_: IOException) { }
        return output.absolutePath
    }

    /** Try multiple timestamps: duration metadata is sometimes absent in fragmented MP4 files. */
    private fun extractWithRetriever(video: File, edge: Int): Bitmap? {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(video.absolutePath)
            val videoW = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
            val videoH = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0
            val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            // getScaledFrameAtTime does not document whether it keeps the aspect inside the box,
            // so ask for exact display dimensions (aspect preserved by construction).
            val sized = if (videoW > 0 && videoH > 0) targetSizeFor(videoW, videoH, rotation, edge) else null
            val durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull()?.coerceAtLeast(0L) ?: 0L
            val timesUs = linkedSetOf<Long>().apply {
                if (durationMs > 0L) {
                    add(durationMs * 330L)
                    add(durationMs * 500L)
                    add(durationMs * 800L)
                    add((durationMs * 1000L - 250_000L).coerceAtLeast(0L))
                } else {
                    add(2_000_000L); add(1_000_000L); add(4_000_000L)
                }
                add(0L)
            }
            for (timeUs in timesUs) {
                try {
                    val bitmap = if (Build.VERSION.SDK_INT >= 27 && sized != null) {
                        retriever.getScaledFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, sized.first, sized.second)
                            ?: retriever.getScaledFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST, sized.first, sized.second)
                    } else {
                        retriever.getFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                            ?: retriever.getFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST)
                    }
                    if (bitmap != null) return bitmap
                } catch (error: RuntimeException) {
                    Log.d(TAG, "Retriever no pudo leer el fotograma en $timeUs us", error)
                }
            }
        } catch (error: Exception) {
            Log.d(TAG, "MediaMetadataRetriever no pudo abrir el MP4 fragmentado", error)
        } finally {
            retriever.release()
        }
        return null
    }

    /**
     * Vendor MediaMetadataRetriever implementations can fail on fragmented MP4. Fall back to
     * MediaExtractor + the platform H.264 decoder and receive the decoded frame via ImageReader.
     */
    private fun extractWithCodec(video: File): Bitmap? {
        val extractor = MediaExtractor()
        var decoder: MediaCodec? = null
        var reader: ImageReader? = null
        var callbackThread: HandlerThread? = null
        val bitmapResult = AtomicReference<Bitmap?>(null)
        val frameReady = CountDownLatch(1)
        try {
            extractor.setDataSource(video.absolutePath)
            val trackIndex = (0 until extractor.trackCount).firstOrNull { index ->
                extractor.getTrackFormat(index).getString(android.media.MediaFormat.KEY_MIME)?.startsWith("video/") == true
            } ?: return null
            val format = extractor.getTrackFormat(trackIndex)
            val mime = format.getString(android.media.MediaFormat.KEY_MIME) ?: return null
            val width = format.getInteger(android.media.MediaFormat.KEY_WIDTH)
            val height = format.getInteger(android.media.MediaFormat.KEY_HEIGHT)
            if (width <= 0 || height <= 0) return null

            val imageReader = ImageReader.newInstance(width, height, PixelFormat.RGBA_8888, 3)
            reader = imageReader
            val handlerThread = HandlerThread("vh-thumbnail-decoder").apply { start() }
            callbackThread = handlerThread
            imageReader.setOnImageAvailableListener({ source ->
                var image: android.media.Image? = null
                try {
                    image = source.acquireLatestImage() ?: return@setOnImageAvailableListener
                    val plane = image.planes.firstOrNull() ?: return@setOnImageAvailableListener
                    val pixelStride = plane.pixelStride
                    val rowStride = plane.rowStride
                    if (pixelStride < 4 || rowStride < width * pixelStride) {
                        Log.w(TAG, "Plano RGBA no soportado: pixelStride=$pixelStride rowStride=$rowStride ancho=$width")
                        return@setOnImageAvailableListener
                    }
                    val bytes = ByteArray(plane.buffer.remaining())
                    plane.buffer.get(bytes)
                    val pixels = IntArray(width * height)
                    for (y in 0 until height) {
                        for (x in 0 until width) {
                            val offset = y * rowStride + x * pixelStride
                            if (offset + 3 >= bytes.size) continue
                            val red = bytes[offset].toInt() and 0xff
                            val green = bytes[offset + 1].toInt() and 0xff
                            val blue = bytes[offset + 2].toInt() and 0xff
                            val alpha = bytes[offset + 3].toInt() and 0xff
                            pixels[y * width + x] = (alpha shl 24) or (red shl 16) or (green shl 8) or blue
                        }
                    }
                    val bitmap = Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
                    if (!bitmapResult.compareAndSet(null, bitmap)) bitmap.recycle()
                    frameReady.countDown()
                } catch (error: Exception) {
                    Log.w(TAG, "No se pudo convertir el fotograma decodificado", error)
                } catch (error: IllegalStateException) {
                    Log.w(TAG, "ImageReader cerrado o sin imagen disponible", error)
                } finally {
                    try { image?.close() } catch (_: Exception) { }
                }
            }, Handler(handlerThread.looper))

            val codec = MediaCodec.createDecoderByType(mime)
            decoder = codec
            codec.configure(format, imageReader.surface, null, 0)
            codec.start()
            extractor.selectTrack(trackIndex)
            extractor.seekTo(0L, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)

            val info = MediaCodec.BufferInfo()
            var inputEnded = false
            val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(7)
            while (System.nanoTime() < deadline && bitmapResult.get() == null) {
                if (!inputEnded) {
                    val inputIndex = codec.dequeueInputBuffer(10_000)
                    if (inputIndex >= 0) {
                        val input = codec.getInputBuffer(inputIndex) ?: continue
                        input.clear()
                        val sampleSize = extractor.readSampleData(input, 0)
                        if (sampleSize < 0) {
                            codec.queueInputBuffer(inputIndex, 0, 0, 0L, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputEnded = true
                        } else {
                            val pts = extractor.sampleTime.coerceAtLeast(0L)
                            codec.queueInputBuffer(inputIndex, 0, sampleSize, pts, 0)
                            extractor.advance()
                        }
                    }
                }

                val outputIndex = codec.dequeueOutputBuffer(info, 10_000)
                if (outputIndex >= 0) {
                    val shouldRender = info.size > 0 && (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0
                    codec.releaseOutputBuffer(outputIndex, shouldRender)
                    if (shouldRender) frameReady.await(250, TimeUnit.MILLISECONDS)
                }
            }
            val decoded = bitmapResult.get() ?: return null
            return applyRotation(decoded, readRotation(video))
        } catch (error: Exception) {
            Log.w(TAG, "MediaCodec tampoco pudo extraer un fotograma de $video", error)
            return null
        } finally {
            try { decoder?.stop() } catch (_: Exception) { }
            decoder?.release()
            callbackThread?.quitSafely()
            try { callbackThread?.join(500) } catch (_: InterruptedException) { Thread.currentThread().interrupt() }
            reader?.close()
            extractor.release()
        }
    }

    private fun readRotation(video: File): Int {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(video.absolutePath)
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
        } catch (error: Exception) {
            Log.d(TAG, "No se pudo leer la rotación del vídeo", error)
            0
        } finally {
            try { retriever.release() } catch (_: Exception) { }
        }
    }

    private fun applyRotation(bitmap: Bitmap, rotation: Int): Bitmap {
        val degrees = ((rotation % 360) + 360) % 360
        if (degrees == 0) return bitmap
        val matrix = android.graphics.Matrix().apply { postRotate(degrees.toFloat()) }
        return try {
            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
                .also { if (it !== bitmap) bitmap.recycle() }
        } catch (error: Exception) {
            Log.w(TAG, "No se pudo rotar la miniatura $degrees grados", error)
            bitmap
        }
    }

    private fun isValidJpeg(file: File): Boolean {
        if (!file.isFile || file.length() <= 0L) return false
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.absolutePath, bounds)
        return bounds.outWidth > 0 && bounds.outHeight > 0
    }
}
