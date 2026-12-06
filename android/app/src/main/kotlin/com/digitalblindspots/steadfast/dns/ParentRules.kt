package com.digitalblindspots.steadfast.dns

import android.content.Context

/**
 * Domains a parent blocked on a child's phone (e.g. regular YouTube). Set from Flutter over the
 * channel and kept in this app's own preferences so the VPN can read them without Flutter running.
 */
object ParentRules {
    const val CATEGORY_PARENT_RULE = "parent_rule"

    private const val PREFS = "steadfast_rules"
    private const val KEY = "blocked_suffixes"

    @Volatile
    private var cached: Set<String>? = null

    fun set(ctx: Context, domains: List<String>) {
        val clean = domains.map { it.trim().lowercase().trimStart('.') }.filter { it.isNotEmpty() }.toSet()
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putStringSet(KEY, clean).apply()
        cached = clean
    }

    fun isBlocked(ctx: Context, name: String): Boolean {
        val set = cached ?: ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getStringSet(KEY, emptySet())!!.toSet().also { cached = it }
        return matches(name, set)
    }

    /** "youtube.com" blocks youtube.com and every subdomain, but not "notyoutube.com". */
    fun matches(name: String, suffixes: Set<String>): Boolean =
        suffixes.any { name == it || name.endsWith(".$it") }
}
