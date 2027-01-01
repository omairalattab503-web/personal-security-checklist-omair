# CYBERELLE — Store Readiness Checklist (Google Play & App Store)

## Google Play
- [x] Release AAB builds cleanly with R8 minify & shrinkResources
- [x] `compileSdkVersion = 36` (Android 16)
- [x] **CI-enforced Play vs Direct separation (`F-03`):** Play AAB builds with `CYBERELLE_PLAY_BUILD=true` and `DISTRIBUTION_CHANNEL=play`, removing `REQUEST_INSTALL_PACKAGES`, APK-update `FileProvider`, and sideload update UI. CI asserts absence in BOTH merged XML and AAB protobuf `base/manifest/AndroidManifest.xml`.
- [x] Zero ads, zero tracking, minimal permissions
- [ ] Complete Data Safety declaration in Play Console
- [ ] Host approved privacy policy URL publicly
- [ ] Verify 16 KB native library page alignment in Play Console pre-launch report
- [ ] Final manual physical-device testing & real screenshots

## Apple App Store
- [x] `CFBundleDisplayName = CYBERELLE`, `NSFaceIDUsageDescription`, `NSPhotoLibraryUsageDescription`, `LSApplicationQueriesSchemes`, and `ITSAppUsesNonExemptEncryption = false` patched deterministically via `mobile/scripts/configure_ios.py`
- [x] Task-switcher privacy blur overlay (`UIVisualEffectView`) configured in `AppDelegate.swift` *(note: universal OS-level screenshot blocking is NOT supported on iOS)*
- [x] iOS unsigned release build uses `--obfuscate --split-debug-info=build/ios-symbols` (`F-12`)
- [x] Unsigned macOS CI build verified on `macos-15-intel`
- [ ] Add `PrivacyInfo.xcprivacy` declaring UserDefaults / Keychain / file-timestamp APIs if required by Xcode review
- [ ] Apple Developer Program membership, signing certificates & provisioning profile
- [ ] Actual iOS physical-device verification (biometrics, Keychain fresh-install cleanup, photo picker, SafeArea, fonts)
- [ ] Complete App Store Connect privacy labels, age rating, and screenshots
