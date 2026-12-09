package com.vincerehandball.mobile

/**
 * Tactical zoom of the clip editor, pure Kotlin (no Android types) so it is unit-testable.
 * Mirrors the Dart `zoomRectAt` / `ZoomRegion.fromJson` (shared vectors: app/test/vectors/zoom_vectors.json).
 *
 * Times are on the trimmed-clip axis R (before speed changes), like strokes and speed segments.
 */
object ZoomPlan {
    /** Crop rectangle in video fractions, top-left origin. */
    data class Rect(val x: Double, val y: Double, val w: Double, val h: Double) {
        fun lerp(o: Rect, t: Double) = Rect(x + (o.x - x) * t, y + (o.y - y) * t, w + (o.w - w) * t, h + (o.h - h) * t)
    }

    val FULL = Rect(0.0, 0.0, 1.0, 1.0)
    const val MIN_SIZE = 0.2
    const val DEFAULT_EASE_MS = 300L

    data class Region(
        val startMs: Long,
        val endMs: Long,
        val rect: Rect,
        val easeInMs: Long = DEFAULT_EASE_MS,
        val easeOutMs: Long = DEFAULT_EASE_MS,
    )

    /** Aspect-locked (`w == h`, larger side wins), at least [MIN_SIZE], inside the frame. */
    fun lock(x: Double, y: Double, w: Double, h: Double): Rect {
        val s = (if (w.isFinite() && h.isFinite()) maxOf(w, h) else 1.0).coerceIn(MIN_SIZE, 1.0)
        val nx = (if (x.isFinite()) x else 0.0).coerceIn(0.0, 1.0 - s)
        val ny = (if (y.isFinite()) y else 0.0).coerceIn(0.0, 1.0 - s)
        return Rect(nx, ny, s, s)
    }

    /**
     * Tolerant parse of the `zooms` payload: entries that are not maps, miss a number or have
     * `end <= start` are skipped; the rect is locked and clamped; eases default to 300 ms; the result
     * is sorted and trimmed so regions never overlap. Null / absent / wrong type gives an empty list.
     */
    fun parse(raw: Any?): List<Region> {
        val list = raw as? List<*> ?: return emptyList()
        val regions = list.mapNotNull { item ->
            val m = item as? Map<*, *> ?: return@mapNotNull null
            fun num(key: String) = (m[key] as? Number)?.toDouble()?.takeIf { it.isFinite() }
            val start = num("startMs") ?: return@mapNotNull null
            val end = num("endMs") ?: return@mapNotNull null
            if (end <= start) return@mapNotNull null
            val x = num("x") ?: return@mapNotNull null
            val y = num("y") ?: return@mapNotNull null
            val w = num("w") ?: return@mapNotNull null
            val h = num("h") ?: return@mapNotNull null
            Region(
                start.toLong(), end.toLong(), lock(x, y, w, h),
                (num("easeInMs") ?: DEFAULT_EASE_MS.toDouble()).toLong().coerceIn(0L, 5000L),
                (num("easeOutMs") ?: DEFAULT_EASE_MS.toDouble()).toLong().coerceIn(0L, 5000L),
            )
        }.sortedWith(compareBy({ it.startMs }, { it.endMs }))
        val out = ArrayList<Region>()
        var cursor = 0L
        for (r in regions) {
            val start = maxOf(r.startMs, cursor)
            if (r.endMs <= start) continue
            out.add(if (start == r.startMs) r else r.copy(startMs = start))
            cursor = r.endMs
        }
        return out
    }

    private fun smoothstep(u: Double) = u * u * (3 - 2 * u)

    /** Rectangle shown at [ms] of the trimmed clip (full frame outside every region). */
    fun rectAt(regions: List<Region>, ms: Double): Rect {
        for (r in regions) {
            if (ms < r.startMs || ms >= r.endMs) continue
            val duration = (r.endMs - r.startMs).toDouble()
            var ein = r.easeInMs.coerceAtLeast(0L).toDouble()
            var eout = r.easeOutMs.coerceAtLeast(0L).toDouble()
            if (ein + eout > duration) {
                val k = duration / (ein + eout)
                ein *= k
                eout *= k
            }
            var u = 1.0
            if (ein > 0 && ms < r.startMs + ein) {
                u = (ms - r.startMs) / ein
            } else if (eout > 0 && ms >= r.endMs - eout) {
                u = 1 - (ms - (r.endMs - eout)) / eout
            }
            return FULL.lerp(r.rect, smoothstep(u.coerceIn(0.0, 1.0)))
        }
        return FULL
    }

    /**
     * Source time on the trimmed axis of an output frame of a piece that starts at [sourceStartMs]
     * and advances [rate] source ms per output ms (0 while a frame is held). Same formula as the
     * overlay, so drawings and zoom always agree.
     */
    fun sourceMs(sourceStartMs: Long, presentationTimeUs: Long, rate: Float): Double =
        sourceStartMs + (presentationTimeUs / 1000f * rate).toLong().toDouble()

    /**
     * Row-major 3x3 values (android.graphics.Matrix.setValues order: MSCALE_X, MSKEW_X, MTRANS_X, MSKEW_Y,
     * MSCALE_Y, MTRANS_Y, 0, 0, 1) for Media3's `MatrixTransformation`, which works in NDC
     * (-1..1, y up): the crop [r] (top-left fractions) is centred and scaled to fill the frame.
     */
    fun ndcMatrix(r: Rect): FloatArray {
        val cx = (r.x + r.w / 2) * 2 - 1
        val cy = 1 - (r.y + r.h / 2) * 2
        val sx = 1 / r.w
        val sy = 1 / r.h
        return floatArrayOf(
            sx.toFloat(), 0f, (-cx * sx).toFloat(),
            0f, sy.toFloat(), (-cy * sy).toFloat(),
            0f, 0f, 1f,
        )
    }
}
