package com.digitalblindspots.steadfast.vpn

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log
import com.digitalblindspots.steadfast.backend.Checkin
import com.digitalblindspots.steadfast.dns.Dns
import com.digitalblindspots.steadfast.dns.Doh
import com.digitalblindspots.steadfast.dns.FlagList
import com.digitalblindspots.steadfast.dns.Ipv4Udp
import com.digitalblindspots.steadfast.dns.ParentRules
import com.digitalblindspots.steadfast.dns.SafeSearch
import com.digitalblindspots.steadfast.dns.UdpPacket
import com.digitalblindspots.steadfast.events.EventLog
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * DNS-only, on-device VPN.
 *
 * Only the fake DNS address is routed into the tunnel, so ordinary traffic never touches
 * it (ARCHITECTURE rule 2). Each lookup goes to the family DNS over HTTPS (so the network can't
 * intercept it), search engines are pointed at their SafeSearch hosts, and the name is
 * flagged only if the filter refused it, it is a known bypass tool, or a parent blocked it
 * on a child's phone (rule 3). Every
 * other name is dropped from memory as soon as the reply goes back.
 */
class SteadfastVpnService : VpnService() {

    companion object {
        const val ACTION_START = "com.digitalblindspots.steadfast.START"
        const val ACTION_STOP = "com.digitalblindspots.steadfast.STOP"

        private const val TAG = "SteadfastVpn"
        private const val VPN_ADDRESS = "10.111.222.1"
        private const val DNS_ADDRESS = "10.111.222.2"
        private const val DNS_PORT = 53
        private const val TYPE_A = 1
        private const val TYPE_AAAA = 28

        @Volatile
        var isRunning = false
            private set
    }

    private var tun: ParcelFileDescriptor? = null
    private var pool: ExecutorService? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopProtection("user_stopped")
            return START_NOT_STICKY
        }
        startProtection()
        return START_STICKY
    }

    private fun startProtection() {
        if (tun != null) return
        val iface = Builder()
            .setSession("Steadfast protection")
            .addAddress(VPN_ADDRESS, 32)
            .addDnsServer(DNS_ADDRESS)
            .addRoute(DNS_ADDRESS, 32)
            .setBlocking(true)
            .establish()
        if (iface == null) {
            Log.w(TAG, "VPN not prepared; the app must call VpnService.prepare first")
            stopSelf()
            return
        }
        tun = iface
        pool = Executors.newFixedThreadPool(4)
        isRunning = true
        EventLog.log(this, EventLog.VPN_STATE_CHANGED, mapOf("state" to "on"))
        Checkin.startHeartbeat(this)
        Thread({ readLoop(iface) }, "steadfast-dns").start()
    }

    private fun readLoop(iface: ParcelFileDescriptor) {
        val input = FileInputStream(iface.fileDescriptor)
        val output = FileOutputStream(iface.fileDescriptor)
        val buf = ByteArray(32_767)
        while (isRunning) {
            val n = try {
                input.read(buf)
            } catch (e: IOException) {
                break // tunnel closed
            }
            if (n <= 0) continue
            val packet = Ipv4Udp.parse(buf, n) ?: continue
            if (packet.dstPort != DNS_PORT) continue
            pool?.execute { answer(packet, output) }
        }
    }

    private fun answer(query: UdpPacket, output: FileOutputStream) {
        val name = Dns.queryName(query.payload)
        val reply = when {
            name != null && FlagList.isBypassTool(name) -> {
                EventLog.flag(this, name, FlagList.CATEGORY_FILTER_BYPASS)
                Dns.nxdomain(query.payload)
            }
            name != null && ParentRules.isBlocked(this, name) -> {
                EventLog.flag(this, name, ParentRules.CATEGORY_PARENT_RULE)
                Dns.nxdomain(query.payload)
            }
            name != null && SafeSearch.targetFor(name) != null ->
                safeSearch(query.payload, SafeSearch.targetFor(name)!!)
            else -> (Doh.exchange(query.payload)?.also { resp ->
                if (name != null && Dns.isBlockedAnswer(resp)) {
                    EventLog.flag(this, name, FlagList.CATEGORY_ADULT_OR_MALWARE)
                }
            } ?: Dns.servfail(query.payload)) // fail closed: never fall back to unfiltered DNS
        } ?: return

        val back = Ipv4Udp.build(query.dstIp, query.srcIp, query.dstPort, query.srcPort, reply)
        try {
            synchronized(output) { output.write(back) }
        } catch (e: IOException) {
            // Tunnel closed while the lookup was in flight.
        }
    }

    /** Answers a search engine's name with the addresses of its SafeSearch host. */
    private fun safeSearch(query: ByteArray, target: String): ByteArray? {
        val type = Dns.queryType(query)
        // Only A/AAAA carry addresses; refuse HTTPS/SVCB records so browsers can't learn the real hosts.
        if (type != TYPE_A && type != TYPE_AAAA) return Dns.empty(query)
        val resp = Dns.withName(query, target)?.let { Doh.exchange(it) } ?: return Dns.servfail(query)
        return Dns.answer(query, type, Dns.addresses(resp, type))
    }

    private fun stopProtection(reason: String) {
        val iface = tun ?: run { stopSelf(); return }
        isRunning = false
        tun = null
        runCatching { iface.close() }
        pool?.shutdownNow()
        pool = null
        Checkin.stopHeartbeat()
        EventLog.log(this, EventLog.VPN_STATE_CHANGED, mapOf("state" to "off", "reason" to reason))
        stopSelf()
    }

    /** Called when the user turns the VPN off in system Settings or another VPN takes over. */
    override fun onRevoke() {
        stopProtection("revoked")
        super.onRevoke()
    }

    override fun onDestroy() {
        stopProtection("destroyed")
        super.onDestroy()
    }
}
