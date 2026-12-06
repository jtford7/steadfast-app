package com.digitalblindspots.steadfast.dns

/**
 * Forces SafeSearch by answering search engines' names with their official SafeSearch hosts,
 * the same way school and family networks do:
 * - Google: forcesafesearch.google.com (support.google.com/websearch/answer/186669)
 * - Bing: strict.bing.com
 * - DuckDuckGo: safe.duckduckgo.com
 */
object SafeSearch {
    private val google = Regex("""^(www\.)?google\.(com|[a-z]{2}|co\.[a-z]{2}|com\.[a-z]{2})$""")

    /** The host whose address should answer [name], or null to leave it alone. */
    fun targetFor(name: String): String? = when {
        google.matches(name) -> "forcesafesearch.google.com"
        name == "bing.com" || name == "www.bing.com" -> "strict.bing.com"
        name == "duckduckgo.com" || name == "www.duckduckgo.com" -> "safe.duckduckgo.com"
        else -> null
    }
}
