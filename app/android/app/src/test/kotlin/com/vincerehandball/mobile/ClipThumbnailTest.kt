package com.vincerehandball.mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class ClipThumbnailTest {
    @Test fun noUpscale() {
        assertEquals(Pair(200, 100), ClipThumbnail.targetSize(200, 100, 320))
    }

    @Test fun landscapeScalesToMaxEdge() {
        assertEquals(Pair(320, 180), ClipThumbnail.targetSize(1920, 1080, 320))
    }

    @Test fun portraitKeepsAspect() {
        assertEquals(Pair(180, 320), ClipThumbnail.targetSize(1080, 1920, 320))
    }

    @Test fun invalidInputsAreSafe() {
        assertEquals(1.0, ClipThumbnail.scaleFor(0, 0, 320), 0.0)
        assertEquals(1, ClipThumbnail.targetSize(1, 5000, 320).first)
    }

    @Test fun paramsTagDiffers() {
        assertNotEquals(ClipThumbnail.paramsTag(320, 70), ClipThumbnail.paramsTag(640, 84))
    }

    @Test fun displaySizeSwapsOnQuarterTurns() {
        assertEquals(Pair(1080, 1920), ClipThumbnail.displaySize(1920, 1080, 90))
        assertEquals(Pair(1080, 1920), ClipThumbnail.displaySize(1920, 1080, 270))
        assertEquals(Pair(1920, 1080), ClipThumbnail.displaySize(1920, 1080, 0))
        assertEquals(Pair(1920, 1080), ClipThumbnail.displaySize(1920, 1080, 180))
        assertEquals(Pair(1080, 1920), ClipThumbnail.displaySize(1920, 1080, -90))
    }

    @Test fun targetSizeForRespectsRotationAndAspect() {
        // Landscape-encoded file rotated 90: displayed as portrait.
        assertEquals(Pair(180, 320), ClipThumbnail.targetSizeFor(1920, 1080, 90, 320))
        assertEquals(Pair(180, 320), ClipThumbnail.targetSizeFor(1920, 1080, 270, 320))
        assertEquals(Pair(320, 180), ClipThumbnail.targetSizeFor(1920, 1080, 0, 320))
        // Vertical file with no rotation stays vertical.
        assertEquals(Pair(180, 320), ClipThumbnail.targetSizeFor(1080, 1920, 0, 320))
        // Vertical-encoded file rotated 90 becomes landscape.
        assertEquals(Pair(320, 180), ClipThumbnail.targetSizeFor(1080, 1920, 90, 320))
        // No upscale.
        assertEquals(Pair(100, 200), ClipThumbnail.targetSizeFor(200, 100, 90, 320))
    }
}
