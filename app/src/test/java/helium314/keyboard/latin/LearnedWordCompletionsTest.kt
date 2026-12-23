// SPDX-License-Identifier: GPL-3.0-only
package helium314.keyboard.latin

import java.util.Locale
import org.junit.Assert.*
import org.junit.Test

class LearnedWordCompletionsTest {
    private val ezidi = Locale.forLanguageTag("yez")
    private val en = Locale.ENGLISH
    private val ar = Locale.forLanguageTag("ar")

    @Test fun firstUseAndSupplementaryScript() {
        val history = LearnedWordCompletions()
        val word = "𐺩𐺏𐺨𐺋𐺨"
        history.remember(ezidi, word)
        assertEquals(listOf(word), history.complete(ezidi, "𐺩"))
        assertTrue(history.complete(ezidi, word).isEmpty())
    }

    @Test fun separateLanguagesAndCaseInsensitivePrefix() {
        val history = LearnedWordCompletions()
        history.remember(en, "Hello")
        history.remember(ar, "مرحبا")
        assertEquals(listOf("Hello"), history.complete(en, "h"))
        assertEquals(listOf("مرحبا"), history.complete(ar, "م"))
        assertTrue(history.complete(en, "م").isEmpty())
        assertTrue(history.complete(ar, "h").isEmpty())
    }

    @Test fun ignoresNonWordsAndEmptyPrefix() {
        val history = LearnedWordCompletions()
        listOf("https://example.com", "name@example.com", "1234", "A", "😊").forEach { history.remember(en, it) }
        assertTrue(history.complete(en, "h").isEmpty())
        assertTrue(history.complete(en, "n").isEmpty())
        assertTrue(history.complete(en, "1").isEmpty())
        assertTrue(history.complete(en, "").isEmpty())
    }

    @Test fun recentWordsFirstAndBounded() {
        val history = LearnedWordCompletions(2)
        history.remember(en, "hello")
        history.remember(en, "help")
        history.remember(en, "hero")
        assertEquals(listOf("hero", "help"), history.complete(en, "he"))
        history.remember(en, "help")
        assertEquals(listOf("help", "hero"), history.complete(en, "he"))
    }

    @Test fun arabicSuggestionsStayInArabic() {
        val history = LearnedWordCompletions()
        assertFalse(LearnedWordCompletions.isSuggestionAllowed(ar, "Bshie"))
        assertFalse(LearnedWordCompletions.isSuggestionAllowed(ar, "hello"))
        assertFalse(LearnedWordCompletions.isSuggestionAllowed(ar, "𐺩𐺏𐺨𐺋𐺨"))
        assertTrue(LearnedWordCompletions.isSuggestionAllowed(ar, "نجحنا"))
        assertTrue(LearnedWordCompletions.isSuggestionAllowed(ar, "😊"))
        assertTrue(LearnedWordCompletions.isSuggestionAllowed(ar, "123"))
        assertFalse(LearnedWordCompletions.isSuggestionAllowed(en, "Bshie"))
        assertTrue(LearnedWordCompletions.isSuggestionAllowed(ezidi, "𐺩𐺏𐺨𐺋𐺨"))
        history.remember(ar, "Bshie")
        assertTrue(history.complete(ar, "B").isEmpty())
        history.remember(ar, "نجحنا")
        assertEquals(listOf("نجحنا"), history.complete(ar, "ن"))
    }

    @Test fun blockedWordIsNeverAnAutomaticSuggestion() {
        val history = LearnedWordCompletions()
        val de = Locale.GERMAN
        for (locale in listOf(ar, en, de, ezidi)) {
            for (word in listOf("Bshie", "BSHIE", "bshie", " Bshie ")) {
                assertTrue(LearnedWordCompletions.isBlockedSuggestion(word))
                assertFalse(LearnedWordCompletions.isSuggestionAllowed(locale, word))
                history.remember(locale, word)
                assertTrue(history.complete(locale, "b").isEmpty())
            }
        }
        assertFalse(LearnedWordCompletions.isBlockedSuggestion("Bshine"))
        history.remember(de, "Buch")
        assertEquals(listOf("Buch"), history.complete(de, "B"))
    }

    @Test fun forgetAndClear() {
        val history = LearnedWordCompletions()
        history.remember(en, "hello")
        history.remember(ar, "مرحبا")
        history.forget("hello")
        assertTrue(history.complete(en, "h").isEmpty())
        history.clear()
        assertTrue(history.complete(ar, "م").isEmpty())
    }
}
