package com.vincerehandball.mobile

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** Runs the vectors shared with Dart and Swift (app/test/vectors/telestrator_vectors.json). */
class TelestratorVectorsTest {
    private val vectors: JSONObject = run {
        var dir: File? = File(System.getProperty("user.dir") ?: ".").absoluteFile
        while (dir != null && !File(dir, "test/vectors/telestrator_vectors.json").isFile) dir = dir.parentFile
        JSONObject(File(checkNotNull(dir) { "telestrator_vectors.json not found" }, "test/vectors/telestrator_vectors.json").readText())
    }

    private fun JSONArray.objects() = (0 until length()).map { getJSONObject(it) }

    @Test
    fun isVisibleMatchesSharedVectors() {
        for (v in vectors.getJSONArray("visible").objects()) {
            val timing = v.getJSONObject("timing")
            val visibility = if (timing.getString("mode") == "window") {
                ClipEditExporter.Visibility("window", startMs = timing.getLong("startMs"), endMs = timing.getLong("endMs"))
            } else {
                ClipEditExporter.Visibility("freeze", atMs = timing.getLong("startMs"))
            }
            val held = v.has("holdFrameMs")
            val sourceMs = if (held) v.getLong("holdFrameMs") else v.getLong("positionMs")
            assertEquals(v.getString("name"), v.getBoolean("expected"), ClipEditExporter.isVisible(visibility, sourceMs, held))
        }
    }

    @Test
    fun strokeWithoutVisibilityIsAlwaysShown() {
        assertEquals(true, ClipEditExporter.isVisible(null, 12345L, false))
    }

    @Test
    fun planMatchesSharedVectors() {
        for (v in vectors.getJSONArray("pieces").objects()) {
            val analysis = ClipEditExporter.Analysis(
                speedSegments = v.getJSONArray("speedSegments").objects().map {
                    ClipEditExporter.SpeedSegment(it.getLong("startMs"), it.getLong("endMs"), it.getDouble("rate").toFloat())
                },
                freezePoints = v.getJSONArray("freezePoints").objects().map {
                    ClipEditExporter.FreezePoint(it.getLong("atMs"), it.getLong("holdMs"))
                },
            )
            val actual = ClipEditExporter.plan(v.getLong("lengthMs"), analysis).map {
                when (it) {
                    is ClipEditExporter.Piece.Play -> "play ${it.startMs} ${it.endMs} ${it.rate}"
                    is ClipEditExporter.Piece.Freeze -> "freeze ${it.atMs} ${it.holdMs}"
                }
            }
            val expected = v.getJSONArray("expected").objects().map {
                if (it.getString("kind") == "play") {
                    "play ${it.getLong("startMs")} ${it.getLong("endMs")} ${it.getDouble("rate").toFloat()}"
                } else {
                    "freeze ${it.getLong("atMs")} ${it.getLong("holdMs")}"
                }
            }
            assertEquals(v.getString("name"), expected, actual)
        }
    }
}
