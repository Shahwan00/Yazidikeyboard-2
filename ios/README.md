# Yazidi Keyboard2 — iPhone & iPad

Native Swift iOS keyboard extension and companion app, separate from the Android app.
Requires iOS/iPadOS 15 or later. Ezidi is the initial enabled layout. The flag
cycles enabled layouts; press and hold it (or tap the settings icon) to manage
languages. The globe is the system keyboard switcher. Alternate letter menus
contain letters, not currency or punctuation; symbols are on the 123 page.

## Build and install

On a Mac with Xcode and XcodeGen: run `cd ios && xcodegen generate`, open
`YazidiKeyboard2.xcodeproj`, and select a valid Apple development team for both
targets before running on a device. Adjust both bundle identifiers if necessary.
The GitHub workflow builds the extension inside the app for simulator and device.
The unsigned IPA from Actions is **not directly installable** on an iPhone or
iPad; sign both targets in Xcode and use an appropriate provisioning profile,
TestFlight, or App Store distribution.

After installation, in iOS Settings go to General → Keyboard → Keyboards →
Add New Keyboard → Yazidi Keyboard2. Enable it once and select it with the globe.
The extension does not request Full Access or use network services. Its settings
are stored locally in the extension. Apple may use its own keyboard in secure
fields, and apps may opt out of third-party keyboards.

This is an initial native port, not the Android HeliBoard code running on iOS.
Prediction dictionaries, gesture typing and other advanced Android features are
not yet ported. Ezidi keys use the bundled Noto Serif Yezidi font (SIL OFL 1.1;
see the font license). Rendering typed text in other apps depends on their fonts.

## العربية

نسخة أصلية للآيفون والآيباد، مع اللغة الإيزيدية مفعلة افتراضياً.
اضغط على العلم للتبديل بين اللغات المفعلة، واضغط مطولاً لإدارة اللغات.
رمز الكرة الأرضية للتبديل بين لوحات مفاتيح النظام.
بعد تثبيت التطبيق، أضف لوحة المفاتيح من الإعدادات ← عام ← لوحة المفاتيح.
ملف IPA في GitHub غير موقّع، ويحتاج إلى توقيع Apple قبل التثبيت.
