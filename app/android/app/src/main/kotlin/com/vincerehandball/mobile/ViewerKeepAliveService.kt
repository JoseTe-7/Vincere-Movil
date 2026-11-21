package com.vincerehandball.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.provider.Settings
import android.util.Log

/**
 * Keeps the coach's (Viewer) connection to the Camera alive with the screen off or the app in the
 * background, so unlocking the phone and pressing SAVE needs no reconnection.
 *
 * Android freezes or kills a backgrounded process and cuts its network in Doze; a foreground
 * service with an ongoing notification, a partial WakeLock (CPU) and a Wi-Fi lock (radio) prevents
 * that. The service owns no connection state: the Dart isolate keeps running in the same process,
 * this only tells Android the work is user-visible. Type `mediaPlayback` fits a live video view and,
 * unlike `dataSync`, has no time limit on Android 15.
 *
 * Works from API 26+; the minSdk of the app is 27. The foreground-service *type* argument only
 * exists from API 29 and is guarded.
 */
class ViewerKeepAliveService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: getString(R.string.keepalive_title)
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: getString(R.string.keepalive_text)
        try {
            val notification = buildNotification(title, text)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            acquireLocks()
        } catch (e: Exception) {
            // Background start refused (Android 12+) or a missing permission: the link still works
            // while the app is visible, it only loses the background guarantee.
            Log.w(TAG, "Could not enter the foreground", e)
            stopSelf()
        }
        // Without the Flutter engine (process restart) there is no link to keep alive.
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        releaseLocks()
        stopForeground(true)
        super.onDestroy()
    }

    @Suppress("DEPRECATION")
    private fun acquireLocks() {
        if (wakeLock == null) {
            val power = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "VincereHandball:viewer-link").apply {
                setReferenceCounted(false)
                // Safety net if the app dies without stopping the service.
                acquire(MAX_LOCK_MS)
            }
        }
        if (wifiLock == null) {
            val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            wifiLock = wifi?.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "VincereHandball:viewer-wifi")?.apply {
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

    private fun buildNotification(title: String, text: String): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, getString(R.string.keepalive_channel), NotificationManager.IMPORTANCE_LOW).apply {
                    setShowBadge(false)
                    enableVibration(false)
                    setSound(null, null)
                },
            )
        }
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_launcher_monochrome)
            .setContentTitle(title)
            .setContentText(text)
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        packageManager.getLaunchIntentForPackage(packageName)?.let { launch ->
            launch.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED
            builder.setContentIntent(
                PendingIntent.getActivity(this, 0, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT),
            )
        }
        return builder.build()
    }

    companion object {
        const val CHANNEL = "vincerehandball/keepalive"
        private const val TAG = "ViewerKeepAlive"
        private const val CHANNEL_ID = "vincere_viewer_link"
        private const val NOTIFICATION_ID = 0x1258
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_TEXT = "text"
        private const val MAX_LOCK_MS = 12L * 60 * 60 * 1000

        fun start(context: Context, title: String?, text: String?): Boolean = try {
            val intent = Intent(context, ViewerKeepAliveService::class.java)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text)
            context.startForegroundService(intent)
            true
        } catch (e: Exception) {
            // ForegroundServiceStartNotAllowedException when the app is not visible (Android 12+).
            Log.w(TAG, "Could not start the keep-alive service", e)
            false
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, ViewerKeepAliveService::class.java))
        }

        fun isIgnoringBatteryOptimizations(context: Context): Boolean {
            val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            return power.isIgnoringBatteryOptimizations(context.packageName)
        }

        /**
         * Opens the system list of battery-optimization exemptions, where the coach switches
         * VincereHandball to "Don't optimize". The list screen needs no special permission (the
         * direct "request" dialog needs REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, which Google Play
         * restricts); if a vendor removed it, the app's own settings page opens instead.
         */
        fun openBatterySettings(context: Context): Boolean {
            val attempts = listOf(
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}")),
            )
            for (intent in attempts) {
                try {
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    context.startActivity(intent)
                    return true
                } catch (_: Exception) {
                }
            }
            return false
        }
    }
}
