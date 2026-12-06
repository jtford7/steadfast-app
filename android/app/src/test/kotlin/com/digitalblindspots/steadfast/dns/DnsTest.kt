package com.digitalblindspots.steadfast.dns

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DnsTest {

    private fun query(name: String, id: Int = 0x1234): ByteArray {
        val out = mutableListOf<Byte>()
        fun u16(v: Int) { out += (v shr 8).toByte(); out += v.toByte() }
        u16(id); u16(0x0100); u16(1); u16(0); u16(0); u16(0)
        name.split(".").forEach { label -> out += label.length.toByte(); label.forEach { out += it.code.toByte() } }
        out += 0
        u16(1); u16(1) // type A, class IN
        return out.toByteArray()
    }

    /** A reply to [q] with one A record pointing (via compression) at the question name. */
    private fun answer(q: ByteArray, ip: ByteArray): ByteArray {
        val r = q.toMutableList()
        r[2] = 0x81.toByte(); r[3] = 0x80.toByte()
        r[7] = 1 // ANCOUNT = 1
        r += listOf(0xC0.toByte(), 0x0C, 0, 1, 0, 1, 0, 0, 0, 60, 0, 4)
        r += ip.toList()
        return r.toByteArray()
    }

    @Test fun readsQueryName() {
        assertEquals("example.com", Dns.queryName(query("Example.COM")))
    }

    @Test fun rejectsTruncatedMessage() {
        assertEquals(null, Dns.queryName(byteArrayOf(0, 1, 2)))
    }

    @Test fun nxdomainKeepsIdAndSetsRcode() {
        val q = query("dns.google", id = 0xBEEF)
        val r = Dns.nxdomain(q)
        assertNotNull(r)
        r!!
        assertEquals(0xBE.toByte(), r[0])
        assertEquals(0xEF.toByte(), r[1])
        assertEquals(0x81.toByte(), r[2]) // QR + RD
        assertEquals(3, r[3].toInt() and 0x0F)
        assertEquals("dns.google", Dns.queryName(r))
    }

    @Test fun zeroAddressMeansBlocked() {
        val q = query("blocked.example")
        assertTrue(Dns.isBlockedAnswer(answer(q, byteArrayOf(0, 0, 0, 0))))
        assertFalse(Dns.isBlockedAnswer(answer(q, byteArrayOf(93, 184.toByte(), 216.toByte(), 34))))
    }

    @Test fun flagListMatchesSubdomainsOnly() {
        assertTrue(FlagList.isBypassTool("dns.google"))
        assertTrue(FlagList.isBypassTool("mozilla.cloudflare-dns.com"))
        assertFalse(FlagList.isBypassTool("notdns.google.example"))
        assertFalse(FlagList.isBypassTool("google.com"))
    }

    @Test fun ipv4UdpRoundTrip() {
        val payload = query("example.com")
        val src = byteArrayOf(10, 111, 222.toByte(), 2)
        val dst = byteArrayOf(10, 111, 222.toByte(), 1)
        val pkt = Ipv4Udp.build(src, dst, 53, 40000, payload)
        val parsed = Ipv4Udp.parse(pkt, pkt.size)
        assertNotNull(parsed)
        parsed!!
        assertArrayEquals(src, parsed.srcIp)
        assertArrayEquals(dst, parsed.dstIp)
        assertEquals(53, parsed.srcPort)
        assertEquals(40000, parsed.dstPort)
        assertArrayEquals(payload, parsed.payload)
    }

    @Test fun ipv4HeaderChecksumVerifies() {
        val pkt = Ipv4Udp.build(byteArrayOf(1, 2, 3, 4), byteArrayOf(5, 6, 7, 8), 53, 1234, byteArrayOf(1, 2, 3))
        var sum = 0L
        for (i in 0 until 20 step 2) sum += ((pkt[i].toInt() and 0xFF) shl 8) or (pkt[i + 1].toInt() and 0xFF)
        while (sum shr 16 != 0L) sum = (sum and 0xFFFF) + (sum shr 16)
        assertEquals(0xFFFF, sum.toInt())
    }

    @Test fun readsQueryType() {
        assertEquals(1, Dns.queryType(query("example.com")))
    }

    @Test fun servfailAndEmptyKeepTheQuestion() {
        val q = query("example.com", id = 0x0102)
        assertEquals(2, Dns.servfail(q)!![3].toInt() and 0x0F)
        val e = Dns.empty(q)!!
        assertEquals(0, e[3].toInt() and 0x0F)
        assertEquals(0, e[7].toInt()) // no answers
        assertEquals("example.com", Dns.queryName(e))
    }

    @Test fun rewritesTheQuestionName() {
        val q = query("www.google.com", id = 0x0A0B)
        val r = Dns.withName(q, "forcesafesearch.google.com")!!
        assertEquals("forcesafesearch.google.com", Dns.queryName(r))
        assertEquals(0x0A.toByte(), r[0])
        assertEquals(1, Dns.queryType(r))
    }

    @Test fun answersTheOriginalNameWithTheTargetsAddresses() {
        val target = query("forcesafesearch.google.com")
        val upstream = answer(target, byteArrayOf(216.toByte(), 239.toByte(), 38, 120))
        val addrs = Dns.addresses(upstream, 1)
        assertEquals(1, addrs.size)
        val q = query("www.google.com", id = 0x7777)
        val r = Dns.answer(q, 1, addrs)!!
        assertEquals("www.google.com", Dns.queryName(r))
        assertEquals(1, r[7].toInt()) // one answer
        assertArrayEquals(byteArrayOf(216.toByte(), 239.toByte(), 38, 120), Dns.addresses(r, 1).single())
        assertFalse(Dns.isBlockedAnswer(r))
    }

    @Test fun safeSearchCoversGoogleBingAndDuckDuckGo() {
        assertEquals("forcesafesearch.google.com", SafeSearch.targetFor("www.google.com"))
        assertEquals("forcesafesearch.google.com", SafeSearch.targetFor("google.co.uk"))
        assertEquals("forcesafesearch.google.com", SafeSearch.targetFor("www.google.com.au"))
        assertEquals("strict.bing.com", SafeSearch.targetFor("www.bing.com"))
        assertEquals("safe.duckduckgo.com", SafeSearch.targetFor("duckduckgo.com"))
        // Other Google services and lookalikes are left alone.
        assertEquals(null, SafeSearch.targetFor("mail.google.com"))
        assertEquals(null, SafeSearch.targetFor("forcesafesearch.google.com"))
        assertEquals(null, SafeSearch.targetFor("google.com.evil.example"))
    }
}
