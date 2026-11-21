package io.github.instantreplay.replay_capture_android

import kotlin.test.Test
import kotlin.test.assertEquals

class ExternalCropTest {
    @Test
    fun `top left crop selects upper left quarter`() {
        val matrix = ExternalCrop.TOP_LEFT.textureMatrix()
        assertEquals(0f, mapX(matrix, 0f, 0f))
        assertEquals(0.5f, mapY(matrix, 0f, 0f))
        assertEquals(0.5f, mapX(matrix, 1f, 1f))
        assertEquals(1f, mapY(matrix, 1f, 1f))
    }

    @Test
    fun `top right crop selects upper right quarter`() {
        val matrix = ExternalCrop.TOP_RIGHT.textureMatrix()
        assertEquals(0.5f, mapX(matrix, 0f, 0f))
        assertEquals(0.5f, mapY(matrix, 0f, 0f))
        assertEquals(1f, mapX(matrix, 1f, 1f))
        assertEquals(1f, mapY(matrix, 1f, 1f))
    }

    @Test
    fun `bottom crop selects full width lower half`() {
        val matrix = ExternalCrop.BOTTOM_PANORAMA.textureMatrix()
        assertEquals(0f, mapX(matrix, 0f, 0f))
        assertEquals(0f, mapY(matrix, 0f, 0f))
        assertEquals(1f, mapX(matrix, 1f, 1f))
        assertEquals(0.5f, mapY(matrix, 1f, 1f))
        assertEquals(32f / 9f, ExternalCrop.BOTTOM_PANORAMA.contentAspectRatio)
    }

    private fun mapX(m: FloatArray, x: Float, y: Float) = m[0] * x + m[4] * y + m[12]
    private fun mapY(m: FloatArray, x: Float, y: Float) = m[1] * x + m[5] * y + m[13]
}
