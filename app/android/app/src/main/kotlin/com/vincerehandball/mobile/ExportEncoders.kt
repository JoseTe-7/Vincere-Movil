package com.vincerehandball.mobile

import android.content.Context
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.media.MediaFormat
import android.media.metrics.LogSessionId
import androidx.media3.common.Effect
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Codec
import androidx.media3.transformer.DefaultCodec
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EncoderUtil
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.Transformer

/**
 * Encoder configuration shared by every Transformer export (clip edit, overlay export, concat).
 *
 * Root cause of the Exynos "codec capacity" failure (-5001): DefaultEncoderFactory re-derives the
 * MediaFormat itself. With fallback enabled it re-picked the hardware encoder, bumped the size
 * (853x480 -> 854x480), forced High profile and added latency/priority hints, ignoring our software
 * selector (an empty software list silently fell back to the whole list). We now create the video
 * encoder ourselves (own MediaFormat, explicit encoder name, no latency/operating-rate/priority,
 * sizes multiple of 16) and hand it to Media3 as a DefaultCodec. Audio still uses DefaultEncoderFactory.
 *
 * Attempts: 0 = Main profile, level sized to the frame, no performance hints;
 * 1 = Main level 3.1, ~4 Mbps, capped to 720p; 2 = Baseline level 3.1, ~4 Mbps, 720p;
 * 3 = Google software H.264 encoder (strict), 720p; 4 = software 480p ~3 Mbps;
 * 5 = no audio track (jumped to after an audio/muxer failure), 720p;
 * 6 = no audio + software 480p ~2 Mbps (hardware allowed if the device has no software encoder);
 * 7 = no audio + software Baseline level 3, 352-high, ~1.5 Mbps (last resort, same hardware rule).
 */
@OptIn(UnstableApi::class)
object ExportEncoders {
    const val MAX_ATTEMPTS = 8
    const val AUDIO_FALLBACK_ATTEMPT = 5
    const val LAST_ATTEMPT = 7
    /** PlaybackException-style generic runtime code (1001); not exposed as a constant by ExportException. */
    const val ERROR_CODE_FAILED_RUNTIME = 1001
    const val CONSERVATIVE_MAX_HEIGHT = 720
    const val SOFTWARE_MAX_HEIGHT = 480
    const val ULTRA_MAX_HEIGHT = 360
    const val CONSERVATIVE_BITRATE = 4_000_000
    const val SOFTWARE_480_BITRATE = 3_000_000
    const val LOW_480_BITRATE = 2_000_000
    const val ULTRA_BITRATE = 1_500_000
    /** MediaCodec "failed to configure codec because of codec capacity" (0xffffec77). */
    const val CODEC_CAPACITY_ERROR = -5001

    const val USER_MESSAGE =
        "Este dispositivo no pudo codificar el vídeo. Prueba con un clip más corto o vuelve a exportar"

    /** Pure description of one attempt; no Android calls so it can be unit tested on the JVM. */
    data class AttemptConfig(
        val attempt: Int,
        val profile: Int,
        /** Fixed level for conservative attempts; [LEVEL_AUTO] sizes it from the frame. */
        val level: Int,
        /** Fixed bitrate, or [BITRATE_AUTO] to derive it from resolution. */
        val bitrate: Int,
        /** Caps output height with Presentation; null leaves the size alone (still made /16). */
        val maxHeight: Int?,
        /** Use ONLY Google's software H.264 encoder (never silently the vendor hardware one). */
        val softwareEncoder: Boolean = false,
        /** Drop the audio track (EditedMediaItem.setRemoveAudio) to survive audio/muxer failures. */
        val removeAudio: Boolean = false,
        /**
         * Last attempts only: when the device has no software encoder, use the hardware one with
         * this conservative format (documented, logged) instead of failing without trying.
         */
        val allowHardwareIfNoSoftware: Boolean = false,
    ) {
        val conservative: Boolean get() = attempt > 0
    }

    const val LEVEL_AUTO = -1
    const val BITRATE_AUTO = -1

    fun configFor(attempt: Int): AttemptConfig {
        val main = MediaCodecInfo.CodecProfileLevel.AVCProfileMain
        val base = MediaCodecInfo.CodecProfileLevel.AVCProfileBaseline
        val l31 = MediaCodecInfo.CodecProfileLevel.AVCLevel31
        return when {
            attempt <= 0 -> AttemptConfig(0, main, LEVEL_AUTO, BITRATE_AUTO, null)
            attempt == 1 -> AttemptConfig(1, main, l31, CONSERVATIVE_BITRATE, CONSERVATIVE_MAX_HEIGHT)
            attempt == 2 -> AttemptConfig(2, base, l31, CONSERVATIVE_BITRATE, CONSERVATIVE_MAX_HEIGHT)
            attempt == 3 -> AttemptConfig(3, base, l31, CONSERVATIVE_BITRATE, CONSERVATIVE_MAX_HEIGHT, softwareEncoder = true)
            attempt == 4 -> AttemptConfig(4, base, l31, SOFTWARE_480_BITRATE, SOFTWARE_MAX_HEIGHT, softwareEncoder = true)
            attempt == AUDIO_FALLBACK_ATTEMPT ->
                AttemptConfig(5, main, l31, CONSERVATIVE_BITRATE, CONSERVATIVE_MAX_HEIGHT, removeAudio = true)
            attempt == 6 -> AttemptConfig(
                6, base, l31, LOW_480_BITRATE, SOFTWARE_MAX_HEIGHT,
                softwareEncoder = true, removeAudio = true, allowHardwareIfNoSoftware = true,
            )
            else -> AttemptConfig(
                7, base, MediaCodecInfo.CodecProfileLevel.AVCLevel3, ULTRA_BITRATE, ULTRA_MAX_HEIGHT,
                softwareEncoder = true, removeAudio = true, allowHardwareIfNoSoftware = true,
            )
        }
    }

    /**
     * Index of the next attempt to run, or null if the failure is not retryable / attempts are spent.
     * Audio/muxer failures jump to the no-audio attempt; encoder failures climb the video ladder.
     */
    fun nextAttempt(attempt: Int, errorCode: Int?, cause: Throwable?, codecIsVideo: Boolean? = null): Int? {
        if (attempt >= LAST_ATTEMPT) return null
        val next = if (!configFor(attempt).removeAudio && isAudioFailure(errorCode, cause, codecIsVideo)) {
            AUDIO_FALLBACK_ATTEMPT
        } else if (!isEncoderFailure(errorCode, cause, codecIsVideo)) {
            return null
        } else {
            nextEncoderAttempt(attempt, isCapacityFailure(cause))
        }
        // Guard: the ladder must strictly advance and stay inside MAX_ATTEMPTS.
        return next.takeIf { it > attempt && it < MAX_ATTEMPTS }
    }

    /**
     * True/false when the failing codec is a video/audio one, null when unknown. Uses
     * codecInfo.isVideo, then the configuration format text (video/ vs audio/).
     */
    fun codecIsVideo(error: ExportException): Boolean? {
        var current: Throwable? = error
        var depth = 0
        while (current != null && depth < 8) {
            if (current is ExportException) {
                val info = try { current.codecInfo } catch (_: Throwable) { null }
                if (info != null) return info.isVideo || info.configurationFormat.contains("video/")
            }
            current = current.cause?.takeIf { it !== current }
            depth++
        }
        return null
    }

    /**
     * Encoder ladder step. A capacity failure (-5001) skips one rung so resolution, bitrate and
     * profile drop faster (and the encoder changes) instead of repeating a similar request.
     */
    internal fun nextEncoderAttempt(attempt: Int, capacity: Boolean): Int = when {
        attempt >= 6 -> LAST_ATTEMPT
        attempt >= 4 -> 6
        capacity -> minOf(attempt + 2, 4)
        else -> attempt + 1
    }

    /** ExportException carries an error code; everything else only the cause chain and messages. */
    fun nextAttempt(attempt: Int, error: ExportException): Int? =
        nextAttempt(attempt, error.errorCode, error, codecIsVideo(error))

    private val AUDIO_ERROR_CODES = setOf(
        ExportException.ERROR_CODE_MUXING_FAILED,
        ExportException.ERROR_CODE_AUDIO_PROCESSING_FAILED,
    )

    private val CODEC_ERROR_CODES = setOf(
        ExportException.ERROR_CODE_DECODER_INIT_FAILED,
        ExportException.ERROR_CODE_DECODING_FAILED,
        ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
        ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
        ExportException.ERROR_CODE_ENCODING_FAILED,
        ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED,
    )

    /**
     * Muxer / audio-processing codes, or a decoder/encoder (or generic) failure whose cause chain
     * talks about audio (audio/mp4a-latm, AAC...). Video-only failures return false.
     */
    fun isAudioFailure(errorCode: Int?, cause: Throwable?, codecIsVideo: Boolean? = null): Boolean {
        if (errorCode != null) {
            if (errorCode in AUDIO_ERROR_CODES) return true
            if (errorCode !in CODEC_ERROR_CODES && errorCode !in AMBIGUOUS_ERROR_CODES) return false
            // Reliable classification from codecInfo beats message heuristics.
            if (errorCode in CODEC_ERROR_CODES && codecIsVideo != null) return !codecIsVideo
        }
        var current = cause
        var depth = 0
        while (current != null && depth < 8) {
            if (messageMentionsAudio(current.message)) return true
            current = current.cause?.takeIf { it !== current }
            depth++
        }
        return false
    }

    fun messageMentionsAudio(message: String?): Boolean {
        if (message.isNullOrBlank()) return false
        val m = message.lowercase(java.util.Locale.ROOT)
        return "audio" in m || "mp4a" in m || "aac" in m
    }

    /**
     * Decision order: (0) a codec-capacity error (-5001 / 0xffffec77) anywhere in the chain is an
     * encoder failure; (1) an encoder error code (4001..4003) is always an encoder failure;
     * (2) any other specific code (decoder 3xxx, IO 2xxx, frame processing 5xxx, muxing 7xxx...)
     * is NOT, even if the cause chain holds a MediaCodec.CodecException (a decoder CodecException
     * would otherwise be retried as if it were the encoder); (3) only for the generic codes
     * UNSPECIFIED/FAILED_RUNTIME or no code at all do we inspect the cause chain.
     */
    fun isEncoderFailure(errorCode: Int?, cause: Throwable?, codecIsVideo: Boolean? = null): Boolean {
        // An audio codec failure (even capacity) must never climb the VIDEO ladder.
        if (codecIsVideo == false) return false
        if (errorCode != null && errorCode !in DECODER_OR_AUDIO_CODES && isCapacityFailure(cause)) return true
        if (errorCode != null) {
            if (errorCode in ENCODER_ERROR_CODES) return true
            if (errorCode !in AMBIGUOUS_ERROR_CODES) return false
        }
        var current = cause
        var depth = 0
        while (current != null && depth < 8) {
            if (current is MediaCodec.CodecException) return true
            if (messageMentionsEncoder(current.message)) return true
            current = current.cause?.takeIf { it !== current }
            depth++
        }
        return false
    }

    fun messageMentionsEncoder(message: String?): Boolean {
        if (message.isNullOrBlank()) return false
        val m = message.lowercase(java.util.Locale.ROOT)
        return "encoder" in m || "encoding" in m || ".avc.encoder" in m || messageMentionsCapacity(m)
    }

    fun messageMentionsCapacity(message: String?): Boolean {
        if (message.isNullOrBlank()) return false
        val m = message.lowercase(java.util.Locale.ROOT)
        return "codec capacity" in m || "ffffec77" in m
    }

    /** True when anything in the cause chain reports the codec-capacity error. */
    fun isCapacityFailure(cause: Throwable?): Boolean {
        var current = cause
        var depth = 0
        while (current != null && depth < 8) {
            if (messageMentionsCapacity(current.message)) return true
            if (current is MediaCodec.CodecException) {
                val code = try { current.errorCode } catch (_: Throwable) { 0 }
                val diag = try { current.diagnosticInfo } catch (_: Throwable) { null }
                if (code == CODEC_CAPACITY_ERROR || messageMentionsCapacity(diag)) return true
            }
            current = current.cause?.takeIf { it !== current }
            depth++
        }
        return false
    }

    /** Encoder error codes of ExportException (4001..4003). */
    private val ENCODER_ERROR_CODES = setOf(
        ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
        ExportException.ERROR_CODE_ENCODING_FAILED,
        ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED,
    )

    /** Codes that a capacity message in the chain must NOT override (decoder side / muxer / audio). */
    private val DECODER_OR_AUDIO_CODES = setOf(
        ExportException.ERROR_CODE_DECODER_INIT_FAILED,
        ExportException.ERROR_CODE_DECODING_FAILED,
        ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
        ExportException.ERROR_CODE_MUXING_FAILED,
        ExportException.ERROR_CODE_AUDIO_PROCESSING_FAILED,
    )

    private val AMBIGUOUS_ERROR_CODES = setOf(
        ExportException.ERROR_CODE_UNSPECIFIED,
        ERROR_CODE_FAILED_RUNTIME,
    )

    /**
     * Final error once retries are over. The generic "could not encode" message is used only when
     * the last failure really is an encoder failure; muxing/IO/decoder errors keep their message.
     */
    fun finalError(prefix: String, original: ExportException, attemptsMade: Int): java.io.IOException =
        if (isEncoderFailure(original.errorCode, original, codecIsVideo(original))) {
            ExportFailure(USER_MESSAGE, original, attemptsMade)
        } else {
            ExportFailure("$prefix: ${original.message}", original, attemptsMade)
        }

    // --- sizes ---------------------------------------------------------------------------

    /** Rounds each positive dimension down to an even number (>= 2); used for still bitmaps. */
    internal fun evenSize(width: Int, height: Int): Pair<Int, Int> {
        fun even(v: Int) = if (v <= 0) v else maxOf(2, v - (v % 2))
        return Pair(even(width), even(height))
    }

    /**
     * Nearest multiple of 16 (ties go down), at least 16; non-positive values are left alone.
     * 853 -> 848, 854 -> 848, 480 -> 480, 360 -> 352, 1080 -> 1072. Always even.
     */
    internal fun size16(v: Int): Int =
        if (v <= 0) v else maxOf(H264_ALIGNMENT, ((v + H264_ALIGNMENT / 2 - 1) / H264_ALIGNMENT) * H264_ALIGNMENT)

    internal fun roundedSize(width: Int, height: Int): Pair<Int, Int> = Pair(size16(width), size16(height))

    private const val H264_ALIGNMENT = 16

    /** Frame size as the encoder sees it: width/height swapped for 90/270 degree rotated formats. */
    internal fun orientedSize(width: Int, height: Int, rotationDegrees: Int): Pair<Int, Int> =
        if (rotationDegrees % 180 != 0) Pair(height, width) else Pair(width, height)

    /**
     * Output size after the optional Presentation height cap, with both sides a multiple of 16
     * (so never odd). The aspect ratio is kept to within the rounding step.
     */
    internal fun outputSize(width: Int, height: Int, maxHeight: Int?): Pair<Int, Int> {
        if (maxHeight == null || height <= maxHeight || height <= 0) return roundedSize(width, height)
        val w = Math.round(width.toDouble() * maxHeight / height).toInt()
        return roundedSize(w, maxHeight)
    }

    // --- software encoder selection ----------------------------------------------------------

    /** Google software AVC encoders, in order of preference. */
    private val PREFERRED_SOFTWARE_ENCODERS = listOf("c2.android.avc.encoder", "omx.google.h264.encoder")

    fun isSoftwareEncoderName(name: String): Boolean {
        val n = name.lowercase(java.util.Locale.ROOT)
        return n.startsWith("c2.android.") || n.startsWith("omx.google.")
    }

    /**
     * Only software encoders (preferred names first); EMPTY when the device has none. Callers must
     * handle the empty case explicitly: never fall back to hardware silently.
     */
    internal fun <T> softwareOnly(items: List<T>, name: (T) -> String, softwareFlag: (T) -> Boolean = { false }): List<T> {
        val soft = items.filter { isSoftwareEncoderName(name(it)) || softwareFlag(it) }
        return soft.sortedBy { item ->
            val idx = PREFERRED_SOFTWARE_ENCODERS.indexOf(name(item).lowercase(java.util.Locale.ROOT))
            if (idx < 0) PREFERRED_SOFTWARE_ENCODERS.size else idx
        }
    }

    /** Adds setRemoveAudio(true) when [attempt] drops audio. */
    fun applyAudioPolicy(item: EditedMediaItem, attempt: Int): EditedMediaItem =
        if (configFor(attempt).removeAudio) item.buildUpon().setRemoveAudio(true).build() else item

    // --- diagnostics ---------------------------------------------------------------------

    /** Per-export diagnostics (one instance per export call) so concurrent exports never mix. */
    class Diagnostics {
        @Volatile var encoderName: String? = null
        @Volatile var inputFormat: String? = null
        @Volatile var configurationFormat: String? = null
    }

    /** Full chain of causes (class, message, codes, CodecException details) plus encoder/format/config. */
    fun describe(error: Throwable, config: AttemptConfig? = null, diagnostics: Diagnostics? = null): String {
        val sb = StringBuilder()
        var current: Throwable? = error
        var depth = 0
        while (current != null && depth < 8) {
            if (depth > 0) sb.append(" <- ")
            sb.append(current.javaClass.name).append(": ").append(current.message)
            if (current is ExportException) {
                sb.append(" [").append(current.errorCodeName).append('/').append(current.errorCode).append(']')
            }
            if (current is MediaCodec.CodecException) {
                try {
                    sb.append(" [codecError=").append(current.errorCode)
                        .append(" transient=").append(current.isTransient)
                        .append(" recoverable=").append(current.isRecoverable)
                        .append(" diag=").append(current.diagnosticInfo).append(']')
                } catch (_: Throwable) { /* JVM stubs */ }
            }
            current = current.cause?.takeIf { it !== current }
            depth++
        }
        sb.append(" | encoder=").append(diagnostics?.encoderName)
        sb.append(" | input=").append(diagnostics?.inputFormat)
        sb.append(" | configurationFormat=").append(diagnostics?.configurationFormat)
        if (config != null) sb.append(" | config=").append(config)
        return sb.toString()
    }

    /** Compact "attempts=N code=... cause=class: msg" for the Flutter PlatformException details. */
    fun details(error: Throwable, attempts: Int = -1): String {
        var code: String? = null
        var root: Throwable = error
        var current: Throwable? = error
        var depth = 0
        while (current != null && depth < 8) {
            if (current is ExportException && code == null) code = "${current.errorCodeName}/${current.errorCode}"
            root = current
            current = current.cause?.takeIf { it !== current }
            depth++
        }
        return "attempts=$attempts code=${code ?: "n/a"} cause=${root.javaClass.simpleName}: ${root.message}"
    }

    private fun warn(message: String) {
        try { android.util.Log.w("ExportEncoders", message) } catch (_: RuntimeException) { /* JVM tests */ }
    }

    private fun info(message: String) {
        try { android.util.Log.i("ExportEncoders", message) } catch (_: RuntimeException) { /* JVM tests */ }
    }

    /** Smallest AVC level whose frame size and macroblock rate cover [width]x[height] at [frameRate]. */
    fun avcLevelFor(width: Int, height: Int, frameRate: Float): Int {
        val mbs = ((width + 15) / 16) * ((height + 15) / 16)
        val fps = if (frameRate > 0f) maxOf(frameRate, 30f) else 30f
        val mbps = mbs * fps
        for (row in AVC_LEVELS) {
            if (mbs <= row.maxFrameMbs && mbps <= row.maxMbps) return row.level
        }
        return MediaCodecInfo.CodecProfileLevel.AVCLevel51
    }

    private class LevelRow(val level: Int, val maxFrameMbs: Int, val maxMbps: Int)

    private val AVC_LEVELS = listOf(
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel3, 1620, 40_500),
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel31, 3600, 108_000),
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel32, 5120, 216_000),
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel4, 8192, 245_760),
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel42, 8704, 522_240),
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel5, 22_080, 589_824),
        LevelRow(MediaCodecInfo.CodecProfileLevel.AVCLevel51, 36_864, 983_040),
    )

    /** ~0.12 bit per pixel per frame, clamped; roughly 3.3 Mbps for 720p30 and 7.5 Mbps for 1080p30. */
    fun bitrateFor(width: Int, height: Int, frameRate: Float): Int {
        val fps = if (frameRate > 0f) frameRate else 30f
        val raw = width.toDouble() * height * fps * 0.12
        return raw.toInt().coerceIn(1_500_000, 25_000_000)
    }

    // --- final MediaFormat ------------------------------------------------------------------

    /** Keys that must never reach the encoder (Exynos rejects them with "codec capacity"). */
    internal val FORBIDDEN_FORMAT_KEYS = setOf("latency", "operating-rate", "priority")

    /** Pure map of the final video MediaFormat entries; values are Int, Float or String. */
    internal fun sanitizeFormatParams(params: Map<String, Any>): Map<String, Any> =
        params.filterKeys { it !in FORBIDDEN_FORMAT_KEYS }

    /**
     * Final H.264 format parameters for [config] and an incoming [width]x[height] (already
     * oriented). Sizes are rounded to multiples of 16, the requested Baseline/Main profile is
     * respected (never forced to High), and latency / operating-rate / priority are never set.
     * [highestLevel] returns the encoder's highest level for a profile (LEVEL_UNSET when unknown).
     */
    internal fun videoFormatParams(
        config: AttemptConfig,
        width: Int,
        height: Int,
        frameRate: Float,
        vbrSupported: Boolean,
        highestLevel: (Int) -> Int,
    ): Map<String, Any>? {
        val (w, h) = roundedSize(maxOf(width, 1), maxOf(height, 1))
        val bitrate = if (config.bitrate != BITRATE_AUTO) config.bitrate else bitrateFor(w, h, frameRate)
        val fps = if (frameRate > 0f) Math.round(frameRate) else 30
        val params = LinkedHashMap<String, Any>()
        params[MediaFormat.KEY_MIME] = MimeTypes.VIDEO_H264
        params[MediaFormat.KEY_WIDTH] = w
        params[MediaFormat.KEY_HEIGHT] = h
        params[MediaFormat.KEY_FRAME_RATE] = fps
        params[MediaFormat.KEY_I_FRAME_INTERVAL] = 1
        params[MediaFormat.KEY_BIT_RATE] = bitrate
        params[MediaFormat.KEY_BITRATE_MODE] =
            if (vbrSupported) MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_VBR
            else MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CBR
        params[MediaFormat.KEY_COLOR_FORMAT] = MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface
        // Unknown fps: assume 30, but conservative attempts tolerate 60 (L3.2 at 720p); the
        // encoder cap below keeps the level within what the encoder confirms.
        val levelFps = if (frameRate > 0f) frameRate else if (config.conservative) 60f else 30f
        val (profile, level) = selectProfileLevel(config, w, h, levelFps, highestLevel) ?: return null
        params[MediaFormat.KEY_PROFILE] = profile
        params[MediaFormat.KEY_LEVEL] = level
        return sanitizeFormatParams(params)
    }

    /**
     * Profile + level for one encoder, or null if it cannot cover the frame. Requested profile
     * first; Main falls back to Baseline. A reported level below what the frame needs (e.g. L3 for
     * 720p) rejects the profile instead of being clamped; an unreported level is accepted only for
     * Baseline (universally supported), where the computed level is forced.
     */
    internal fun selectProfileLevel(
        config: AttemptConfig,
        width: Int,
        height: Int,
        frameRate: Float,
        highestLevel: (Int) -> Int,
    ): Pair<Int, Int>? {
        val baseline = MediaCodecInfo.CodecProfileLevel.AVCProfileBaseline
        val needed = avcLevelFor(width, height, frameRate)
        val wanted = if (config.level == LEVEL_AUTO) needed else maxOf(config.level, needed)
        val profiles = if (config.profile == baseline) listOf(baseline) else listOf(config.profile, baseline)
        for (profile in profiles) {
            val supported = highestLevel(profile)
            if (supported != EncoderUtil.LEVEL_UNSET && supported > 0) {
                if (supported >= needed) return Pair(profile, minOf(wanted, supported))
                warn("Perfil $profile solo llega a nivel $supported y el cuadro ${width}x$height necesita $needed")
            } else if (profile == baseline) {
                warn("Encoder sin nivel maximo para Baseline; fuerzo nivel $wanted")
                return Pair(profile, wanted)
            } else {
                warn("Encoder sin nivel maximo para el perfil $profile (intento ${config.attempt}); pruebo Baseline")
            }
        }
        return null
    }

    private fun toMediaFormat(params: Map<String, Any>): MediaFormat {
        val mf = MediaFormat()
        for ((key, value) in params) {
            when (value) {
                is Int -> mf.setInteger(key, value)
                is Float -> mf.setFloat(key, value)
                is String -> mf.setString(key, value)
            }
        }
        return mf
    }

    /** EncoderFactory for [attempt]; [factory] (context, conservative) is the two-step shorthand. */
    fun factory(context: Context, conservative: Boolean): Codec.EncoderFactory =
        factory(context, if (conservative) 1 else 0)

    fun factory(context: Context, attempt: Int, diagnostics: Diagnostics? = null): Codec.EncoderFactory =
        PerFormatEncoderFactory(context.applicationContext, configFor(attempt), diagnostics)

    /** Applies the encoder factory (and H.264 output for conservative attempts) to [builder]. */
    fun configure(builder: Transformer.Builder, context: Context, attempt: Int, diagnostics: Diagnostics? = null): Transformer.Builder {
        builder.setEncoderFactory(factory(context, attempt, diagnostics))
        if (attempt > 0) builder.setVideoMimeType(MimeTypes.VIDEO_H264)
        return builder
    }

    /**
     * Composition-level resize, ALWAYS to a multiple-of-16 size (STRETCH_TO_FIT) in every attempt
     * when the upright source size is known; the height cap of conservative attempts is folded in.
     * Returns null only when nothing needs changing (no cap and the size is already aligned) or
     * when the source size is unknown and no cap applies (the encoder then aligns the size itself).
     */
    fun compositionEffects(attempt: Int, sourceWidth: Int = 0, sourceHeight: Int = 0): Effects? {
        val cap = configFor(attempt).maxHeight
        val effect: Effect = if (sourceWidth > 0 && sourceHeight > 0) {
            val (w, h) = outputSize(sourceWidth, sourceHeight, cap)
            if (cap == null && w == sourceWidth && h == sourceHeight) return null
            Presentation.createForWidthAndHeight(w, h, Presentation.LAYOUT_STRETCH_TO_FIT)
        } else if (cap != null) {
            Presentation.createForHeight(cap)
        } else {
            return null
        }
        return Effects(emptyList(), listOf(effect))
    }

    /** All AVC encoders of the device, straight from MediaCodecList (not Media3's filtered cache). */
    private fun allAvcEncoders(mime: String): List<MediaCodecInfo> =
        try {
            MediaCodecList(MediaCodecList.ALL_CODECS).codecInfos
                .filter { it.isEncoder && it.supportedTypes.any { t -> t.equals(mime, ignoreCase = true) } }
        } catch (_: Throwable) {
            emptyList()
        }

    private fun isSoftwareOnly(info: MediaCodecInfo): Boolean =
        android.os.Build.VERSION.SDK_INT >= 29 && info.isSoftwareOnly

    /**
     * Encoders to try, in order, for [config]. Software attempts get ONLY software encoders; if the
     * device has none: attempts allowing it use the hardware list (logged), the others get an empty
     * list and fail with an encoder error so the ladder moves on.
     */
    private fun candidateEncoders(config: AttemptConfig, mime: String, width: Int, height: Int): List<MediaCodecInfo> {
        val all = allAvcEncoders(mime)
        val hardwareList = {
            val media3 = try { EncoderUtil.getSupportedEncoders(mime).toList() } catch (_: Throwable) { emptyList() }
            // Media3's order first, then anything else MediaCodecList reports.
            (media3 + all.filter { a -> media3.none { it.name == a.name } })
        }
        val list = if (config.softwareEncoder) {
            val soft = softwareOnly(all, { it.name }, { isSoftwareOnly(it) })
            if (soft.isNotEmpty()) soft
            else if (config.allowHardwareIfNoSoftware) {
                warn("Sin encoder H.264 software en el dispositivo (intento ${config.attempt}); uso hardware con formato conservador")
                hardwareList()
            } else {
                warn("Sin encoder H.264 software en el dispositivo (intento ${config.attempt}); salto de intento")
                emptyList()
            }
        } else {
            hardwareList()
        }
        val sized = list.filter { try { EncoderUtil.isSizeSupported(it, mime, width, height) } catch (_: Throwable) { true } }
        if (sized.isEmpty() && list.isNotEmpty()) {
            warn("Ningun encoder declara soportar ${width}x$height (intento ${config.attempt}); pruebo candidatos sin garantia: ${list.map { it.name }}")
        }
        return sized.ifEmpty { list }
    }

    /**
     * Creates the video encoder ourselves instead of via DefaultEncoderFactory, whose internal
     * fallback re-picks the encoder, resizes and adds latency/priority/High profile. Audio and
     * non-H.264 video (attempt 0 may keep the source codec) still go through DefaultEncoderFactory.
     */
    private class PerFormatEncoderFactory(
        private val context: Context,
        private val config: AttemptConfig,
        private val diagnostics: Diagnostics? = null,
    ) : Codec.EncoderFactory {
        private val defaultFactory = DefaultEncoderFactory.Builder(context).setEnableFallback(true).build()

        override fun createForAudioEncoding(format: Format, logSessionId: LogSessionId?): Codec =
            defaultFactory.createForAudioEncoding(format, logSessionId)

        override fun createForVideoEncoding(format: Format, logSessionId: LogSessionId?): Codec {
            val mime = format.sampleMimeType ?: MimeTypes.VIDEO_H264
            diagnostics?.inputFormat = format.toString()
            if (mime != MimeTypes.VIDEO_H264) {
                return defaultFactory.createForVideoEncoding(format, logSessionId).also {
                    diagnostics?.encoderName = it.name
                    info("encoder=${it.name} attempt=${config.attempt} (non-H264 via DefaultEncoderFactory) format=$format")
                }
            }
            val (rawW, rawH) = orientedSize(maxOf(format.width, 0), maxOf(format.height, 0), format.rotationDegrees)
            val (w, h) = roundedSize(maxOf(rawW, 1), maxOf(rawH, 1))
            val candidates = candidateEncoders(config, mime, w, h)
            if (candidates.isEmpty()) {
                throw ExportException.createForCodec(
                    IllegalStateException("No hay encoder H.264 ${if (config.softwareEncoder) "software " else ""}disponible (attempt=${config.attempt})"),
                    ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
                    ExportException.CodecInfo(format.toString(), true, false, "none"),
                )
            }
            var last: ExportException? = null
            for (encoder in candidates) {
                val caps = try { encoder.getCapabilitiesForType(mime) } catch (_: Throwable) { null }
                val vbr = try { EncoderUtil.isBitrateModeSupported(encoder, mime, MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_VBR) } catch (_: Throwable) { true }
                val params = videoFormatParams(config, rawW, rawH, format.frameRate, vbr) { profile ->
                    if (caps == null) EncoderUtil.LEVEL_UNSET
                    else try { EncoderUtil.findHighestSupportedEncodingLevel(encoder, mime, profile) } catch (_: Throwable) { EncoderUtil.LEVEL_UNSET }
                }
                if (params == null) {
                    warn("Encoder ${encoder.name} no cubre ${rawW}x$rawH con el perfil/nivel pedido (intento ${config.attempt}); lo salto")
                    continue
                }
                val mediaFormat = toMediaFormat(params)
                val configurationFormat = format.buildUpon()
                    .setSampleMimeType(mime)
                    .setWidth(params[MediaFormat.KEY_WIDTH] as Int)
                    .setHeight(params[MediaFormat.KEY_HEIGHT] as Int)
                    .setRotationDegrees(0)
                    .setAverageBitrate(params[MediaFormat.KEY_BIT_RATE] as Int)
                    .setFrameRate((params[MediaFormat.KEY_FRAME_RATE] as Int).toFloat())
                    .build()
                diagnostics?.configurationFormat = mediaFormat.toString()
                info("configurationFormat encoder=${encoder.name} attempt=${config.attempt} $mediaFormat")
                try {
                    val codec = DefaultCodec(context, configurationFormat, mediaFormat, encoder.name, false, null)
                    diagnostics?.encoderName = codec.name
                    info("encoder=${codec.name} attempt=${config.attempt} input=$format")
                    return codec
                } catch (e: ExportException) {
                    warn("Encoder ${encoder.name} no configuro (intento ${config.attempt}): ${e.message}; causa=${e.cause}")
                    diagnostics?.encoderName = encoder.name
                    last = e
                }
            }
            throw last ?: ExportException.createForCodec(
                IllegalStateException("Ningun encoder H.264 cubre ${w}x$h con perfil/nivel valido (attempt=${config.attempt})"),
                ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
                ExportException.CodecInfo(format.toString(), true, false, "none"),
            )
        }

        override fun audioNeedsEncoding(): Boolean = false

        override fun videoNeedsEncoding(): Boolean = false
    }
}

/** User-facing export failure that remembers how many attempts were made (for diagnostics). */
class ExportFailure(message: String, cause: Throwable?, val attempts: Int) : java.io.IOException(message, cause)
