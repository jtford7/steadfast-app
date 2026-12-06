package com.digitalblindspots.steadfast.dns

/**
 * Minimal IPv4/UDP handling for the DNS-only tunnel.
 *
 * The VPN routes exactly one address (the fake DNS server), so every packet we read is
 * a UDP DNS query to it. Anything else is ignored. No other traffic ever enters the tunnel.
 */
class UdpPacket(
    val srcIp: ByteArray,
    val dstIp: ByteArray,
    val srcPort: Int,
    val dstPort: Int,
    val payload: ByteArray,
)

object Ipv4Udp {
    private const val PROTO_UDP = 17

    fun parse(buf: ByteArray, len: Int): UdpPacket? {
        if (len < 28) return null
        if ((buf[0].toInt() shr 4) and 0xF != 4) return null
        val ihl = (buf[0].toInt() and 0xF) * 4
        if (buf[9].toInt() and 0xFF != PROTO_UDP) return null
        val totalLen = minOf(u16(buf, 2), len)
        if (totalLen < ihl + 8) return null
        val udpLen = u16(buf, ihl + 4)
        val end = minOf(ihl + udpLen, totalLen)
        if (end < ihl + 8) return null
        return UdpPacket(
            srcIp = buf.copyOfRange(12, 16),
            dstIp = buf.copyOfRange(16, 20),
            srcPort = u16(buf, ihl),
            dstPort = u16(buf, ihl + 2),
            payload = buf.copyOfRange(ihl + 8, end),
        )
    }

    fun build(srcIp: ByteArray, dstIp: ByteArray, srcPort: Int, dstPort: Int, payload: ByteArray): ByteArray {
        val udpLen = 8 + payload.size
        val p = ByteArray(20 + udpLen)
        p[0] = 0x45
        put16(p, 2, p.size)
        put16(p, 6, 0x4000) // don't fragment
        p[8] = 64 // TTL
        p[9] = PROTO_UDP.toByte()
        srcIp.copyInto(p, 12)
        dstIp.copyInto(p, 16)
        put16(p, 10, checksum(p, 0, 20, 0))

        put16(p, 20, srcPort)
        put16(p, 22, dstPort)
        put16(p, 24, udpLen)
        payload.copyInto(p, 28)
        // UDP checksum over the pseudo-header + UDP segment. 0 would also be legal on IPv4.
        var pseudo = 0L
        pseudo += u16(p, 12) + u16(p, 14) + u16(p, 16) + u16(p, 18)
        pseudo += PROTO_UDP + udpLen
        val sum = checksum(p, 20, udpLen, pseudo)
        put16(p, 26, if (sum == 0) 0xFFFF else sum)
        return p
    }

    private fun checksum(b: ByteArray, off: Int, len: Int, initial: Long): Int {
        var sum = initial
        var i = off
        while (i + 1 < off + len) {
            sum += u16(b, i)
            i += 2
        }
        if (i < off + len) sum += (b[i].toInt() and 0xFF) shl 8
        while (sum shr 16 != 0L) sum = (sum and 0xFFFF) + (sum shr 16)
        return (sum.inv() and 0xFFFF).toInt()
    }
}

internal fun u16(b: ByteArray, off: Int): Int =
    ((b[off].toInt() and 0xFF) shl 8) or (b[off + 1].toInt() and 0xFF)

internal fun put16(b: ByteArray, off: Int, v: Int) {
    b[off] = (v shr 8).toByte()
    b[off + 1] = v.toByte()
}
