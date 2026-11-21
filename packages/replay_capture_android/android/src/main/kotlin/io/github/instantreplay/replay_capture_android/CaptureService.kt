package io.github.instantreplay.replay_capture_android

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/**
 * Keeps capture alive with the screen off or the app in the background (SPEC §3.5).
 *
 * A foreground service with an ongoing, low-priority notification. Camera capture uses the
 * `camera` type; external YouTube input uses `mediaPlayback`. It owns no capture state: the plugin
 * runs the pipeline in the same process, and this service tells Android the work is user-visible.
 */
internal class CaptureService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val mediaPlayback = intent?.getBooleanExtra(EXTRA_MEDIA_PLAYBACK, false) == true
        promote(mediaPlayback)
        // Without the engine (process restart) there is nothing to keep alive.
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        releaseLocks()
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }

    /**
     * Partial WakeLock (CPU keeps encoding/segmenting with the screen off) and Wi-Fi lock (the
     * server keeps answering viewers; without it the radio idles and the first request after the
     * screen goes dark is slow). Held only while the service runs.
     */
    @Suppress("DEPRECATION")
    private fun acquireLocks() {
        if (wakeLock == null) {
            val power = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "VincereHandball:capture").apply {
                setReferenceCounted(false)
                acquire(MAX_LOCK_MS) // safety net if the app dies without stopping the service
            }
        }
        if (wifiLock == null) {
            val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            wifiLock = wifi?.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "VincereHandball:capture-wifi")?.apply {
                setReferenceCounted(false)
                acquire()
            }
        }
    }

    private fun releaseLocks() {
        try { wakeLock?.takeIf { it.isHeld }?.release() } catch (_: Exception) {}
        try { wifiLock?.takeIf { it.isHeld }?.release() } catch (_: Exception) {}
        wakeLock = null
        wifiLock = null
    }

    private fun promote(mediaPlayback: Boolean) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val type = if (mediaPlayback) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                } else {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
                }
                startForeground(NOTIFICATION_ID, buildNotification(), type)
            } else {
                startForeground(NOTIFICATION_ID, buildNotification())
            }
            acquireLocks()
        } catch (e: Exception) {
            // Missing camera permission or a background start on Android 12+: capture keeps running
            // while the app is visible, it just loses the background guarantee.
            Log.w(TAG, "Could not enter the foreground", e)
            stopSelf()
        }
    }

    private fun buildNotification(): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    getString(R.string.replay_capture_notification_channel),
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    setShowBadge(false)
                    enableVibration(false)
                    setSound(null, null)
                },
            )
        }

        val builder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.replay_capture_ic_recording)
            .setContentTitle(getString(R.string.replay_capture_notification_title))
            .setContentText(getString(R.string.replay_capture_notification_text))
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setUsesChronometer(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        packageManager.getLaunchIntentForPackage(packageName)?.let { launch ->
            // Bring the existing task to the front instead of starting a new activity.
            launch.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED
            builder.setContentIntent(
                PendingIntent.getActivity(
                    this,
                    0,
                    launch,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
        }
        return builder.build()
    }

    companion object {
        private const val TAG = "CaptureService"
        private const val CHANNEL_ID = "replay_capture_recording"
        private const val NOTIFICATION_ID = 0x1257
        private const val MAX_LOCK_MS = 12L * 60 * 60 * 1000
        private const val EXTRA_MEDIA_PLAYBACK = "io.github.instantreplay.MEDIA_PLAYBACK"

        /** Called by the plugin once the pipeline is running (the app is in the foreground then). */
        fun start(context: Context, mediaPlayback: Boolean = false) {
            try {
                val intent = Intent(context, CaptureService::class.java)
                    .putExtra(EXTRA_MEDIA_PLAYBACK, mediaPlayback)
                context.startForegroundService(intent)
            } catch (e: Exception) {
                // ForegroundServiceStartNotAllowedException (Android 12+) if somehow started from the background.
                Log.w(TAG, "Could not start the capture service", e)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, CaptureService::class.java))
        }
    }
}
