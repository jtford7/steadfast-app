package com.digitalblindspots.steadfast.dns

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ParentRulesTest {
    private val youtube = setOf("youtube.com", "youtu.be", "youtube-nocookie.com")

    @Test
    fun blocksTheDomainAndItsSubdomains() {
        assertTrue(ParentRules.matches("youtube.com", youtube))
        assertTrue(ParentRules.matches("www.youtube.com", youtube))
        assertTrue(ParentRules.matches("m.youtube.com", youtube))
        assertTrue(ParentRules.matches("youtu.be", youtube))
    }

    @Test
    fun leavesYouTubeKidsAndLookalikesAlone() {
        assertFalse(ParentRules.matches("www.youtubekids.com", youtube))
        assertFalse(ParentRules.matches("notyoutube.com", youtube))
        assertFalse(ParentRules.matches("youtube.com.example.org", youtube))
    }
}
