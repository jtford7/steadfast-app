package com.digitalblindspots.steadfast.admin

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import com.digitalblindspots.steadfast.backend.Checkin
import com.digitalblindspots.steadfast.events.EventLog

/**
 * Uninstall protection. Android won't uninstall an app while it's an active device admin, so to
 * delete Steadfast someone first has to turn this off in Settings, and turning it off tells the
 * partner (PLATFORM-QUIRKS A-3).
 *
 * It asks for no policies: it never locks, wipes, or restricts the phone. Turning it off is always
 * possible, as Android requires. The point is that it can't happen quietly.
 */
object UninstallGuard {
    private const val PREFS = "steadfast_admin"
    private const val SANCTIONED = "removalSanctioned"

    fun component(ctx: Context) = ComponentName(ctx, UninstallGuardReceiver::class.java)

    fun isActive(ctx: Context): Boolean =
        ctx.getSystemService(DevicePolicyManager::class.java).isAdminActive(component(ctx))

    /** The system screen that asks the user to turn it on. */
    fun enableIntent(ctx: Context): Intent =
        Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN)
            .putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, component(ctx))
            .putExtra(
                DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                "Steadfast can't be deleted while this is on. Turning it off is always allowed, " +
                    "and your partner is told. Steadfast never locks, wipes or changes your phone.",
            )

    /**
     * Turns it off without alerting anyone. Only for "Start over", which the app allows only after
     * the lock password or parent PIN.
     */
    fun removeSanctioned(ctx: Context) {
        if (!isActive(ctx)) return
        prefs(ctx).edit().putBoolean(SANCTIONED, true).commit()
        ctx.getSystemService(DevicePolicyManager::class.java).removeActiveAdmin(component(ctx))
    }

    /** True once if the removal in progress was [removeSanctioned]; clears the mark. */
    internal fun consumeSanctioned(ctx: Context): Boolean {
        val p = prefs(ctx)
        val sanctioned = p.getBoolean(SANCTIONED, false)
        if (sanctioned) p.edit().remove(SANCTIONED).commit()
        return sanctioned
    }

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}

class UninstallGuardReceiver : DeviceAdminReceiver() {

    /** Shown by Android in the "turn off?" dialog, before the user confirms. */
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence =
        "If you turn this off, Steadfast can be deleted, and your accountability partner will be told."

    override fun onDisabled(context: Context, intent: Intent) {
        if (UninstallGuard.consumeSanctioned(context)) return
        EventLog.log(context, EventLog.TAMPER_DETECTED, mapOf("kind" to KIND_DISABLED))
        // Uninstalling is usually the next step and kills this process, so don't wait for the
        // usual 3-second batch: send now, and keep the receiver alive until it's done.
        val pending = goAsync()
        Checkin.sendNow(context) { pending.finish() }
    }

    companion object {
        const val KIND_DISABLED = "uninstall_protection_off"
    }
}
