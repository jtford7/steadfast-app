package com.digitalblindspots.steadfast.dns

/**
 * Names Steadfast flags on the device.
 *
 * Adult and malware sites are NOT listed here: the upstream family DNS refuses them and
 * [Dns.isBlockedAnswer] detects that. This list covers what a family DNS can't see:
 * public DNS-over-HTTPS endpoints a browser could use to go around the filter.
 */
object FlagList {
    const val CATEGORY_ADULT_OR_MALWARE = "adult_or_malware"
    const val CATEGORY_FILTER_BYPASS = "filter_bypass"

    private val bypassHosts = setOf(
        "dns.google",
        "cloudflare-dns.com",
        "mozilla.cloudflare-dns.com",
        "doh.opendns.com",
        "dns.quad9.net",
        "dns.nextdns.io",
        "dns.adguard-dns.com",
    )

    fun isBypassTool(name: String): Boolean =
        bypassHosts.any { name == it || name.endsWith(".$it") }
}
