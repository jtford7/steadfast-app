package com.digitalblindspots.steadfast.vpn

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService

/**
 * Protection is on by default: it stays "wanted" from setup until someone turns it off in the app
 * with the partner's password (or the parent PIN). While wanted, it comes back after a reboot, an
 * app update or reinstall, and whenever the app opens.
 */
object ProtectionIntent {
    private const val PREFS = "steadfast_protection"

    fun setWanted(ctx: Context, wanted: Boolean) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean("wanted", wanted).apply()
    }

    fun isWanted(ctx: Context): Boolean =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean("wanted", false)

    /** Starts the VPN if it's wanted, not running, and the user already allowed it once. */
    fun restoreIfWanted(ctx: Context) {
        if (!isWanted(ctx) || SteadfastVpnService.isRunning) return
        if (VpnService.prepare(ctx) != null) return // consent was revoked; the app will ask again
        ctx.startService(Intent(ctx, SteadfastVpnService::class.java).setAction(SteadfastVpnService.ACTION_START))
    }
}

/** Brings protection back after a reboot or an app update (declared in AndroidManifest.xml). */
class ProtectionRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> ProtectionIntent.restoreIfWanted(ctx)
        }
    }
}
