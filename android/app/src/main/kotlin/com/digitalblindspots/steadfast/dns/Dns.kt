package com.digitalblindspots.steadfast.dns

/** Just enough DNS message handling to name a query, refuse or rewrite it, or read a filter's verdict. */
object Dns {
    private const val HEADER = 12
    private const val TYPE_A = 1
    private const val TYPE_AAAA = 28

    /** The first question's name, lower-cased, e.g. "example.com". Null if malformed. */
    fun queryName(msg: ByteArray): String? {
        if (msg.size < HEADER || u16(msg, 4) < 1) return null
        val labels = mutableListOf<String>()
        var i = HEADER
        while (i < msg.size) {
            val len = msg[i].toInt() and 0xFF
            if (len == 0) return labels.joinToString(".").lowercase()
            if (len and 0xC0 != 0 || i + 1 + len > msg.size) return null // no compression in questions
            labels += String(msg, i + 1, len, Charsets.US_ASCII)
            i += 1 + len
        }
        return null
    }

    /** A reply to [query] saying the name does not exist (RCODE 3). */
    fun nxdomain(query: ByteArray): ByteArray? {
        val qEnd = questionEnd(query) ?: return null
        val r = query.copyOf(qEnd)
        r[2] = (0x80 or (query[2].toInt() and 0x01)).toByte() // QR=1, keep RD
        r[3] = 0x83.toByte() // RA=1, RCODE=NXDOMAIN
        put16(r, 4, 1)
        put16(r, 6, 0)
        put16(r, 8, 0)
        put16(r, 10, 0)
        return r
    }

    /**
     * True when the upstream family filter refused the name. Filters like Cloudflare for
     * Families answer blocked names with 0.0.0.0 (or ::). See PLATFORM-QUIRKS A-8.
     */
    fun isBlockedAnswer(resp: ByteArray): Boolean {
        if (resp.size < HEADER) return false
        val qd = u16(resp, 4)
        val an = u16(resp, 6)
        var i = HEADER
        repeat(qd) { i = skipName(resp, i) ?: return false; i += 4 }
        repeat(an) {
            i = skipName(resp, i) ?: return false
            if (i + 10 > resp.size) return false
            val type = u16(resp, i)
            val rdLen = u16(resp, i + 8)
            val rd = i + 10
            if (rd + rdLen > resp.size) return false
            val allZero = (rd until rd + rdLen).all { resp[it].toInt() == 0 }
            if (allZero && ((type == TYPE_A && rdLen == 4) || (type == TYPE_AAAA && rdLen == 16))) return true
            i = rd + rdLen
        }
        return false
    }

    /** The first question's type (1 = A, 28 = AAAA, 65 = HTTPS, ...). Null if malformed. */
    fun queryType(msg: ByteArray): Int? {
        val end = questionEnd(msg) ?: return null
        return u16(msg, end - 4)
    }

    /** A reply with no records and no error (NOERROR/NODATA), e.g. to refuse HTTPS records. */
    fun empty(query: ByteArray): ByteArray? = reply(query, rcode = 0)

    /** A reply saying the server failed (RCODE 2). Used when the filter can't be reached: fail closed. */
    fun servfail(query: ByteArray): ByteArray? = reply(query, rcode = 2)

    /** The same question as [query] but for [name] (keeps id, flags, type and class). */
    fun withName(query: ByteArray, name: String): ByteArray? {
        val qEnd = questionEnd(query) ?: return null
        val out = java.io.ByteArrayOutputStream()
        out.write(query, 0, HEADER)
        for (label in name.trimEnd('.').split('.')) {
            val bytes = label.toByteArray(Charsets.US_ASCII)
            if (bytes.isEmpty() || bytes.size > 63) return null
            out.write(bytes.size)
            out.write(bytes)
        }
        out.write(0)
        out.write(query, qEnd - 4, 4) // type + class
        val r = out.toByteArray()
        put16(r, 6, 0); put16(r, 8, 0); put16(r, 10, 0)
        return r
    }

    /** The rdata of every answer record of [type] in [resp] (e.g. the IPv4 addresses). */
    fun addresses(resp: ByteArray, type: Int): List<ByteArray> {
        if (resp.size < HEADER) return emptyList()
        val out = mutableListOf<ByteArray>()
        var i = HEADER
        repeat(u16(resp, 4)) { i = skipName(resp, i) ?: return out; i += 4 }
        repeat(u16(resp, 6)) {
            i = skipName(resp, i) ?: return out
            if (i + 10 > resp.size) return out
            val t = u16(resp, i)
            val rdLen = u16(resp, i + 8)
            val rd = i + 10
            if (rd + rdLen > resp.size) return out
            if (t == type) out += resp.copyOfRange(rd, rd + rdLen)
            i = rd + rdLen
        }
        return out
    }

    /** A reply to [query] answering its own name with [rdatas] of [type]. */
    fun answer(query: ByteArray, type: Int, rdatas: List<ByteArray>, ttl: Int = 300): ByteArray? {
        val head = reply(query, rcode = 0) ?: return null
        val out = java.io.ByteArrayOutputStream()
        out.write(head)
        for (rd in rdatas) {
            out.write(byteArrayOf(0xC0.toByte(), 0x0C)) // pointer to the question name
            out.write(byteArrayOf((type shr 8).toByte(), type.toByte(), 0, 1))
            out.write(byteArrayOf((ttl shr 24).toByte(), (ttl shr 16).toByte(), (ttl shr 8).toByte(), ttl.toByte()))
            out.write(byteArrayOf((rd.size shr 8).toByte(), rd.size.toByte()))
            out.write(rd)
        }
        val r = out.toByteArray()
        put16(r, 6, rdatas.size)
        return r
    }

    private fun reply(query: ByteArray, rcode: Int): ByteArray? {
        val qEnd = questionEnd(query) ?: return null
        val r = query.copyOf(qEnd)
        r[2] = (0x80 or (query[2].toInt() and 0x01)).toByte() // QR=1, keep RD
        r[3] = (0x80 or rcode).toByte() // RA=1
        put16(r, 4, 1)
        put16(r, 6, 0)
        put16(r, 8, 0)
        put16(r, 10, 0)
        return r
    }

    private fun questionEnd(msg: ByteArray): Int? {
        if (msg.size < HEADER) return null
        val end = skipName(msg, HEADER) ?: return null
        return if (end + 4 <= msg.size) end + 4 else null
    }

    private fun skipName(msg: ByteArray, start: Int): Int? {
        var i = start
        while (i < msg.size) {
            val len = msg[i].toInt() and 0xFF
            when {
                len == 0 -> return i + 1
                len and 0xC0 == 0xC0 -> return if (i + 2 <= msg.size) i + 2 else null
                else -> i += 1 + len
            }
        }
        return null
    }
}
