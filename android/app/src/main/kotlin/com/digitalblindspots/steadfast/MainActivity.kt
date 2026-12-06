package com.digitalblindspots.steadfast

import android.content.Intent
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Build
import android.provider.Settings
import com.digitalblindspots.steadfast.admin.UninstallGuard
import com.digitalblindspots.steadfast.backend.Checkin
import com.digitalblindspots.steadfast.dns.ParentRules
import com.digitalblindspots.steadfast.events.EventLog
import com.digitalblindspots.steadfast.usage.UsageReader
import com.digitalblindspots.steadfast.vpn.ProtectionIntent
import com.digitalblindspots.steadfast.vpn.SteadfastVpnService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

/** Hosts Flutter and serves the `steadfast/protection` platform channel. */
class MainActivity : FlutterActivity() {

    private companion object {
        const val CHANNEL = "steadfast/protection"
        const val REQUEST_VPN = 7001
        const val REQUEST_ADMIN = 7002
    }

    private var pendingVpnResult: MethodChannel.Result? = null
    private var pendingAdminResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        recordUnexpectedStop()
        ProtectionIntent.restoreIfWanted(this) // on by default until turned off with the password
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> result.success(status())
                "startProtection" -> {
                    ProtectionIntent.setWanted(this, true)
                    val consent = VpnService.prepare(this)
                    if (consent == null) {
                        startVpn()
                        result.success(true)
                    } else {
                        pendingVpnResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(consent, REQUEST_VPN)
                    }
                }
                "stopProtection" -> {
                    ProtectionIntent.setWanted(this, false) // the app only calls this after the password/PIN
                    startService(Intent(this, SteadfastVpnService::class.java).setAction(SteadfastVpnService.ACTION_STOP))
                    result.success(null)
                }
                "enableUninstallGuard" -> {
                    if (UninstallGuard.isActive(this)) {
                        result.success(true)
                    } else {
                        pendingAdminResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(UninstallGuard.enableIntent(this), REQUEST_ADMIN)
                    }
                }
                "removeUninstallGuard" -> {
                    UninstallGuard.removeSanctioned(this) // only after the password/PIN (Start over)
                    result.success(null)
                }
                "recentEvents" -> result.success(EventLog.recent(this, call.argument<Int>("limit") ?: 50))
                "logCheckin" -> {
                    EventLog.log(this, EventLog.USER_CHECKIN, mapOf("message" to call.argument<String>("message")))
                    result.success(null)
                }
                "openUsageAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    result.success(null)
                }
                "usageSummary" -> result.success(UsageReader.summary(this))
                "usageToday" -> result.success(UsageReader.todayByCategory(this))
                "configureBackend" -> {
                    Checkin.configure(
                        this,
                        call.argument<String>("url")!!,
                        call.argument<String>("deviceId")!!,
                        call.argument<String>("secret")!!,
                    )
                    result.success(null)
                }
                "setBlockedDomains" -> {
                    ParentRules.set(this, call.argument<List<String>>("domains") ?: emptyList())
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("FlutterActivity is a plain Activity; the result API is fine here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_ADMIN) {
            pendingAdminResult?.success(UninstallGuard.isActive(this))
            pendingAdminResult = null
            return
        }
        if (requestCode != REQUEST_VPN) return
        val granted = resultCode == RESULT_OK
        if (granted) startVpn()
        pendingVpnResult?.success(granted)
        pendingVpnResult = null
    }

    /**
     * A killed process (force stop, reinstall, OEM battery saver) never gets to log "off".
     * If the log says the VPN was on but it isn't running now, record that it stopped.
     */
    private fun recordUnexpectedStop() {
        if (!SteadfastVpnService.isRunning && EventLog.lastVpnState(this) == "on") {
            EventLog.log(this, EventLog.VPN_STATE_CHANGED, mapOf("state" to "off", "reason" to "stopped_unexpectedly"))
        }
    }

    private fun startVpn() {
        startService(Intent(this, SteadfastVpnService::class.java).setAction(SteadfastVpnService.ACTION_START))
    }

    private fun status(): Map<String, Any> {
        val startOfDay = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        return mapOf(
            "platform" to "android",
            "vpnOn" to SteadfastVpnService.isRunning,
            "usageAccess" to UsageReader.hasAccess(this),
            "uninstallGuard" to UninstallGuard.isActive(this),
            "flaggedToday" to EventLog.countSince(this, EventLog.FLAGGED_DOMAIN, startOfDay),
            "privateDnsStrict" to privateDnsStrict(),
        )
    }

    /** Private DNS set to a specific hostname can send lookups around the VPN (PLATFORM-QUIRKS A-6). */
    private fun privateDnsStrict(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
        val cm = getSystemService(ConnectivityManager::class.java)
        @Suppress("DEPRECATION")
        return cm.allNetworks.any { cm.getLinkProperties(it)?.privateDnsServerName != null }
    }
}
