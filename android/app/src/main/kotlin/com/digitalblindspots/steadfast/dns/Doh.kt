package com.digitalblindspots.steadfast.dns

import android.util.Log
import java.io.IOException
import java.net.URL
import javax.net.ssl.HttpsURLConnection

/**
 * DNS-over-HTTPS to Cloudflare for Families (RFC 8484). Plain DNS on port 53 can be intercepted
 * and answered by routers or ISPs without ever reaching the filter (PLATFORM-QUIRKS A-14), so
 * every lookup goes over HTTPS. The endpoints are IP literals (their certificate covers them), so
 * reaching the filter never needs a DNS lookup of its own.
 */
object Doh {
    private const val TAG = "SteadfastDoh"
    private const val TIMEOUT_MS = 4_000
    private val endpoints = listOf("https://1.1.1.3/dns-query", "https://1.0.0.3/dns-query")

    /** The filter's reply to [query], or null if neither endpoint answered. */
    fun exchange(query: ByteArray): ByteArray? {
        for (endpoint in endpoints) {
            try {
                val conn = URL(endpoint).openConnection() as HttpsURLConnection
                conn.requestMethod = "POST"
                conn.connectTimeout = TIMEOUT_MS
                conn.readTimeout = TIMEOUT_MS
                conn.doOutput = true
                conn.setRequestProperty("Content-Type", "application/dns-message")
                conn.setRequestProperty("Accept", "application/dns-message")
                conn.outputStream.use { it.write(query) }
                if (conn.responseCode == 200) return conn.inputStream.use { it.readBytes() }
                Log.w(TAG, "$endpoint answered HTTP ${conn.responseCode}")
            } catch (e: IOException) {
                Log.w(TAG, "$endpoint failed: ${e.message}")
            }
        }
        return null
    }
}
