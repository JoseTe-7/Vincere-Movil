package com.vincerehandball.mobile

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import java.security.MessageDigest

/**
 * What Google Sign-In checks on Android: the package name plus the SHA-1 of the certificate that
 * signed the installed APK, compared with the "Android" OAuth client of the Cloud project.
 * Showing them in the app lets the owner register exactly the fingerprint of the build a tester
 * installed (debug key, CI key, or Play App Signing) instead of guessing which one it is.
 */
object AppDiagnostics {
    const val CHANNEL = "vincerehandball/app_info"

    fun info(context: Context): Map<String, Any?> {
        val pm = context.packageManager
        val signers = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                val signing = info.signingInfo
                if (signing == null) emptyList()
                else if (signing.hasMultipleSigners()) signing.apkContentsSigners.toList()
                else signing.signingCertificateHistory.toList()
            } else {
                @Suppress("DEPRECATION")
                val info = pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNATURES)
                @Suppress("DEPRECATION")
                info.signatures?.toList().orEmpty()
            }
        } catch (_: Exception) {
            emptyList()
        }
        val packageInfo = pm.getPackageInfo(context.packageName, 0)
        @Suppress("DEPRECATION")
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) packageInfo.longVersionCode else packageInfo.versionCode.toLong()
        return mapOf(
            "package" to context.packageName,
            "versionName" to packageInfo.versionName,
            "versionCode" to versionCode,
            "sdk" to Build.VERSION.SDK_INT,
            "sha1" to signers.map { digest(it.toByteArray(), "SHA-1") },
            "sha256" to signers.map { digest(it.toByteArray(), "SHA-256") },
        )
    }

    private fun digest(bytes: ByteArray, algorithm: String): String =
        MessageDigest.getInstance(algorithm).digest(bytes).joinToString(":") { "%02X".format(it) }
}
