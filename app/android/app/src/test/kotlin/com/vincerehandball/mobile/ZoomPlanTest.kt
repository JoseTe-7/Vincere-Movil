package com.vincerehandball.mobile

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** ZoomPlan parsing / interpolation against the vectors shared with Dart and Swift (app/test/vectors/zoom_vectors.json). */
class ZoomPlanTest {
    private val vectors: JSONObject = run {
        var dir: File? = File(System.getProperty("user.dir") ?: ".").absoluteFile
        while (dir != null && !File(dir, "test/vectors/zoom_vectors.json").isFile) dir = dir.parentFile
        JSONObject(File(checkNotNull(dir) { "zoom_vectors.json not found" }, "test/vectors/zoom_vectors.json").readText())
    }

    private fun JSONArray.objects() = (0 until length()).map { getJSONObject(it) }

    /** org.json -> the plain List/Map/Number structure the method channel delivers. */
    private fun plain(value: Any?): Any? = when (value) {
        JSONObject.NULL, null -> null
        is JSONObject -> value.keys().asSequence().associateWith { plain(value.get(it)) }
        is JSONArray -> (0 until value.length()).map { plain(value.get(it)) }
        else -> value
    }

    @Test
    fun rectAtMatchesSharedVectors() {
        for (v in vectors.getJSONArray("rectAt").objects()) {
            val regions = ZoomPlan.parse(plain(v.getJSONArray("regions")))
            val got = ZoomPlan.rectAt(regions, v.getDouble("ms"))
            val want = v.getJSONArray("expected")
            val name = v.getString("name")
            assertEquals(name, want.getDouble(0), got.x, 1e-9)
            assertEquals(name, want.getDouble(1), got.y, 1e-9)
            assertEquals(name, want.getDouble(2), got.w, 1e-9)
            assertEquals(name, want.getDouble(3), got.h, 1e-9)
        }
    }

    @Test
    fun parseMatchesSharedVectors() {
        for (v in vectors.getJSONArray("parse").objects()) {
            val name = v.getString("name")
            val input = if (v.isNull("input")) null else plain(v.get("input"))
            val parsed = ZoomPlan.parse(input)
            val expected = v.getJSONArray("expected").objects()
            assertEquals(name, expected.size, parsed.size)
            expected.forEachIndexed { i, e ->
                val r = parsed[i]
                assertEquals(name, e.getLong("startMs"), r.startMs)
                assertEquals(name, e.getLong("endMs"), r.endMs)
                assertEquals(name, e.getLong("easeInMs"), r.easeInMs)
                assertEquals(name, e.getLong("easeOutMs"), r.easeOutMs)
                val rect = e.getJSONArray("rect")
                assertEquals(name, rect.getDouble(0), r.rect.x, 1e-9)
                assertEquals(name, rect.getDouble(1), r.rect.y, 1e-9)
                assertEquals(name, rect.getDouble(2), r.rect.w, 1e-9)
                assertEquals(name, rect.getDouble(3), r.rect.h, 1e-9)
            }
        }
    }

    @Test
    fun absentOrWrongTypeIsEmpty() {
        assertTrue(ZoomPlan.parse(null).isEmpty())
        assertTrue(ZoomPlan.parse("nope").isEmpty())
        assertTrue(ZoomPlan.parse(mapOf("startMs" to 0)).isEmpty())
    }

    @Test
    fun sourceTimeFollowsPieceStartAndRate() {
        // 2 s of output at 0.5x advance 1 s of source; a held frame (rate 0) stays on its frame.
        assertEquals(1000.0 + 1000.0, ZoomPlan.sourceMs(1000L, 2_000_000L, 0.5f), 1e-6)
        assertEquals(500.0, ZoomPlan.sourceMs(500L, 9_000_000L, 0f), 1e-6)
        assertEquals(3000.0, ZoomPlan.sourceMs(1000L, 1_000_000L, 2f), 1e-6)
    }

    @Test
    fun ndcMatrixMapsTheCropToTheWholeFrame() {
        fun apply(m: FloatArray, x: Double, y: Double) = doubleArrayOf(m[0] * x + m[1] * y + m[2], m[3] * x + m[4] * y + m[5])
        // Crop = right-top quarter: x 0.5..1, y 0..0.5 (top-left origin). In NDC (y up) it spans
        // x 0..1 and y 0..1, and must expand to -1..1 on both axes.
        val m = ZoomPlan.ndcMatrix(ZoomPlan.Rect(0.5, 0.0, 0.5, 0.5))
        val lo = apply(m, 0.0, 0.0)
        val hi = apply(m, 1.0, 1.0)
        assertEquals(-1.0, lo[0], 1e-6); assertEquals(-1.0, lo[1], 1e-6)
        assertEquals(1.0, hi[0], 1e-6); assertEquals(1.0, hi[1], 1e-6)
        // The full frame is the identity.
        val id = ZoomPlan.ndcMatrix(ZoomPlan.FULL)
        assertEquals(1f, id[0], 0f); assertEquals(0f, id[2], 0f); assertEquals(1f, id[4], 0f); assertEquals(0f, id[5], 0f)
    }
}
