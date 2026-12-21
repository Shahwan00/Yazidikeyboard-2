// SPDX-License-Identifier: GPL-3.0-only
package helium314.keyboard.latin.utils

import helium314.keyboard.keyboard.Key
import helium314.keyboard.keyboard.internal.KeySpecParser
import helium314.keyboard.keyboard.internal.KeyboardParams
import helium314.keyboard.keyboard.internal.PopupKeySpec
import helium314.keyboard.keyboard.internal.keyboard_parser.floris.KeyCode
import helium314.keyboard.keyboard.internal.keyboard_parser.floris.KeyLabel.rtlLabel
import helium314.keyboard.keyboard.internal.keyboard_parser.floris.PopupSet
import helium314.keyboard.latin.common.Constants.Separators

const val POPUP_KEYS_NUMBER = "number"
private const val POPUP_KEYS_LANGUAGE_PRIORITY = "language_priority"
const val POPUP_KEYS_LAYOUT = "layout"
private const val POPUP_KEYS_SYMBOLS = "symbols"
private const val POPUP_KEYS_LANGUAGE = "language"
const val POPUP_KEYS_LABEL_DEFAULT = POPUP_KEYS_NUMBER + Separators.KV + true + Separators.ENTRY + POPUP_KEYS_LANGUAGE_PRIORITY +
        Separators.KV + false + Separators.ENTRY + POPUP_KEYS_LAYOUT + Separators.KV + true + Separators.ENTRY +
        POPUP_KEYS_SYMBOLS + Separators.KV + true + Separators.ENTRY + POPUP_KEYS_LANGUAGE + Separators.KV + false
const val POPUP_KEYS_ORDER_DEFAULT = POPUP_KEYS_LANGUAGE_PRIORITY + Separators.KV + true + Separators.ENTRY + POPUP_KEYS_NUMBER +
        Separators.KV + true + Separators.ENTRY + POPUP_KEYS_SYMBOLS + Separators.KV + true + Separators.ENTRY +
        POPUP_KEYS_LAYOUT + Separators.KV + true + Separators.ENTRY + POPUP_KEYS_LANGUAGE + Separators.KV + true

private val allPopupKeyTypes = listOf(POPUP_KEYS_NUMBER, POPUP_KEYS_LAYOUT, POPUP_KEYS_SYMBOLS, POPUP_KEYS_LANGUAGE, POPUP_KEYS_LANGUAGE_PRIORITY)

fun createPopupKeysArray(popupSet: PopupSet<*>?, params: KeyboardParams, label: String): Array<String>? {
    // often PopupKeys are empty, so we want to avoid unnecessarily creating sets
    val popupKeysDelegate = lazy { mutableSetOf<String>() }
    val popupKeys by popupKeysDelegate
    val types = if (params.mId.element.isAlphabet) params.mPopupKeyOrder else allPopupKeyTypes
    val letterKey = isAlphabetLetterKey(params, label)
    types.forEach { type ->
        when (type) {
            POPUP_KEYS_NUMBER -> popupSet?.numberLabel?.let { popupKeys.add(it) }
            POPUP_KEYS_LAYOUT -> popupSet?.getPopupKeyLabels(params)?.let { popupKeys.addAll(it) }
            POPUP_KEYS_SYMBOLS -> popupSet?.symbol?.takeUnless { letterKey }?.let { popupKeys.add(it) }
            POPUP_KEYS_LANGUAGE -> params.mLocaleKeyboardInfos.getPopupKeys(label)?.let { popupKeys.addAll(it) }
            POPUP_KEYS_LANGUAGE_PRIORITY -> params.mLocaleKeyboardInfos.getPriorityPopupKeys(label)?.let { popupKeys.addAll(it) }
        }
    }
    if (!popupKeysDelegate.isInitialized() || popupKeys.isEmpty())
        return null
    if (letterKey) {
        // Do not mix currency, punctuation or other printable symbols with alphabet variants.
        // Keep real letters, combining marks, number shortcuts and intentional functional keys.
        popupKeys.removeAll { !isLetterPopupAllowed(it, params) }
        if (popupKeys.none { !isPopupDirective(it) })
            return null
    }
    val fco = popupKeys.firstOrNull { it.startsWith(Key.POPUP_KEYS_FIXED_COLUMN_ORDER) }
    if (fco != null && fco.substringAfter(Key.POPUP_KEYS_FIXED_COLUMN_ORDER).toIntOrNull() != popupKeys.size - 1) {
        val fcoExpected = popupKeys.size - popupKeys.count { it.startsWith("!") && it.endsWith("!") } - 1
        if (fco.substringAfter(Key.POPUP_KEYS_FIXED_COLUMN_ORDER).toIntOrNull() != fcoExpected)
            popupKeys.remove(fco) // maybe rather adjust the number instead of remove?
    }
    if (popupKeys.size > 1 && (label == "(" || label == ")")) { // add fixed column order for that case (typically other variants of brackets / parentheses
        // not really fast, but no other way to add first in a LinkedHashSet
        val tmp = popupKeys.toList()
        popupKeys.clear()
        popupKeys.add("${Key.POPUP_KEYS_FIXED_COLUMN_ORDER}${tmp.size}")
        popupKeys.addAll(tmp)
    }
    // autoColumnOrder should be fine

    val array = popupKeys.toTypedArray()
    for (i in array.indices) {
        array[i] = transformLabel(array[i], params)
    }
    return array
}

fun getHintLabel(popupSet: PopupSet<*>?, params: KeyboardParams, label: String): String? {
    val hintLabel = getHintText(popupSet, params, label) ?: return null
    if (hintLabel in toolbarKeyStrings.values || hintLabel.isEmpty())
        return null // better show nothing instead of the toolbar key label

    return KeySpecParser.getLabel(transformLabel(hintLabel, params))
        // avoid e.g. !autoColumnOrder! as label
        //  this will avoid having labels on comma and period keys
        ?.takeIf { label -> !label.startsWith("!") || label.count { it == '!' } != 2 } // excluding the special labels
}

fun getHintIcon(popupSet: PopupSet<*>?, params: KeyboardParams, label: String): String? =
    KeySpecParser.getIconName(getHintText(popupSet, params, label))

private fun getHintText(popupSet: PopupSet<*>?, params: KeyboardParams, label: String): String? {
    val letterKey = isAlphabetLetterKey(params, label)
    fun allowed(spec: String) = !letterKey || isLetterPopupAllowed(spec, params)
    for (type in params.mPopupKeyHintOrder) {
        val hintLabel = when (type) {
            POPUP_KEYS_NUMBER -> popupSet?.numberLabel?.takeIf(::allowed)
            POPUP_KEYS_LAYOUT -> popupSet?.getPopupKeyLabels(params)?.firstOrNull(::allowed)
            POPUP_KEYS_SYMBOLS -> if (letterKey) null else popupSet?.symbol
            POPUP_KEYS_LANGUAGE -> params.mLocaleKeyboardInfos.getPopupKeys(label)?.firstOrNull(::allowed)
            POPUP_KEYS_LANGUAGE_PRIORITY -> params.mLocaleKeyboardInfos.getPriorityPopupKeys(label)?.firstOrNull(::allowed)
            else -> null
        }
        if (hintLabel != null) return hintLabel
    }
    return null
}

private fun isAlphabetLetterKey(params: KeyboardParams, label: String): Boolean {
    if (!params.mId.element.isAlphabet || label.isEmpty()) return false
    val text = KeySpecParser.getLabel(label) ?: return false
    var i = 0
    while (i < text.length) {
        val codePoint = text.codePointAt(i)
        if (Character.isLetter(codePoint) || codePoint in 0x10E80..0x10EA9) return true
        i += Character.charCount(codePoint)
    }
    return false
}

private fun isPopupDirective(spec: String): Boolean =
    spec.startsWith(Key.POPUP_KEYS_FIXED_COLUMN_ORDER) ||
        spec.startsWith(Key.POPUP_KEYS_AUTO_COLUMN_ORDER) ||
        spec == Key.POPUP_KEYS_HAS_LABELS || spec == "!needsDividers!" || spec == "!noPanelAutoPopupKey!"

private fun isPrintableSymbol(codePoint: Int): Boolean = when (Character.getType(codePoint)) {
    Character.CONNECTOR_PUNCTUATION.toInt(),
    Character.DASH_PUNCTUATION.toInt(),
    Character.START_PUNCTUATION.toInt(),
    Character.END_PUNCTUATION.toInt(),
    Character.INITIAL_QUOTE_PUNCTUATION.toInt(),
    Character.FINAL_QUOTE_PUNCTUATION.toInt(),
    Character.OTHER_PUNCTUATION.toInt(),
    Character.MATH_SYMBOL.toInt(),
    Character.CURRENCY_SYMBOL.toInt(),
    Character.MODIFIER_SYMBOL.toInt(),
    Character.OTHER_SYMBOL.toInt() -> true
    else -> false
}

private fun isLetterPopupAllowed(spec: String, params: KeyboardParams): Boolean {
    if (spec.isEmpty()) return false
    if (isPopupDirective(spec)) return true
    val transformed = transformLabel(spec, params)
    val code = KeySpecParser.getCode(transformed)
    if (code != KeyCode.MULTIPLE_CODE_POINTS)
        return code < 0 || !isPrintableSymbol(code)
    val text = KeySpecParser.getOutputText(transformed, code) ?: return true
    var i = 0
    while (i < text.length) {
        val codePoint = text.codePointAt(i)
        if (isPrintableSymbol(codePoint)) return false
        i += Character.charCount(codePoint)
    }
    return true
}

private fun transformLabel(label: String, params: KeyboardParams): String =
    if (label.startsWith("$$$")) { // currency keys, todo: handling is similar to textKeyData, could it be merged?
        if (label == "$$$") {
            if (params.mId.isPasswordInput) "$"
            else params.mLocaleKeyboardInfos.currencyKey.first
        } else {
            val index = label.substringAfter("$$$").toIntOrNull()
            if (index != null && index in 1..5)
                params.mLocaleKeyboardInfos.currencyKey.second[index - 1]
            else label
        }
    } else if (params.mId.subtype.isRtlSubtype) {
        label.rtlLabel(params)
    } else label

/** returns a list of enabled popup keys */
fun getEnabledPopupKeys(string: String): List<String> {
    return string.split(Separators.ENTRY).mapNotNull {
        val split = it.split(Separators.KV)
        if (split.last() == "true") split.first() else null
    }
}

// keep old label / icon, or switch to first found label or icon
// this is not really correct because it does not respect hint label order (fixing that is a little more effort)
fun findPopupHintLabelOrIcon(popupKeys: Array<PopupKeySpec>?, oldHintLabel: String?, oldHintIconName: String?): Pair<String?, String?> {
    if (popupKeys == null || (oldHintLabel == null && oldHintIconName == null)) return null to null
    if (oldHintLabel != null && popupKeys.any { it.mLabel == oldHintLabel }) return oldHintLabel to null
    if (oldHintIconName != null && popupKeys.any { it.mIconName == oldHintIconName }) return null to oldHintIconName
    val first = popupKeys.firstOrNull { it.mLabel != null || it.mIconName != null }
    return first?.mLabel to first?.mIconName
}
