package com.vincerehandball.mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** TelestratorPayload.parseBitmap(s): rasterized text layers sent next to `strokes`. */
class TelestratorBitmapsTest {
    private fun valid(extra: Map<String, Any?> = emptyMap()): Map<String, Any?> = mapOf(
        "path" to "/data/cache/text_1.png",
        "x" to 0.1, "y" to 0.2, "w" to 0.5, "h" to 0.25,
        "z" to 3, "layerId" to "L1", "kind" to "text",
        "visibility" to mapOf("kind" to "window", "startMs" to 1000, "endMs" to 2500),
    ) + extra

    @Test
    fun parsesValidWindowBitmap() {
        val b = TelestratorPayload.parseBitmap(valid())
        assertNotNull(b)
        b!!
        assertEquals("/data/cache/text_1.png", b.path)
        assertEquals(0.1f, b.x, 1e-6f)
        assertEquals(0.25f, b.h, 1e-6f)
        assertEquals(3, b.z)
        assertEquals("L1", b.layerId)
        assertEquals("text", b.kind)
        assertEquals(ClipEditExporter.Visibility("window", startMs = 1000, endMs = 2500), b.visibility)
        assertTrue(ClipEditExporter.isVisible(b.visibility, 1000, false))
        assertTrue(!ClipEditExporter.isVisible(b.visibility, 2500, false))
    }

    @Test
    fun parsesFreezeVisibility() {
        val b = TelestratorPayload.parseBitmap(valid(mapOf("visibility" to mapOf("kind" to "freeze", "atMs" to 700))))!!
        assertEquals(ClipEditExporter.Visibility("freeze", atMs = 700), b.visibility)
        assertTrue(ClipEditExporter.isVisible(b.visibility, 700, true))
        assertTrue(!ClipEditExporter.isVisible(b.visibility, 700, false))
    }

    @Test
    fun missingVisibilityMeansAlwaysVisible() {
        val b = TelestratorPayload.parseBitmap(valid(mapOf("visibility" to null)))!!
        assertNull(b.visibility)
        assertTrue(ClipEditExporter.isVisible(b.visibility, 99_999, false))
    }

    @Test
    fun unknownFieldsAreIgnoredAndOptionalOnesDefault() {
        val b = TelestratorPayload.parseBitmap(
            mapOf("path" to "/a.png", "x" to 0, "y" to 0, "w" to 1, "h" to 1, "futureField" to listOf(1, 2)),
        )!!
        assertEquals(0, b.z)
        assertNull(b.layerId)
        assertNull(b.kind)
    }

    @Test
    fun invalidItemsAreDropped() {
        assertNull(TelestratorPayload.parseBitmap(valid(mapOf("path" to null))))
        assertNull(TelestratorPayload.parseBitmap(valid(mapOf("path" to " "))))
        assertNull(TelestratorPayload.parseBitmap(valid(mapOf("w" to 0))))
        assertNull(TelestratorPayload.parseBitmap(valid(mapOf("x" to "0.1"))))
        assertEquals(1, TelestratorPayload.parseBitmaps(listOf(valid(), "bad", mapOf("path" to "/x.png"))).size)
        assertTrue(TelestratorPayload.parseBitmaps(null).isEmpty())
    }

    @Test
    fun nonexistentFileIsSkippedWithoutCrashing() {
        val layers = listOf(TelestratorPayload.parseBitmap(valid(mapOf("path" to "/definitely/missing.png")))!!)
        assertTrue(ClipEditExporter.BitmapLayers.load(layers).isEmpty())
    }
}
