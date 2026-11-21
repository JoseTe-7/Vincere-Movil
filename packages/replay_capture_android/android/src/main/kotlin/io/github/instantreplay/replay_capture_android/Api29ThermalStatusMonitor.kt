package io.github.instantreplay.replay_capture_android

import android.os.PowerManager
import java.util.concurrent.Executor

/** Android 10+ thermal API kept in its own class so Android 8.1/9 never resolve the listener type. */
internal class Api29ThermalStatusMonitor(
    private val powerManager: PowerManager,
    private val executor: Executor,
    private val onChanged: (Int) -> Unit,
) {
    private val listener = PowerManager.OnThermalStatusChangedListener { status -> onChanged(status) }

    fun start(): Int {
        powerManager.addThermalStatusListener(executor, listener)
        return powerManager.currentThermalStatus
    }

    fun stop() {
        powerManager.removeThermalStatusListener(listener)
    }
}
