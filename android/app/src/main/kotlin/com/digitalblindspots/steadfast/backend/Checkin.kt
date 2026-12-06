package com.digitalblindspots.steadfast.backend

import android.content.Context
import android.util.Log
import com.digitalblindspots.steadfast.events.EventLog
import com.digitalblindspots.steadfast.vpn.SteadfastVpnService
import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

/**
 * Sends the heartbeat and new events to the backend's `ingest` endpoint, straight from native code
 * so partner alerts don't depend on the app being open. Authenticated by the device secret the
 * app received from `registerDevice` (stored only here, in this app's private preferences).
 *
 * Only events already in EventLog are sent, and the backend drops anything not on
 * ARCHITECTURE's list, so this adds no new data.
 */
object Checkin {
    private const val TAG = "SteadfastCheckin"
    private const val PREFS = "steadfast_backend"
    private const val HEARTBEAT_MINUTES = 15L
    private const val TIMEOUT_MS = 10_000

    private val executor = Executors.newSingleThreadScheduledExecutor()
    private var pending: ScheduledFuture<*>? = null
    private var heartbeat: ScheduledFuture<*>? = null

    fun configure(ctx: Context, url: String, deviceId: String, secret: String) {
        prefs(ctx).edit()
            .putString("url", url)
            .putString("deviceId", deviceId)
            .putString("secret", secret)
            .apply()
        sendSoon(ctx, 0)
    }

    fun isConfigured(ctx: Context): Boolean = prefs(ctx).getString("secret", null) != null

    /** Coalesces bursts (several flagged lookups, on then off) into one request. */
    @Synchronized
    fun sendSoon(ctx: Context, delayMs: Long = 3_000) {
        if (!isConfigured(ctx)) return
        if (pending?.isDone == false) return
        val app = ctx.applicationContext
        pending = executor.schedule({ send(app) }, delayMs, TimeUnit.MILLISECONDS)
    }

    /**
     * Sends right away and calls [done] afterwards, for callers that may be killed soon after
     * (uninstall protection being turned off, which usually comes right before an uninstall).
     */
    fun sendNow(ctx: Context, done: () -> Unit) {
        val app = ctx.applicationContext
        executor.execute {
            try {
                send(app)
            } finally {
                done()
            }
        }
    }

    /** While the VPN runs, check in every 15 minutes so a partner can tell the phone is alive. */
    @Synchronized
    fun startHeartbeat(ctx: Context) {
        if (heartbeat?.isDone == false) return
        val app = ctx.applicationContext
        heartbeat = executor.scheduleWithFixedDelay({ send(app) }, 0, HEARTBEAT_MINUTES, TimeUnit.MINUTES)
    }

    @Synchronized
    fun stopHeartbeat() {
        heartbeat?.cancel(false)
        heartbeat = null
    }

    /** One check-in. Runs on the executor thread; safe to call again after a failure. */
    private fun send(ctx: Context) {
        val p = prefs(ctx)
        val url = p.getString("url", null) ?: return
        val deviceId = p.getString("deviceId", null) ?: return
        val secret = p.getString("secret", null) ?: return
        val since = p.getLong("lastSentAt", 0L)
        // `>=` so an event sharing a millisecond isn't skipped; the backend ignores repeats.
        val events = EventLog.since(ctx, since).take(200)
        val body = JSONObject()
            .put("deviceId", deviceId)
            .put("secret", secret)
            .put("protectionOn", SteadfastVpnService.isRunning)
            .put("events", JSONArray(events.map { JSONObject(it) }))
        try {
            val conn = URL(url).openConnection() as HttpURLConnection
            conn.requestMethod = "POST"
            conn.connectTimeout = TIMEOUT_MS
            conn.readTimeout = TIMEOUT_MS
            conn.doOutput = true
            conn.setRequestProperty("Content-Type", "application/json")
            conn.outputStream.use { it.write(body.toString().toByteArray()) }
            val code = conn.responseCode
            if (code == 200) {
                val newest = events.maxOfOrNull { (it["at"] as? Long) ?: 0L } ?: since
                p.edit().putLong("lastSentAt", maxOf(since, newest)).apply()
            } else {
                Log.w(TAG, "check-in answered HTTP $code")
            }
        } catch (e: IOException) {
            Log.w(TAG, "check-in failed: ${e.message}") // retried on the next event or heartbeat
        }
    }

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
