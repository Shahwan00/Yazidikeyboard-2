# Android release signing

The existing debug workflow is unchanged. For distribution, use the separate Android Release workflow. It produces the non-debug package com.shahwan00.yazidikeyboard2.

Before distributing the APK, create and securely back up a PKCS#12 signing key with alias `yazidi-release`. In GitHub repository Settings → Secrets and variables → Actions, create a repository secret named `YAZIDI_ANDROID_SIGNING`. Its value is a JSON object with `keystore` containing the PKCS#12 file in base64 and `password` containing the keystore and key password. Never commit your keystore or password to the repository, and do not share either publicly. Preserve a secure offline backup; updates must use the same signing key.

Run the Android Release workflow manually. Only the artifact named **YazidiKeyboard2-Android-release-SIGNED** is intended for distribution. If the secret is not present, the unsigned artifact is provided for build verification only. The existing debug package is separate from the release package.

The project is GPL-3.0; retain the license, upstream attribution and source-code availability when distributing derived binaries.
