package com.vincerehandball.mobile

import android.graphics.Color
import android.graphics.PointF

/** Parses the telestrator JSON that Dart sends over the method channel into exporter models. */
object TelestratorPayload {
    /**
     * One stroke map (color, points, width, opacity, anchor, group, role, track). [startMs] is where
     * the element's own clock starts (track `t` is relative to it); [visibility] overrides the
     * stroke's own `visibility` entry when given. Returns null for a stroke without points.
     */
    fun parseStroke(
        item: Map<*, *>,
        startMs: Long = (item["startMs"] as? Number)?.toLong() ?: 0L,
        visibility: ClipEditExporter.Visibility? = parseVisibility(item["visibility"] as? Map<*, *>),
        layerId: String? = null,
        z: Int? = null,
        kind: String? = null,
    ): ClipEditExporter.Stroke? {
        val color = (item["color"] as? Number)?.toInt() ?: Color.RED
        val points = (item["points"] as? List<*>)?.mapNotNull { point ->
            val c = point as? List<*> ?: return@mapNotNull null
            val x = (c.getOrNull(0) as? Number)?.toFloat() ?: return@mapNotNull null
            val y = (c.getOrNull(1) as? Number)?.toFloat() ?: return@mapNotNull null
            PointF(clampUnit(x), clampUnit(y))
        }.orEmpty()
        if (points.isEmpty()) return null
        val width = (item["width"] as? Number)?.toFloat()?.takeIf { it > 0f }
        val opacity = (item["opacity"] as? Number)?.toFloat()?.coerceIn(0f, 1f) ?: 1f
        val track = (item["track"] as? List<*>)?.mapNotNull { key ->
            val k = key as? List<*> ?: return@mapNotNull null
            val t = (k.getOrNull(0) as? Number)?.toLong() ?: return@mapNotNull null
            val x = (k.getOrNull(1) as? Number)?.toDouble() ?: return@mapNotNull null
            val y = (k.getOrNull(2) as? Number)?.toDouble() ?: return@mapNotNull null
            ClipEditExporter.MotionTrack.Key(t, x, y)
        }?.let { ClipEditExporter.MotionTrack(it) }?.takeIf { !it.isEmpty }
        val anchor = (item["anchor"] as? List<*>)?.let { a ->
            val ax = (a.getOrNull(0) as? Number)?.toFloat()
            val ay = (a.getOrNull(1) as? Number)?.toFloat()
            if (ax == null || ay == null) null else PointF(ax, ay)
        }
        return ClipEditExporter.Stroke(
            color, points, width, opacity,
            visibility = visibility,
            track = track,
            startMs = startMs,
            anchor = anchor,
            role = item["role"] as? String,
            group = item["group"] as? String,
            // The stroke's own layer fields win; the overlay route passes the layer's as fallback.
            layerId = item["layerId"] as? String ?: layerId,
            z = (item["z"] as? Number)?.toInt() ?: z ?: 0,
            kind = item["kind"] as? String ?: kind,
        )
    }

    /**
     * One rasterized layer (text) sent by Dart as a PNG on disk plus its normalized rect on the
     * OUTPUT frame. Tolerant: returns null when the path or the rect is missing/invalid; unknown
     * fields are ignored and a missing visibility means always visible. The file is NOT checked
     * here (see [ClipEditExporter.BitmapLayers.load], which skips unreadable files).
     */
    fun parseBitmap(item: Map<*, *>): ClipEditExporter.BitmapLayer? {
        val path = (item["path"] as? String)?.takeIf { it.isNotBlank() } ?: return null
        fun num(key: String) = (item[key] as? Number)?.toFloat()?.takeIf { it.isFinite() }
        val x = num("x") ?: return null
        val y = num("y") ?: return null
        val w = num("w") ?: return null
        val h = num("h") ?: return null
        if (w <= 0f || h <= 0f) return null
        return ClipEditExporter.BitmapLayer(
            path = path,
            x = x, y = y, w = w, h = h,
            z = (item["z"] as? Number)?.toInt() ?: 0,
            layerId = item["layerId"] as? String,
            kind = item["kind"] as? String,
            visibility = parseVisibility(item["visibility"] as? Map<*, *>),
        )
    }

    fun parseBitmaps(raw: Any?): List<ClipEditExporter.BitmapLayer> =
        (raw as? List<*>).orEmpty().mapNotNull { (it as? Map<*, *>)?.let(::parseBitmap) }

    /** Normalized coordinates are clipped to the 0..1 frame. */
    fun clampUnit(v: Float): Float = v.coerceIn(0f, 1f)

    fun parseVisibility(v: Map<*, *>?): ClipEditExporter.Visibility? {
        if (v == null) return null
        return when (v["kind"] as? String) {
            "window" -> {
                val vs = (v["startMs"] as? Number)?.toLong()
                val ve = (v["endMs"] as? Number)?.toLong()
                if (vs == null || ve == null) null else ClipEditExporter.Visibility("window", startMs = vs, endMs = ve)
            }
            "freeze" -> (v["atMs"] as? Number)?.toLong()?.let { ClipEditExporter.Visibility("freeze", atMs = it) }
            else -> null
        }
    }
}
