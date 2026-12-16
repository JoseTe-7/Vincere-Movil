package com.vincerehandball.mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** TelestratorPayload.parseStroke: the single parser shared by the trim and overlay channels. */
class TelestratorPayloadTest {
    @Test
    fun strokeWithoutPointsIsNull() {
        assertNull(TelestratorPayload.parseStroke(mapOf("points" to emptyList<Any>())))
        assertNull(TelestratorPayload.parseStroke(mapOf("color" to 5)))
    }

    @Test
    fun clampsCoordinatesToUnitRange() {
        assertEquals(0f, TelestratorPayload.clampUnit(-0.4f), 0f)
        assertEquals(1f, TelestratorPayload.clampUnit(1.7f), 0f)
        assertEquals(0.25f, TelestratorPayload.clampUnit(0.25f), 0f)
    }

    @Test
    fun dropsMalformedPointsAndReadsWidthOpacityAndTiming() {
        val stroke = TelestratorPayload.parseStroke(
            mapOf(
                "color" to 0xFF112233.toInt(),
                "points" to listOf(listOf(0.1, 0.2), listOf("x", 1), listOf(2, -1), "bad"),
                "width" to 8,
                "opacity" to 3.0,
                "startMs" to 400,
                "group" to "g1",
                "visibility" to mapOf("kind" to "window", "startMs" to 100, "endMs" to 900),
                "track" to listOf(listOf(0, 0.1, 0.2), listOf(500, 0.4, 0.5), listOf("bad")),
            ),
        )
        assertNotNull(stroke)
        stroke!!
        assertEquals(2, stroke.points.size)
        assertEquals(8f, stroke.width!!, 0f)
        assertEquals(1f, stroke.opacity, 0f)
        assertEquals(400L, stroke.startMs)
        assertEquals("g1", stroke.group)
        assertEquals("window", stroke.visibility!!.kind)
        assertEquals(900L, stroke.visibility!!.endMs)
        assertNotNull(stroke.track)
    }

    @Test
    fun nonPositiveWidthMeansLegacy() {
        val stroke = TelestratorPayload.parseStroke(mapOf("points" to listOf(listOf(0.5, 0.5)), "width" to 0))!!
        assertNull(stroke.width)
        assertEquals(1f, stroke.opacity, 0f)
    }

    @Test
    fun visibilityKinds() {
        assertEquals(700L, TelestratorPayload.parseVisibility(mapOf("kind" to "freeze", "atMs" to 700))!!.atMs)
        assertNull(TelestratorPayload.parseVisibility(mapOf("kind" to "window", "startMs" to 1)))
        assertNull(TelestratorPayload.parseVisibility(mapOf("kind" to "other")))
        assertNull(TelestratorPayload.parseVisibility(null))
    }
}
