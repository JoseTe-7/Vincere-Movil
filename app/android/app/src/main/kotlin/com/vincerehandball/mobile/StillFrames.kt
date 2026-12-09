package com.vincerehandball.mobile

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.media.MediaMetadataRetriever

/**
 * Shared preparation of still frames (freeze frames, drawing pauses) taken with
 * MediaMetadataRetriever. getFrameAtTime returns the frame as stored (NOT rotated by the
 * container's rotation metadata) on the devices/APIs we support, while Media3 plays/exports video
 * already upright. Every still is therefore rotated here, exactly once, by
 * METADATA_KEY_VIDEO_ROTATION and cropped to an even size (H.264 encoders reject odd sizes).
 */
object StillFrames {
    /** 0, 90, 180 or 270; negative and over-full turns are folded in. */
    internal fun normalizeRotation(degrees: Int): Int = ((degrees % 360) + 360) % 360

    /** Size of the upright still for a stored [width]x[height] frame: swapped for 90/270, then even. */
    internal fun stillSize(width: Int, height: Int, rotationDegrees: Int): Pair<Int, Int> {
        val (w, h) = ExportEncoders.orientedSize(width, height, normalizeRotation(rotationDegrees))
        return ExportEncoders.evenSize(w, h)
    }

    fun readRotation(retriever: MediaMetadataRetriever): Int =
        normalizeRotation(retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0)

    /** Oriented (upright) video size from metadata, or null when it cannot be read. */
    fun readOrientedSize(path: String): Pair<Int, Int>? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(path)
            val w = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: return null
            val h = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: return null
            if (w <= 0 || h <= 0) null else ExportEncoders.orientedSize(w, h, readRotation(retriever))
        } catch (_: Exception) {
            null
        } finally {
            try { retriever.release() } catch (_: Exception) { }
        }
    }

    /**
     * Returns a NEW mutable ARGB_8888 bitmap with [source] rotated upright and an even size.
     * [source] is not recycled; the caller decides.
     */
    fun orient(source: Bitmap, rotationDegrees: Int): Bitmap {
        val rotation = normalizeRotation(rotationDegrees)
        val (outW, outH) = stillSize(source.width, source.height, rotation)
        val (fullW, fullH) = ExportEncoders.orientedSize(source.width, source.height, rotation)
        val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        canvas.translate(fullW / 2f, fullH / 2f)
        canvas.rotate(rotation.toFloat())
        canvas.drawBitmap(source, -source.width / 2f, -source.height / 2f, Paint(Paint.FILTER_BITMAP_FLAG))
        return out
    }
}
