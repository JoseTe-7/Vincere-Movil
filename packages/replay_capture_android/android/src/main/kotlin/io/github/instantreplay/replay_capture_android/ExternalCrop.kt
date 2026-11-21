package io.github.instantreplay.replay_capture_android

/** Crops an external 16:9 YouTube frame before both preview and H.264 encoding. */
internal enum class ExternalCrop(
    val key: String,
    private val left: Float,
    private val bottom: Float,
    private val width: Float,
    private val height: Float,
    /** Aspect ratio of the selected source region; null keeps the full-frame behaviour. */
    val contentAspectRatio: Float?,
) {
    FULL("full", 0f, 0f, 1f, 1f, null),
    TOP_LEFT("top_left", 0f, 0.5f, 0.5f, 0.5f, 16f / 9f),
    TOP_RIGHT("top_right", 0.5f, 0.5f, 0.5f, 0.5f, 16f / 9f),
    BOTTOM_PANORAMA("bottom", 0f, 0f, 1f, 0.5f, 32f / 9f);

    /** Maps output texture coordinates into the selected rectangle of the normalized frame. */
    fun textureMatrix(): FloatArray = floatArrayOf(
        width, 0f, 0f, 0f,
        0f, height, 0f, 0f,
        0f, 0f, 1f, 0f,
        left, bottom, 0f, 1f,
    )

    companion object {
        fun fromKey(key: String?): ExternalCrop = values().firstOrNull { it.key == key } ?: FULL
    }
}
