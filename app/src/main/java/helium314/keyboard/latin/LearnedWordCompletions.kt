// SPDX-License-Identifier: GPL-3.0-only
package helium314.keyboard.latin

import java.util.Locale

/**
 * Small, in-memory cache for exact-prefix completions of recently committed words.
 * Long-term learning remains the existing per-language user history dictionary.
 * No extra database, network access, or Android permissions are needed.
 */
internal class LearnedWordCompletions(private val capacity: Int = 256) {
    private val entries = LinkedHashSet<Pair<Locale, String>>()

    @Synchronized
    fun remember(locale: Locale, word: String) {
        if (capacity <= 0 || !isLearnableWord(word) || !isSuggestionAllowed(locale, word)) return
        val entry = locale to word
        entries.remove(entry)
        entries.add(entry)
        while (entries.size > capacity) {
            val iterator = entries.iterator()
            iterator.next()
            iterator.remove()
        }
    }

    @Synchronized
    fun complete(locale: Locale, prefix: String, limit: Int = 3): List<String> {
        if (prefix.isEmpty() || limit <= 0) return emptyList()
        return entries.toList().asReversed().asSequence()
            .filter { (language, word) ->
                language == locale && isSuggestionAllowed(locale, word) && word.length > prefix.length && word.startsWith(prefix, ignoreCase = true)
            }
            .map { it.second }
            .distinctBy { it.lowercase(locale) }
            .take(limit)
            .toList()
    }

    @Synchronized
    fun forget(word: String) {
        entries.removeAll { it.second.equals(word, ignoreCase = true) }
    }

    @Synchronized
    fun clear() {
        entries.clear()
    }

    companion object {
        // Explicit Yezidi Unicode ranges also support Android releases whose
        // Unicode data predates the addition of the script.
        fun isYezidiLetter(cp: Int): Boolean =
            cp in 0x10E80..0x10EA9 || cp in 0x10EB0..0x10EB1

        /** Arabic keyboard predictions should not mix in words written entirely in another script.
         * Leave emoji, digits, punctuation, and Arabic-containing words alone, and do not
         * restrict what the user can actually type or what other keyboard languages suggest. */
        /** Explicitly excluded from automatic suggestions in every language. */
        fun isBlockedSuggestion(word: CharSequence): Boolean =
            word.toString().trim().equals("Bshie", ignoreCase = true)

        fun isSuggestionAllowed(locale: Locale, word: String): Boolean {
            if (isBlockedSuggestion(word)) return false
            if (locale.language != "ar") return true
            var hasLetter = false
            var offset = 0
            while (offset < word.length) {
                val cp = Character.codePointAt(word, offset)
                if (Character.isLetter(cp) || isYezidiLetter(cp)) {
                    hasLetter = true
                    if (cp in 0x0600..0x06FF || cp in 0x0750..0x077F ||
                        cp in 0x0870..0x08FF || cp in 0xFB50..0xFDFF ||
                        cp in 0xFE70..0xFEFF || cp in 0x10EC0..0x10EFF)
                        return true
                }
                offset += Character.charCount(cp)
            }
            return !hasLetter
        }

        fun isLearnableWord(word: String): Boolean {
            var offset = 0
            var letters = 0
            while (offset < word.length) {
                val cp = Character.codePointAt(word, offset)
                val type = Character.getType(cp)
                when {
                    Character.isLetter(cp) || isYezidiLetter(cp) -> letters++
                    cp == 0x10EAB || cp == 0x10EAC ||
                        type == Character.NON_SPACING_MARK.toInt() ||
                        type == Character.COMBINING_SPACING_MARK.toInt() ||
                        cp == 0x27 || cp == 0x2019 -> {
                        if (letters == 0) return false
                    }
                    else -> return false // numbers, emails, URLs, emoji, separators
                }
                offset += Character.charCount(cp)
            }
            return letters >= 2 && word.length <= 48
        }
    }
}
