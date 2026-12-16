package com.vincerehandball.mobile

import android.media.MediaCodecInfo.CodecProfileLevel
import androidx.media3.transformer.ExportException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ExportEncodersTest {
    @Test
    fun encoderErrorCodesAreRetryable() {
        assertTrue(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null))
        assertTrue(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_ENCODING_FAILED, null))
        assertTrue(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED, null))
    }

    @Test
    fun nonEncoderErrorsAreNotRetryable() {
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_DECODER_INIT_FAILED, null))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_IO_FILE_NOT_FOUND, RuntimeException("missing")))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_MUXING_FAILED, null))
        assertFalse(ExportEncoders.isEncoderFailure(null, null))
    }

    @Test
    fun messageInCauseChainIsDetected() {
        val root = IllegalStateException("OMX.Exynos.AVC.Encoder failed to configure")
        val wrapped = RuntimeException("wrapper", RuntimeException("mid", root))
        assertTrue(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_UNSPECIFIED, wrapped))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_UNSPECIFIED, RuntimeException("decoder died")))
    }

    @Test
    fun attemptsEscalateAndStop() {
        val encoderFail = ExportException.ERROR_CODE_ENCODER_INIT_FAILED
        assertEquals(1, ExportEncoders.nextAttempt(0, encoderFail, null))
        assertEquals(2, ExportEncoders.nextAttempt(1, encoderFail, null))
        assertEquals(3, ExportEncoders.nextAttempt(2, encoderFail, null))
        assertNull(ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_IO_FILE_NOT_FOUND, null))
    }

    @Test
    fun attemptZeroIsMainWithoutResolutionCap() {
        val c = ExportEncoders.configFor(0)
        assertEquals(CodecProfileLevel.AVCProfileMain, c.profile)
        assertEquals(ExportEncoders.LEVEL_AUTO, c.level)
        assertNull(c.maxHeight)
        assertFalse(c.conservative)
    }

    @Test
    fun conservativeAttemptsCapTo720pAtFourMbps() {
        val main = ExportEncoders.configFor(1)
        assertEquals(CodecProfileLevel.AVCProfileMain, main.profile)
        assertEquals(CodecProfileLevel.AVCLevel31, main.level)
        assertEquals(720, main.maxHeight)
        assertEquals(4_000_000, main.bitrate)
        assertTrue(main.conservative)
        val baseline = ExportEncoders.configFor(2)
        assertEquals(CodecProfileLevel.AVCProfileBaseline, baseline.profile)
        assertNotNull(baseline.maxHeight)
        // Out-of-range indices clamp to the last known configuration.
        assertEquals(CodecProfileLevel.AVCProfileBaseline, ExportEncoders.configFor(9).profile)
    }

    @Test
    fun levelCoversFrameSizeAndRate() {
        assertEquals(CodecProfileLevel.AVCLevel31, ExportEncoders.avcLevelFor(1280, 720, 30f))
        assertEquals(CodecProfileLevel.AVCLevel4, ExportEncoders.avcLevelFor(1920, 1080, 30f))
        assertEquals(CodecProfileLevel.AVCLevel42, ExportEncoders.avcLevelFor(1920, 1080, 60f))
        assertEquals(CodecProfileLevel.AVCLevel51, ExportEncoders.avcLevelFor(3840, 2160, 30f))
        // Unknown frame rate defaults to 30 fps.
        assertEquals(CodecProfileLevel.AVCLevel31, ExportEncoders.avcLevelFor(1280, 720, -1f))
    }

    @Test
    fun bitrateScalesWithResolutionAndIsClamped() {
        val hd = ExportEncoders.bitrateFor(1280, 720, 30f)
        val fullHd = ExportEncoders.bitrateFor(1920, 1080, 30f)
        assertTrue(fullHd > hd)
        assertEquals(1_500_000, ExportEncoders.bitrateFor(160, 90, 30f))
        assertEquals(25_000_000, ExportEncoders.bitrateFor(7680, 4320, 60f))
    }

    @Test
    fun decoderCodeWithCodecExceptionCauseIsNotRetried() {
        val codec = mediaCodecException()
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_DECODER_INIT_FAILED, codec))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_DECODING_FAILED, RuntimeException("x", codec)))
        assertNull(ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_DECODER_INIT_FAILED, codec))
    }

    @Test
    fun genericCodeWithCodecExceptionCauseIsRetried() {
        val codec = mediaCodecException()
        assertTrue(ExportEncoders.isEncoderFailure(ExportEncoders.ERROR_CODE_FAILED_RUNTIME, codec))
        assertTrue(ExportEncoders.isEncoderFailure(null, RuntimeException("w", codec)))
        assertTrue(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null))
    }

    @Test
    fun finalErrorDependsOnFailureType() {
val encoder = exportException(ExportException.ERROR_CODE_ENCODER_INIT_FAILED)
        assertEquals(ExportEncoders.USER_MESSAGE, ExportEncoders.finalError("p", encoder, 3).message)
        val muxing = exportException(ExportException.ERROR_CODE_MUXING_FAILED)
        val msg = ExportEncoders.finalError("No se pudo", muxing, 3).message!!
        assertTrue(msg, msg.startsWith("No se pudo:"))
        assertFalse(msg == ExportEncoders.USER_MESSAGE)
    }

    @Test
    fun levelFollowsFrameRateAndResolution() {
        assertEquals(CodecProfileLevel.AVCLevel31, ExportEncoders.avcLevelFor(1280, 720, 30f))
        assertEquals(CodecProfileLevel.AVCLevel32, ExportEncoders.avcLevelFor(1280, 720, 60f))
        assertEquals(CodecProfileLevel.AVCLevel4, ExportEncoders.avcLevelFor(1920, 1080, 30f))
    }

    @Test
    fun outputSizeAppliesPresentationCap() {
        assertEquals(Pair(1280, 720), ExportEncoders.outputSize(1920, 1080, 720))
        assertEquals(Pair(640, 480), ExportEncoders.outputSize(640, 480, 720))
        assertEquals(Pair(1920, 1072), ExportEncoders.outputSize(1920, 1080, null))
    }

    private fun format(w: Int, h: Int, fps: Float) = androidx.media3.common.Format.Builder()
        .setSampleMimeType(androidx.media3.common.MimeTypes.VIDEO_H264)
        .setWidth(w).setHeight(h).setFrameRate(fps).build()

    @Test
    fun conservativeSettings720p60GetLevel32() {
        val s = params(1, format(1280, 720, 60f)) { CodecProfileLevel.AVCLevel42 }
        assertEquals(CodecProfileLevel.AVCLevel32, lvl(s))
    }

    @Test
    fun conservativeSettingsCapToEncoderMaxAndCoverUnknownFps() {
        // 720p60 needs L3.2: an encoder topping at L3.1 cannot cover it -> candidate skipped (null), not clamped.
        val f60 = format(1280, 720, 60f)
        assertNull(ExportEncoders.videoFormatParams(ExportEncoders.configFor(1), f60.width, f60.height, f60.frameRate, true) { CodecProfileLevel.AVCLevel31 })
        // Encoder max above need: level capped to the max (not above what it confirms).
        assertEquals(CodecProfileLevel.AVCLevel32, lvl(params(1, f60) { CodecProfileLevel.AVCLevel32 }))
        // Unknown fps in a conservative attempt tolerates 60.
        val unknown = params(1, format(1280, 720, -1f)) { CodecProfileLevel.AVCLevel42 }
        assertEquals(CodecProfileLevel.AVCLevel32, lvl(unknown))
        // 1080p input is capped to 720p (by the Presentation) before sizing the level.
        val (bw, bh) = ExportEncoders.outputSize(1920, 1080, 720)
        val big = params(1, format(bw, bh, 30f)) { CodecProfileLevel.AVCLevel42 }
        assertEquals(CodecProfileLevel.AVCLevel31, lvl(big))
    }

    @Test
    fun unsetLevelForcesOnlyBaseline() {
        val unset = androidx.media3.transformer.EncoderUtil.LEVEL_UNSET
        val main = params(1, format(1280, 720, 30f)) { unset }
        // Main without reported level never leaves the profile unset: falls back to Baseline.
        assertEquals(CodecProfileLevel.AVCProfileBaseline, prof(main))
        val base = params(2, format(1280, 720, 30f)) { unset }
        assertEquals(CodecProfileLevel.AVCProfileBaseline, prof(base))
        assertEquals(CodecProfileLevel.AVCLevel31, lvl(base))
    }


    @Test
    fun ladderClimbsThroughSoftwareThenNoAudio() {
        val enc = ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null)
        assertEquals(1, enc)
        assertEquals(2, ExportEncoders.nextAttempt(1, ExportException.ERROR_CODE_ENCODING_FAILED, null))
        assertEquals(3, ExportEncoders.nextAttempt(2, ExportException.ERROR_CODE_ENCODING_FAILED, null))
        assertEquals(4, ExportEncoders.nextAttempt(3, ExportException.ERROR_CODE_ENCODING_FAILED, null))
        assertEquals(6, ExportEncoders.nextAttempt(4, ExportException.ERROR_CODE_ENCODING_FAILED, null))
        assertEquals(6, ExportEncoders.nextAttempt(5, ExportException.ERROR_CODE_ENCODING_FAILED, null))
        assertNull(ExportEncoders.nextAttempt(ExportEncoders.LAST_ATTEMPT, ExportException.ERROR_CODE_ENCODING_FAILED, null))
    }

    @Test
    fun softwareAndNoAudioConfigs() {
        assertTrue(ExportEncoders.configFor(3).softwareEncoder)
        assertEquals(720, ExportEncoders.configFor(3).maxHeight)
        assertEquals(480, ExportEncoders.configFor(4).maxHeight)
        assertFalse(ExportEncoders.configFor(4).removeAudio)
        assertTrue(ExportEncoders.configFor(ExportEncoders.AUDIO_FALLBACK_ATTEMPT).removeAudio)
        assertFalse(ExportEncoders.configFor(ExportEncoders.AUDIO_FALLBACK_ATTEMPT).softwareEncoder)
        val last = ExportEncoders.configFor(ExportEncoders.LAST_ATTEMPT)
        assertTrue(last.removeAudio && last.softwareEncoder)
        assertEquals(ExportEncoders.MAX_ATTEMPTS, ExportEncoders.LAST_ATTEMPT + 1)
    }

    @Test
    fun audioAndMuxerFailuresJumpToNoAudio() {
        val jump = ExportEncoders.AUDIO_FALLBACK_ATTEMPT
        assertEquals(jump, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_MUXING_FAILED, null))
        assertEquals(jump, ExportEncoders.nextAttempt(2, ExportException.ERROR_CODE_AUDIO_PROCESSING_FAILED, null))
        // Decoder failure on the audio track is retried without audio; a video decoder failure is not.
        val audioDecoder = RuntimeException("Decoder failed: Format(1, null, null, audio/mp4a-latm)")
        assertEquals(jump, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_DECODING_FAILED, audioDecoder))
        assertNull(ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_DECODING_FAILED, RuntimeException("video/avc")))
        // Already without audio: a muxer failure ends the ladder.
        assertNull(ExportEncoders.nextAttempt(jump, ExportException.ERROR_CODE_MUXING_FAILED, null))
        assertNull(ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_IO_FILE_NOT_FOUND, null))
    }

    @Test
    fun evenSizeAndRotation() {
        assertEquals(Pair(1280, 720), ExportEncoders.evenSize(1281, 721))
        assertEquals(Pair(2, 2), ExportEncoders.evenSize(1, 1))
        assertEquals(Pair(1920, 1072), ExportEncoders.outputSize(1919, 1080, null))
        assertEquals(Pair(1080, 1920), ExportEncoders.orientedSize(1920, 1080, 90))
        assertEquals(Pair(1080, 1920), ExportEncoders.orientedSize(1920, 1080, 270))
        assertEquals(Pair(1920, 1080), ExportEncoders.orientedSize(1920, 1080, 180))
        // Portrait 1080x1920 capped to 720 high is 405 wide -> 400 (multiple of 16).
        assertEquals(Pair(400, 720), ExportEncoders.outputSize(1080, 1920, 720))
    }

    @Test
    fun rotatedFormatSizesLevelWithSwappedDimensions() {
        val rotated = androidx.media3.common.Format.Builder()
            .setSampleMimeType(androidx.media3.common.MimeTypes.VIDEO_H264)
            .setWidth(1920).setHeight(1080).setRotationDegrees(90).setFrameRate(30f).build()
        val s = params(0, rotated) { CodecProfileLevel.AVCLevel51 }
        assertEquals(CodecProfileLevel.AVCLevel4, lvl(s))
    }

    @Test
    fun softwareSelectorPrefersGoogleEncoders() {
        val names = listOf("OMX.Exynos.AVC.Encoder", "OMX.google.h264.encoder", "c2.android.avc.encoder", "c2.exynos.h264.encoder")
        assertEquals(listOf("c2.android.avc.encoder", "OMX.google.h264.encoder"), ExportEncoders.softwareOnly(names, { it }))
        // No software encoder: EMPTY (never silently the hardware list).
        assertEquals(emptyList<String>(), ExportEncoders.softwareOnly(listOf("OMX.Exynos.AVC.Encoder"), { it }))
        // API 29 isSoftwareOnly flag counts too.
        assertEquals(listOf("c2.vendor.sw"), ExportEncoders.softwareOnly(listOf("c2.vendor.sw", "c2.hw"), { it }, { it == "c2.vendor.sw" }))
    }

    @Test
    fun describeWalksCauseChain() {
        val e = RuntimeException("outer", IllegalStateException("inner boom"))
        val d = ExportEncoders.describe(e, ExportEncoders.configFor(3))
        assertTrue(d, "RuntimeException: outer" in d && "IllegalStateException: inner boom" in d && "softwareEncoder=true" in d)
        val det = ExportEncoders.details(e, 4)
        assertEquals("attempts=4 code=n/a cause=IllegalStateException: inner boom", det)
    }
    private fun params(attempt: Int, f: androidx.media3.common.Format, highest: (Int) -> Int): Map<String, Any> =
        ExportEncoders.videoFormatParams(ExportEncoders.configFor(attempt), f.width, f.height, f.frameRate, true, highest)!!

    private fun lvl(m: Map<String, Any>) = m["level"] as Int
    private fun prof(m: Map<String, Any>) = m["profile"] as Int?

    @Test
    fun sizesAreMultiplesOf16AndNeverOdd() {
        assertEquals(848, ExportEncoders.size16(853))
        assertEquals(848, ExportEncoders.size16(854))
        assertEquals(480, ExportEncoders.size16(480))
        assertEquals(1280, ExportEncoders.size16(1280))
        assertEquals(16, ExportEncoders.size16(3))
        assertEquals(Pair(848, 480), ExportEncoders.outputSize(853, 480, null))
        for (w in 1..2000 step 7) for (h in listOf(1, 359, 360, 479, 481, 719, 1081)) {
            val (ow, oh) = ExportEncoders.outputSize(w, h, null)
            assertEquals(0, ow % 16); assertEquals(0, oh % 16)
        }
        // Aspect stays within one rounding step: 16:9 1920x1080 capped to 480 -> 848x480.
        assertEquals(Pair(848, 480), ExportEncoders.outputSize(1920, 1080, 480))
    }

    @Test
    fun formatParamsAreSanitizedAndRespectProfile() {
        val base = ExportEncoders.videoFormatParams(ExportEncoders.configFor(6), 853, 480, 30f, true) { CodecProfileLevel.AVCLevel4 }!!
        assertEquals(848, base["width"]); assertEquals(480, base["height"])
        assertEquals(CodecProfileLevel.AVCProfileBaseline, base["profile"])
        assertEquals(2_000_000, base["bitrate"])
        for (k in listOf("latency", "operating-rate", "priority")) assertFalse(k, base.containsKey(k))
        val main = ExportEncoders.videoFormatParams(ExportEncoders.configFor(1), 1280, 720, 30f, false) { CodecProfileLevel.AVCLevel4 }!!
        assertEquals(CodecProfileLevel.AVCProfileMain, main["profile"])
        assertEquals(android.media.MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CBR, main["bitrate-mode"])
        val dirty = ExportEncoders.sanitizeFormatParams(mapOf("latency" to 1, "operating-rate" to 99, "priority" to 0, "profile" to 1))
        assertEquals(mapOf<String, Any>("profile" to 1), dirty)
    }

    @Test
    fun capacityErrorIsEncoderFailureAndSkipsRungs() {
        val cap = IllegalStateException("failed to configure codec because of codec capacity (err 0xffffec77)")
        assertTrue(ExportEncoders.isCapacityFailure(RuntimeException("w", cap)))
        assertTrue(ExportEncoders.isEncoderFailure(ExportEncoders.ERROR_CODE_FAILED_RUNTIME, cap))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_UNSPECIFIED, RuntimeException("frame x-5001 dropped")))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_DECODING_FAILED, cap))
        assertEquals(2, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, cap))
        assertEquals(1, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null))
        assertEquals(4, ExportEncoders.nextAttempt(3, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, cap))
    }

    @Test
    fun lastAttemptIsUltraConservative() {
        val c = ExportEncoders.configFor(ExportEncoders.LAST_ATTEMPT)
        assertEquals(CodecProfileLevel.AVCProfileBaseline, c.profile)
        assertEquals(CodecProfileLevel.AVCLevel3, c.level)
        assertEquals(1_500_000, c.bitrate)
        assertEquals(Pair(640, 352), ExportEncoders.outputSize(1280, 720, c.maxHeight))
        assertTrue(c.softwareEncoder && c.allowHardwareIfNoSoftware && c.removeAudio)
        assertNull(ExportEncoders.nextAttempt(ExportEncoders.LAST_ATTEMPT, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null))
        assertEquals(ExportEncoders.LAST_ATTEMPT, ExportEncoders.nextAttempt(6, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null))
    }

    @Test
    fun mainWithoutReportedLevelFallsBackToBaselineNeverUnset() {
        val unset = androidx.media3.transformer.EncoderUtil.LEVEL_UNSET
        for (attempt in listOf(0, 1, 5)) {
            val m = params(attempt, format(1280, 720, 30f)) { unset }
            assertEquals(CodecProfileLevel.AVCProfileBaseline, prof(m))
            assertTrue(lvl(m) >= CodecProfileLevel.AVCLevel31)
        }
        // Encoder that supports Main keeps Main.
        assertEquals(CodecProfileLevel.AVCProfileMain, prof(params(0, format(1280, 720, 30f)) { CodecProfileLevel.AVCLevel4 }))
        // Main reports nothing, Baseline reports a level: use Baseline with that level.
        val m = params(0, format(1280, 720, 30f)) { p -> if (p == CodecProfileLevel.AVCProfileMain) unset else CodecProfileLevel.AVCLevel4 }
        assertEquals(CodecProfileLevel.AVCProfileBaseline, prof(m))
    }

    @Test
    fun insufficientLevelSkipsCandidateInsteadOfClamping() {
        val f = format(1280, 720, 30f)
        // L3 cannot cover 720p (needs 3.1): no profile fits -> null (candidate skipped).
        assertNull(ExportEncoders.videoFormatParams(ExportEncoders.configFor(0), f.width, f.height, f.frameRate, true) { CodecProfileLevel.AVCLevel3 })
        // Main too low but Baseline high enough: Baseline.
        val m = params(0, f) { p -> if (p == CodecProfileLevel.AVCProfileMain) CodecProfileLevel.AVCLevel3 else CodecProfileLevel.AVCLevel4 }
        assertEquals(CodecProfileLevel.AVCProfileBaseline, prof(m))
        // Sufficient level is never lowered below what the frame needs.
        assertTrue(lvl(params(0, f) { CodecProfileLevel.AVCLevel31 }) >= CodecProfileLevel.AVCLevel31)
    }

    @Test
    fun audioCodecFailureJumpsToNoAudioNotVideoLadder() {
        val cap = IllegalStateException("failed to configure codec because of codec capacity (err 0xffffec77)")
        val jump = ExportEncoders.AUDIO_FALLBACK_ATTEMPT
        // Audio encoder capacity error (4001, isVideo=false) -> no audio attempt.
        assertEquals(jump, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, cap, false))
        assertEquals(jump, ExportEncoders.nextAttempt(2, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null, false))
        // Same code from the video encoder climbs the video ladder (capacity skips a rung).
        assertEquals(2, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, cap, true))
        // Video failure whose message happens to mention audio is still video.
        assertEquals(1, ExportEncoders.nextAttempt(0, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, RuntimeException("audio sync"), true))
        // No audio attempt already: an audio codec error cannot retry.
        assertNull(ExportEncoders.nextAttempt(jump, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, cap, false))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_ENCODER_INIT_FAILED, cap, false))
    }

    @Test
    fun codecInfoClassifiesRealExportException() {
        fun ex(isVideo: Boolean, cfg: String) = ExportException.createForCodec(
            IllegalStateException("codec capacity"), ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
            ExportException.CodecInfo(cfg, isVideo, false, "enc"),
        )
        val audio = ex(false, "Format(1, null, null, audio/mp4a-latm)")
        val video = ex(true, "Format(1, null, null, video/avc)")
        assertEquals(false, ExportEncoders.codecIsVideo(audio))
        assertEquals(true, ExportEncoders.codecIsVideo(video))
        assertEquals(ExportEncoders.AUDIO_FALLBACK_ATTEMPT, ExportEncoders.nextAttempt(0, audio))
        assertEquals(2, ExportEncoders.nextAttempt(0, video))
    }

    @Test
    fun bareMinus5001InMessageIsNotCapacity() {
        assertFalse(ExportEncoders.isCapacityFailure(RuntimeException("error -5001 somewhere")))
        assertFalse(ExportEncoders.isEncoderFailure(ExportException.ERROR_CODE_UNSPECIFIED, RuntimeException("x -5001")))
        assertTrue(ExportEncoders.isCapacityFailure(RuntimeException("codec capacity")))
    }

    @Test
    fun ladderAlwaysTerminatesWithinMaxAttempts() {
        val codes = listOf(
            ExportException.ERROR_CODE_ENCODER_INIT_FAILED, ExportException.ERROR_CODE_ENCODING_FAILED,
            ExportException.ERROR_CODE_MUXING_FAILED, ExportException.ERROR_CODE_AUDIO_PROCESSING_FAILED,
        )
        val cap = IllegalStateException("codec capacity")
        for (code in codes) for (c in listOf<Throwable?>(null, cap)) for (video in listOf<Boolean?>(null, true, false)) {
            var attempt = 0
            var steps = 0
            while (true) {
                val next = ExportEncoders.nextAttempt(attempt, code, c, video) ?: break
                assertTrue("must advance: $attempt -> $next", next > attempt)
                assertTrue(next < ExportEncoders.MAX_ATTEMPTS)
                attempt = next
                assertTrue("too many steps", ++steps <= ExportEncoders.MAX_ATTEMPTS)
            }
        }
        assertNull(ExportEncoders.nextAttempt(ExportEncoders.LAST_ATTEMPT, ExportException.ERROR_CODE_ENCODER_INIT_FAILED, null, true))
    }

    /** ExportException factories are package-private; build one through its private constructor. */
    private fun exportException(code: Int): ExportException {
        val ctor = ExportException::class.java.declaredConstructors.first { c ->
            c.parameterTypes.contentEquals(arrayOf(String::class.java, Throwable::class.java, Int::class.javaPrimitiveType))
        }
        ctor.isAccessible = true
        return ctor.newInstance("test", RuntimeException("cause"), code) as ExportException
    }

    /** CodecException has no public constructor; allocate it without running one. */
    private fun mediaCodecException(): android.media.MediaCodec.CodecException {
        val unsafeClass = Class.forName("sun.misc.Unsafe")
        val unsafe = unsafeClass.getDeclaredField("theUnsafe").apply { isAccessible = true }.get(null)
        return unsafeClass.getMethod("allocateInstance", Class::class.java)
            .invoke(unsafe, android.media.MediaCodec.CodecException::class.java) as android.media.MediaCodec.CodecException
    }
}
