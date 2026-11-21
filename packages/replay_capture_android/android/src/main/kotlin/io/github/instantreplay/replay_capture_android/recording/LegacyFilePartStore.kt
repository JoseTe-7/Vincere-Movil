package io.github.instantreplay.replay_capture_android.recording

import android.content.Context
import android.media.MediaScannerConnection
import java.io.File
import java.io.RandomAccessFile

/**
 * Android 8.1/9 fallback for the public Movies/VincereHandball folder.
 *
 * MediaStore's RELATIVE_PATH and IS_PENDING columns only exist from API 29. On API 27/28 we write
 * directly to the public Movies directory (after the app has requested WRITE_EXTERNAL_STORAGE),
 * then ask MediaScanner to publish the completed MP4 to the device gallery.
 */
internal class LegacyFilePartStore(
    context: Context,
    private val directory: File,
) : PartStore {
    private val appContext = context.applicationContext

    override fun create(displayName: String): PartSink {
        if (!directory.exists() && !directory.mkdirs()) {
            error("Cannot create video folder: ${directory.absolutePath}")
        }
        val file = createUniqueFile(displayName)
        return openFile(file)
    }

    override fun open(id: String, displayName: String): PartSink? {
        val file = runCatching { File(id).canonicalFile }.getOrNull() ?: return null
        val parent = runCatching { directory.canonicalFile }.getOrNull() ?: return null
        // Journals are app-private, but only reopen files created inside the Vincere album.
        if (file.parentFile != parent || !file.isFile) return null
        return runCatching { openFile(file) }.getOrNull()
    }

    private fun createUniqueFile(displayName: String): File {
        val safeName = displayName
            .replace('/', '_')
            .replace('\\', '_')
            .ifBlank { "VincereHandball.mp4" }
        val dot = safeName.lastIndexOf('.')
        val stem = if (dot > 0) safeName.substring(0, dot) else safeName
        val extension = if (dot > 0) safeName.substring(dot) else ".mp4"
        var candidate = File(directory, safeName)
        var suffix = 1
        while (!candidate.createNewFile()) {
            candidate = File(directory, "${stem}_$suffix$extension")
            suffix++
        }
        return candidate
    }

    private fun openFile(file: File): PartSink {
        val channel = RandomAccessFile(file, "rw").channel
        return object : ChannelPartSink(channel) {
            override val name: String = file.name
            override val id: String = file.absolutePath

            override fun publish() {
                close()
                MediaScannerConnection.scanFile(
                    appContext,
                    arrayOf(file.absolutePath),
                    arrayOf("video/mp4"),
                    null,
                )
            }

            override fun discard() {
                try {
                    close()
                } finally {
                    file.delete()
                }
            }
        }
    }
}
