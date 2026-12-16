package com.vincerehandball.mobile

import org.junit.Assert.assertEquals
import org.junit.Test

class StillFramesTest {
    @Test fun normalizesRotation() {
        assertEquals(0, StillFrames.normalizeRotation(0))
        assertEquals(90, StillFrames.normalizeRotation(450))
        assertEquals(270, StillFrames.normalizeRotation(-90))
        assertEquals(180, StillFrames.normalizeRotation(180))
    }

    @Test fun swapsDimensionsForQuarterTurns() {
        assertEquals(Pair(1080, 1920), StillFrames.stillSize(1920, 1080, 90))
        assertEquals(Pair(1080, 1920), StillFrames.stillSize(1920, 1080, 270))
        assertEquals(Pair(1920, 1080), StillFrames.stillSize(1920, 1080, 180))
        assertEquals(Pair(1920, 1080), StillFrames.stillSize(1920, 1080, 0))
    }

    @Test fun stillSizeIsAlwaysEven() {
        // 1919x1081 stored, rotated 90 -> 1081x1919 -> cropped to 1080x1918.
        assertEquals(Pair(1080, 1918), StillFrames.stillSize(1919, 1081, 90))
        assertEquals(Pair(1918, 1080), StillFrames.stillSize(1919, 1081, 0))
    }

    @Test fun capSizeKeepsEvenAndAspect() {
        val (w, h) = ExportEncoders.outputSize(1919, 1081, 720)
        assertEquals(720, h)
        assertEquals(0, w % 16)
    }

    @Test fun portraitStillMatchesCapSize() {
        val (sw, sh) = StillFrames.stillSize(1920, 1080, 90)
        // 1080x1920 capped to 720 high: 405 wide rounds to 400 (multiple of 16).
        assertEquals(Pair(400, 720), ExportEncoders.outputSize(sw, sh, 720))
    }
}
