import SwiftUI
import CoreText

@main
struct YazidiKeyboardApp: App {
    init() {
        if let url = Bundle.main.url(forResource: "NotoSerifYezidi-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
    var body: some Scene {
        WindowGroup { HomeView() }
    }
}

struct HomeView: View {
    @State private var draft = ""
    @Environment(\.openURL) private var openURL
    private var arabic: Bool { Locale.current.languageCode == "ar" }
    private func tr(_ en: String, _ ar: String) -> String { arabic ? ar : en }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 16) {
                    Image("Peacock")
                        .resizable().scaledToFit()
                        .frame(width: 76, height: 76)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Yazidi Keyboard2").font(.title2.bold())
                        Text(tr("Ezidi keyboard for iPhone and iPad", "لوحة مفاتيح إيزيدية للآيفون والآيباد"))
                            .foregroundStyle(.secondary)
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text(tr("Activate the keyboard", "تفعيل لوحة المفاتيح")).font(.headline)
                    Text(tr("1. Open Settings → General → Keyboard → Keyboards.", "١. افتح الإعدادات ← عام ← لوحة المفاتيح ← لوحات المفاتيح."))
                    Text(tr("2. Add New Keyboard → Yazidi Keyboard2.", "٢. أضف لوحة مفاتيح جديدة ← Yazidi Keyboard2."))
                    Text(tr("3. Hold the globe in any text field and choose Yazidi Keyboard2.", "٣. اضغط مطولاً على رمز الكرة الأرضية واختر Yazidi Keyboard2."))
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        Label(tr("Open Settings", "فتح الإعدادات"), systemImage: "gearshape")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.06, green: 0.37, blue: 0.35))
                }
                .padding(18)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                Text(tr("Try your keyboard", "جرّب لوحة المفاتيح")).font(.headline)
                TextEditor(text: $draft)
                    .font(.custom("NotoSerifYezidi-Regular", size: 22))
                    .frame(minHeight: 125)
                    .padding(8)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.35)))
                    .accessibilityLabel(tr("Test text", "نص للتجربة"))
                Text(tr("Ezidi is ready by default. Hold the Ezidi flag on the keyboard to enable more languages, then tap it to switch between them.", "اللغة الإيزيدية مفعلة تلقائياً. اضغط مطولاً على العلم الإيزيدي لإضافة لغات أخرى ثم اضغط عليه للتبديل بينها."))
                    .foregroundStyle(.secondary)
                Label(tr("No Full Access required. The keyboard works locally.", "لا يتطلب الوصول الكامل، ويعمل محلياً."), systemImage: "lock.shield")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .environment(\.layoutDirection, arabic ? .rightToLeft : .leftToRight)
    }
}
