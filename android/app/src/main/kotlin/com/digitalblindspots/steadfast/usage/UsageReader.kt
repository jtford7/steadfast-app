package com.digitalblindspots.steadfast.usage

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Build
import android.os.Process
import java.util.Calendar

/** Per-app screen time on Android (not available on iOS; see PLATFORM-QUIRKS I-3). */
object UsageReader {
    private const val DAY_MS = 24 * 60 * 60 * 1000L
    private const val MIN_FOREGROUND_MS = 60_000L

    fun hasAccess(ctx: Context): Boolean {
        val ops = ctx.getSystemService(AppOpsManager::class.java)
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), ctx.packageName)
        } else {
            @Suppress("DEPRECATION")
            ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), ctx.packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    /** The top apps by foreground time over the last 24 hours. Stays on the device for now. */
    fun summary(ctx: Context, limit: Int = 10): List<Map<String, Any>> {
        if (!hasAccess(ctx)) return emptyList()
        val usm = ctx.getSystemService(UsageStatsManager::class.java)
        val end = System.currentTimeMillis()
        return usm.queryAndAggregateUsageStats(end - DAY_MS, end).values
            .filter { it.totalTimeInForeground >= MIN_FOREGROUND_MS }
            .sortedByDescending { it.totalTimeInForeground }
            .take(limit)
            .map { stat ->
                val label = runCatching {
                    val info = ctx.packageManager.getApplicationInfo(stat.packageName, 0)
                    ctx.packageManager.getApplicationLabel(info).toString()
                }.getOrDefault(stat.packageName)
                mapOf(
                    "package" to stat.packageName,
                    "label" to label,
                    "minutes" to (stat.totalTimeInForeground / 60_000L).toInt(),
                )
            }
    }

    /**
     * Minutes in the foreground since local midnight, grouped by the app's Play Store category
     * (games, video, social, other), or null without usage access. Feeds the child's "time left".
     * Stays on the device.
     */
    fun todayByCategory(ctx: Context): Map<String, Int>? {
        if (!hasAccess(ctx)) return null
        val usm = ctx.getSystemService(UsageStatsManager::class.java)
        val midnight = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val totals = mutableMapOf<String, Long>()
        for (stat in usm.queryAndAggregateUsageStats(midnight, System.currentTimeMillis()).values) {
            if (stat.packageName == ctx.packageName || stat.totalTimeInForeground <= 0) continue
            val key = categoryOf(ctx, stat.packageName)
            totals[key] = (totals[key] ?: 0L) + stat.totalTimeInForeground
        }
        return totals.mapValues { (it.value / 60_000L).toInt() }
    }

    /** Needs the launcher `<queries>` entry in the manifest to see other apps on Android 11+. */
    private fun categoryOf(ctx: Context, pkg: String): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return "other"
        val info = runCatching { ctx.packageManager.getApplicationInfo(pkg, 0) }.getOrNull() ?: return "other"
        return when (info.category) {
            ApplicationInfo.CATEGORY_GAME -> "games"
            ApplicationInfo.CATEGORY_VIDEO -> "video"
            ApplicationInfo.CATEGORY_SOCIAL -> "social"
            else -> "other"
        }
    }
}
