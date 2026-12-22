import Foundation

struct Letter {
    let value: String
    let alternatives: [String]
    init(_ value: String, _ alternatives: [String] = []) {
        self.value = value
        self.alternatives = alternatives
    }
}

struct KeyboardLayout {
    let id: String
    let name: String
    let arabicName: String
    let rows: [[Letter]]
    let hasCase: Bool
    var displayName: String { Locale.current.languageCode == "ar" ? arabicName : name }

    private static let latinAlternatives: [String: [String]] = [
        "a": ["à","á","â","ä","ã","å","æ"], "c": ["ç","č","ć"],
        "e": ["é","è","ê","ë"], "i": ["í","ì","î","ï","ı"],
        "n": ["ñ","ń"], "o": ["ó","ò","ô","ö","õ","ø","œ","ő"],
        "s": ["ş","š","ß"], "u": ["ú","ù","û","ü","ű"],
        "y": ["ý","ÿ"], "z": ["ž","ź","ż"], "g": ["ğ"]
    ]
    private static func latin(_ id: String, _ name: String, _ ar: String, _ rows: [String]) -> KeyboardLayout {
        KeyboardLayout(id: id, name: name, arabicName: ar, rows: rows.map { row in
            row.map { char in
                let value = String(char)
                return Letter(value, latinAlternatives[value] ?? [])
            }
        }, hasCase: true)
    }
    static let all: [KeyboardLayout] = [
        KeyboardLayout(id: "yez", name: "Ezidi", arabicName: "إيزيدي", rows: [
            ["𐺜","𐺙","𐺛","𐺘","𐺗","𐺧","𐺦","𐺊","𐺉","𐺆","𐺇","𐺈"].map { Letter($0) },
            [Letter("𐺒"),Letter("𐺑"),Letter("𐺨",["𐺌"]),Letter("𐺁"),Letter("𐺠",["𐺰"]),Letter("𐺀"),Letter("𐺄"),Letter("𐺢"),Letter("𐺡"),Letter("𐺝"),Letter("𐺞",["𐺟"])],
            [Letter("𐺩",["𐺱"]),Letter("𐺍",["𐺎"]),Letter("𐺐"),Letter("𐺕"),Letter("𐺏"),Letter("𐺋"),Letter("𐺂",["𐺃"]),Letter("𐺣"),Letter("𐺥",["𐺤"])]
        ], hasCase: false),
        KeyboardLayout(id: "ar", name: "العربية", arabicName: "العربية", rows: [
            "ض ص ث ق ف غ ع ه خ ح ج".split(separator: " ").map{Letter(String($0))},
            [Letter("ش"),Letter("س"),Letter("ي",["ى","ئ"]),Letter("ب"),Letter("ل"),Letter("ا",["أ","إ","آ"]),Letter("ت"),Letter("ن"),Letter("م"),Letter("ك"),Letter("ط")],
            [Letter("ذ"),Letter("ء"),Letter("ؤ"),Letter("ر"),Letter("ى",["ي","ئ"]),Letter("ة"),Letter("و"),Letter("ز"),Letter("ظ"),Letter("د")]
        ], hasCase: false),
        latin("de","Deutsch","الألمانية",["qwertzuiopü","asdfghjklöä","yxcvbnmß"]),
        latin("de-qwerty","Deutsch (QWERTY)","الألمانية (QWERTY)",["qwertyuiopü","asdfghjklöä","zxcvbnmß"]),
        latin("en","English","الإنجليزية",["qwertyuiop","asdfghjkl","zxcvbnm"]),
        latin("tr","Türkçe","التركية",["qwertyuıopğü","asdfghjklşi","zxcvbnmöç"]),
        latin("fr","Français (QWERTZ)","الفرنسية (QWERTZ)",["qwertzuiop","asdfghjkl","yxcvbnm"]),
        latin("hu","Magyar (QWERTY)","المجرية (QWERTY)",["qwertyuiopőú","asdfghjkléá","zxcvbnmöü"]),
        latin("nl","Nederlands","الهولندية",["qwertyuiop","asdfghjkl","zxcvbnm"])
    ]
}
