package io.github.instantreplay.replay_capture_android

/**
 * Staged degradation on overheating (SPEC §3.6). Actions only escalate during a session, so the
 * pipeline doesn't oscillate as the phone cools and heats again; [reset] at each start.
 */
internal class ThermalPolicy {
    private var applied = ThermalAction.NONE

    /** The action to apply for [status], or null if nothing new needs to happen. */
    fun onStatus(status: Int): ThermalAction? {
        val wanted = actionFor(status)
        if (wanted.ordinal <= applied.ordinal) return null
        applied = wanted
        return wanted
    }

    fun reset() {
        applied = ThermalAction.NONE
    }

    companion object {
        // Android documents these ordinal values from API 29. Kept as local constants so API 27
        // devices can load this class without resolving newer PowerManager fields.
        private const val STATUS_MODERATE = 2
        private const val STATUS_SEVERE = 3
        private const val STATUS_CRITICAL = 4
        private const val STATUS_EMERGENCY = 5

        fun actionFor(status: Int): ThermalAction = when {
            status >= STATUS_EMERGENCY -> ThermalAction.STOP_LIVE
            status >= STATUS_CRITICAL -> ThermalAction.REDUCE_RESOLUTION
            status >= STATUS_SEVERE -> ThermalAction.REDUCE_FPS
            status >= STATUS_MODERATE -> ThermalAction.PREVIEW_OFF
            else -> ThermalAction.NONE
        }
    }
}
