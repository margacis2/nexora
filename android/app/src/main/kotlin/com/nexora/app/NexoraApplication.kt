package com.nexora.app

import android.app.ActivityManager
import android.app.Application
import android.content.Context
import android.os.Build
import android.os.Process
import android.webkit.WebView

/**
 * Configures an isolated WebView data directory suffix for the `:web` process
 * BEFORE the first WebView instance is created (required on Android 9+ API 28+).
 */
class NexoraApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val procName = currentProcessName()
            if (procName != null && procName.endsWith(":web")) {
                try {
                    WebView.setDataDirectorySuffix("web")
                } catch (_: Throwable) {
                    // Already initialized in this process.
                }
            }
        }
    }

    private fun currentProcessName(): String? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            return getProcessName()
        }
        val pid = Process.myPid()
        val am = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
        return am?.runningAppProcesses?.firstOrNull { it.pid == pid }?.processName
    }
}
