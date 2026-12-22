import UIKit
import CoreText

final class KeyboardViewController: UIInputViewController {
    private let prefs = UserDefaults.standard
    private var enabled: [String] = ["yez"]
    private var activeID = "yez"
    private var symbols = false
    private var shifted = false
    private var shiftLocked = false
    private var lastShift: TimeInterval = 0
    private var showingLanguages = false
    private var alternatives: [String] = []
    private var root = UIStackView()
    private var heightConstraint: NSLayoutConstraint?
    private var yezidiFont: String?
    private var layout: KeyboardLayout {
        KeyboardLayout.all.first { $0.id == activeID } ?? KeyboardLayout.all[0]
    }
    private var ar: Bool { Locale.current.languageCode == "ar" }
    private func tr(_ en: String, _ arabic: String) -> String { ar ? arabic : en }

    override func viewDidLoad() {
        super.viewDidLoad()
        if let stored = prefs.stringArray(forKey: "enabledLayouts") {
            enabled = KeyboardLayout.all.map(\.id).filter { stored.contains($0) }
            if enabled.isEmpty { enabled = ["yez"] }
        }
        let storedActive = prefs.string(forKey: "activeLayout") ?? "yez"
        activeID = enabled.contains(storedActive) ? storedActive : enabled[0]
        if let url = Bundle.main.url(forResource: "NotoSerifYezidi-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            yezidiFont = "NotoSerifYezidi-Regular"
        }
        root.axis = .vertical
        root.spacing = 5
        root.semanticContentAttribute = .forceLeftToRight
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 5),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -5),
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4)
        ])
        let constraint = view.heightAnchor.constraint(equalToConstant: 265)
        constraint.priority = .defaultHigh
        constraint.isActive = true
        heightConstraint = constraint
        updateHeight()
        render()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateHeight()
    }

    private func updateHeight() {
        let desired: CGFloat = traitCollection.userInterfaceIdiom == .pad ? 312 : 265
        if heightConstraint?.constant != desired { heightConstraint?.constant = desired }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        render()
    }

    private func save() {
        prefs.set(enabled, forKey: "enabledLayouts")
        prefs.set(activeID, forKey: "activeLayout")
    }
    private func cycle() {
        guard enabled.count > 1 else {
            showingLanguages = true
            render()
            return
        }
        let current = enabled.firstIndex(of: activeID) ?? 0
        activeID = enabled[(current + 1) % enabled.count]
        resetLayout()
        save()
        render()
    }
    private func resetLayout() {
        symbols = false
        shifted = false
        shiftLocked = false
        alternatives = []
    }
    private func selectLanguage(_ id: String) {
        if !enabled.contains(id) { enabled.append(id) }
        activeID = id
        showingLanguages = false
        resetLayout()
        save()
        render()
    }
    private func toggleLanguage(_ id: String) {
        if enabled.contains(id) {
            guard enabled.count > 1 else { return }
            enabled.removeAll { $0 == id }
            if activeID == id { activeID = enabled[0]; resetLayout() }
        } else {
            enabled.append(id)
        }
        save()
        render()
    }
    private func type(_ value: String) {
        textDocumentProxy.insertText(value)
        if shifted && !shiftLocked { shifted = false; render() }
    }
    private func upper(_ value: String) -> String {
        if activeID == "tr" && value == "i" { return "İ" }
        if activeID == "tr" && value == "ı" { return "I" }
        return value.uppercased()
    }
    private func changeShift() {
        let now = Date().timeIntervalSince1970
        if shifted && !shiftLocked && now - lastShift < 0.4 { shiftLocked = true }
        else { shifted.toggle(); shiftLocked = false }
        lastShift = now
        render()
    }
    private func key(_ title: String, system: Bool = false, size: CGFloat = 21,
                     hint: String? = nil, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(.label, for: .normal)
        button.backgroundColor = system ? .tertiarySystemFill : .systemBackground
        button.layer.cornerRadius = 7
        button.titleLabel?.font = UIFont.systemFont(ofSize: size, weight: system ? .medium : .regular)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.45
        button.titleLabel?.lineBreakMode = .byClipping
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 1, bottom: 0, right: 1)
        if title.unicodeScalars.contains(where: { (0x10E80...0x10EBF).contains(Int($0.value)) }),
           let name = yezidiFont, let font = UIFont(name: name, size: size + 3) {
            button.titleLabel?.font = font
        }
        if let hint = hint {
            button.accessibilityHint = hint
        }
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }
    private func row() -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 4
        stack.distribution = .fill
        stack.semanticContentAttribute = .forceLeftToRight
        return stack
    }
    private func addRow(_ stack: UIStackView, keys: [(UIButton, CGFloat)]) {
        guard let first = keys.first else { return }
        for (button, width) in keys {
            stack.addArrangedSubview(button)
            if button !== first.0 {
                button.widthAnchor.constraint(equalTo: first.0.widthAnchor, multiplier: width / first.1).isActive = true
            }
        }
        root.addArrangedSubview(stack)
    }
    private func clear() {
        for v in root.arrangedSubviews { root.removeArrangedSubview(v); v.removeFromSuperview() }
    }
    private func makeLetter(_ letter: Letter) -> UIButton {
        let display = shifted && layout.hasCase ? upper(letter.value) : letter.value
        let chars = shifted && layout.hasCase ? letter.alternatives.map { upper($0) } : letter.alternatives
        let b = key(display, hint: chars.isEmpty ? nil : tr("Hold for alternate letters", "اضغط مطولاً للحروف البديلة")) { [weak self] in
            self?.type(display)
        }
        if !chars.isEmpty {
            let press = AlternatePress(target: self, action: #selector(holdLetter(_:)))
            press.values = chars
            press.minimumPressDuration = 0.35
            press.cancelsTouchesInView = true
            b.addGestureRecognizer(press)
        }
        return b
    }
    @objc private func holdLetter(_ gesture: AlternatePress) {
        guard gesture.state == .began else { return }
        alternatives = gesture.values
        refreshToolbar()
    }
    @objc private func holdFlag(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        showingLanguages = true
        alternatives = []
        render()
    }
    private var toolbar: UIStackView?
    private func refreshToolbar() {
        guard let bar = toolbar else { return }
        for v in bar.arrangedSubviews { bar.removeArrangedSubview(v); v.removeFromSuperview() }
        if alternatives.isEmpty {
            let title = UILabel()
            title.text = layout.displayName
            title.textColor = .secondaryLabel
            title.font = .systemFont(ofSize: 13, weight: .semibold)
            title.textAlignment = .center
            bar.addArrangedSubview(title)
            let settings = key("⚙", system: true, size: 19, hint: tr("Language settings", "إعدادات اللغات")) { [weak self] in
                self?.showingLanguages = true
                self?.render()
            }
            settings.accessibilityLabel = tr("Language settings", "إعدادات اللغات")
            settings.widthAnchor.constraint(equalToConstant: 42).isActive = true
            bar.addArrangedSubview(settings)
        } else {
            for char in alternatives {
                let b = key(char, size: 19) { [weak self] in
                    guard let self = self else { return }
                    self.alternatives = []
                    self.type(char)
                    self.refreshToolbar()
                }
                bar.addArrangedSubview(b)
            }
            bar.addArrangedSubview(key("×", system: true) { [weak self] in
                self?.alternatives = []
                self?.refreshToolbar()
            })
        }
    }

    private func render() {
        guard isViewLoaded else { return }
        clear()
        view.backgroundColor = .secondarySystemBackground
        if showingLanguages { renderLanguages(); return }
        let bar = row()
        toolbar = bar
        bar.heightAnchor.constraint(equalToConstant: 34).isActive = true
        root.addArrangedSubview(bar)
        refreshToolbar()
        let layouts: [[Letter]]
        if symbols {
            layouts = [
                "1234567890".map { Letter(String($0)) },
                ["@","#","$","%","&","-","+","(",")","/"].map { Letter($0) },
                ["!","?","\"","'",":",";","*","="].map { Letter($0) }
            ]
        } else { layouts = layout.rows }
        var characterRows: [UIStackView] = []
        for (index, letters) in layouts.enumerated() {
            let r = row()
            var keys: [(UIButton, CGFloat)] = []
            if index == layouts.count - 1 && layout.hasCase && !symbols {
                let shift = key(shiftLocked ? "⇪" : "⇧", system: true) { [weak self] in self?.changeShift() }
                shift.accessibilityLabel = tr("Shift", "تغيير حالة الحرف")
                if shifted { shift.backgroundColor = .systemTeal.withAlphaComponent(0.35) }
                keys.append((shift, 1.15))
            }
            keys.append(contentsOf: letters.map { (makeLetter($0), 1.0) })
            if index == layouts.count - 1 {
                let delete = key("⌫", system: true) { [weak self] in self?.textDocumentProxy.deleteBackward() }
                delete.accessibilityLabel = tr("Delete", "حذف")
                keys.append((delete, 1.25))
            }
            addRow(r, keys: keys)
            characterRows.append(r)
        }
        let bottom = row()
        let number = key(symbols ? "ABC" : "123", system: true, size: 14) { [weak self] in
            self?.symbols.toggle()
            self?.alternatives = []
            self?.render()
        }
        let flag = key("", system: true) { [weak self] in self?.cycle() }
        if let url = Bundle.main.url(forResource: "flag", withExtension: "png"),
           let image = UIImage(contentsOfFile: url.path) {
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: 27, height: 27))
            flag.setImage(renderer.image { _ in image.draw(in: CGRect(x: 0, y: 0, width: 27, height: 27)) }.withRenderingMode(.alwaysOriginal), for: .normal)
        } else { flag.setTitle("☀", for: .normal) }
        flag.accessibilityLabel = tr("Ezidi flag, switch language", "العلم الإيزيدي، تبديل اللغة")
        flag.accessibilityHint = tr("Hold for language settings", "اضغط مطولاً لإعدادات اللغات")
        let long = UILongPressGestureRecognizer(target: self, action: #selector(holdFlag(_:)))
        long.minimumPressDuration = 0.4
        long.cancelsTouchesInView = true
        flag.addGestureRecognizer(long)
        let space = key(layout.displayName, size: 15) { [weak self] in self?.type(" ") }
        space.accessibilityLabel = tr("Space", "مسافة") + ", " + layout.displayName
        let punctuation = key(layout.id == "ar" ? "،" : ".", size: 20) { [weak self] in
            guard let self = self else { return }
            self.type(self.layout.id == "ar" ? "،" : ".")
        }
        let enter = key("↵", system: true) { [weak self] in self?.type("\n") }
        enter.accessibilityLabel = tr("Return", "سطر جديد")
        var bottomKeys: [(UIButton, CGFloat)] = [(number, 1.1)]
        if needsInputModeSwitchKey {
            let globe = UIButton(type: .system)
            globe.setImage(UIImage(systemName: "globe"), for: .normal)
            globe.tintColor = .label
            globe.backgroundColor = .tertiarySystemFill
            globe.layer.cornerRadius = 7
            globe.accessibilityLabel = tr("System keyboards", "لوحات مفاتيح النظام")
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            bottomKeys.append((globe, 1))
        }
        bottomKeys += [(flag, 1.1), (space, 4.5), (punctuation, 0.85), (enter, 1.25)]
        addRow(bottom, keys: bottomKeys)
        if let first = characterRows.first {
            for r in characterRows.dropFirst() { r.heightAnchor.constraint(equalTo: first.heightAnchor).isActive = true }
            bottom.heightAnchor.constraint(equalTo: first.heightAnchor, multiplier: 0.90).isActive = true
        }
    }

    private func renderLanguages() {
        toolbar = nil
        let head = row()
        let label = UILabel()
        label.text = tr("Languages and layouts", "اللغات والتخطيطات")
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        head.addArrangedSubview(label)
        let done = key(tr("Done", "تم"), system: true, size: 16) { [weak self] in
            self?.showingLanguages = false
            self?.render()
        }
        done.widthAnchor.constraint(equalToConstant: 72).isActive = true
        head.addArrangedSubview(done)
        head.heightAnchor.constraint(equalToConstant: 38).isActive = true
        root.addArrangedSubview(head)

        let scroll = UIScrollView()
        let list = UIStackView()
        list.axis = .vertical
        list.spacing = 4
        list.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(list)
        NSLayoutConstraint.activate([
            list.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            list.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            list.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            list.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)
        ])
        for language in KeyboardLayout.all {
            let r = row()
            let choose = key((language.id == activeID ? "✓  " : "") + language.displayName, size: 16) { [weak self] in
                self?.selectLanguage(language.id)
            }
            let toggle = key(enabled.contains(language.id) ? "●" : "○", system: true) { [weak self] in
                self?.toggleLanguage(language.id)
            }
            toggle.accessibilityLabel = language.displayName + ", " + (enabled.contains(language.id) ? tr("Enabled", "مفعلة") : tr("Disabled", "غير مفعلة"))
            r.addArrangedSubview(choose)
            r.addArrangedSubview(toggle)
            toggle.widthAnchor.constraint(equalToConstant: 54).isActive = true
            r.heightAnchor.constraint(equalToConstant: 39).isActive = true
            list.addArrangedSubview(r)
        }
        root.addArrangedSubview(scroll)
    }
}

private final class AlternatePress: UILongPressGestureRecognizer {
    var values: [String] = []
}
