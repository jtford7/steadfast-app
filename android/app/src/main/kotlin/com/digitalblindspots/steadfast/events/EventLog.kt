package com.digitalblindspots.steadfast.events

import android.content.Context
import com.digitalblindspots.steadfast.backend.Checkin
import org.json.JSONObject
import java.io.File

/**
 * The on-device record of everything that may later be sent to a partner.
 *
 * Every type written here must appear in ARCHITECTURE.md's "Data that leaves the device"
 * list. Unflagged domains are never written: they are discarded in the VPN.
 */
object EventLog {
    const val FLAGGED_DOMAIN = "flagged_domain"
    const val VPN_STATE_CHANGED = "vpn_state_changed"
    const val USER_CHECKIN = "user_checkin"
    const val TAMPER_DETECTED = "tamper_detected"

    private const val FILE = "events.jsonl"
    private const val FLAG_REPEAT_WINDOW_MS = 60_000L
    private val lastFlagged = HashMap<String, Long>()

    @Synchronized
    fun log(ctx: Context, type: String, fields: Map<String, Any?> = emptyMap()) {
        val o = JSONObject().put("type", type).put("at", System.currentTimeMillis())
        fields.forEach { (k, v) -> o.put(k, v) }
        File(ctx.filesDir, FILE).appendText(o.toString() + "\n")
        Checkin.sendSoon(ctx) // partners hear about it without waiting for the next heartbeat
    }

    /** Browsers retry lookups constantly, so one visit logs once per minute at most. */
    @Synchronized
    fun flag(ctx: Context, domain: String, category: String) {
        val now = System.currentTimeMillis()
        val last = lastFlagged[domain]
        if (last != null && now - last < FLAG_REPEAT_WINDOW_MS) return
        lastFlagged[domain] = now
        log(ctx, FLAGGED_DOMAIN, mapOf("domain" to domain, "category" to category))
    }

    @Synchronized
    fun recent(ctx: Context, limit: Int): List<Map<String, Any?>> =
        readAll(ctx).takeLast(limit).reversed()

    @Synchronized
    fun countSince(ctx: Context, type: String, sinceMs: Long): Int =
        readAll(ctx).count { it["type"] == type && (it["at"] as? Long ?: 0L) >= sinceMs }

    /** Events at or after [sinceMs], oldest first (what the next check-in sends). */
    @Synchronized
    fun since(ctx: Context, sinceMs: Long): List<Map<String, Any?>> =
        readAll(ctx).filter { (it["at"] as? Long ?: 0L) >= sinceMs }

    /** The most recent "on"/"off" recorded for the VPN, or null if it never ran. */
    @Synchronized
    fun lastVpnState(ctx: Context): String? =
        readAll(ctx).lastOrNull { it["type"] == VPN_STATE_CHANGED }?.get("state") as? String

    private fun readAll(ctx: Context): List<Map<String, Any?>> {
        val f = File(ctx.filesDir, FILE)
        if (!f.exists()) return emptyList()
        return f.readLines().mapNotNull { line ->
            runCatching {
                val o = JSONObject(line)
                o.keys().asSequence().associateWith { k -> o.get(k) }
            }.getOrNull()
        }
    }
}
