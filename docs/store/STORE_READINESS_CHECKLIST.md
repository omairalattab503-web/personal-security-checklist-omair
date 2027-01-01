# CYBERELLE — Store Readiness Checklist (Google Play & App Store)

## Google Play
- [x] Release AAB builds cleanly with R8 minify & shrinkResources
- [x] `compileSdkVersion = 36` (Android 16)
- [x] `CYBERELLE_PLAY_BUILD=true` flag removes `REQUEST_INSTALL_PACKAGES` for Play Store builds
- [x] Zero ads, zero tracking, minimal permissions
- [ ] Complete Data Safety declaration in Play Console
- [ ] Host approved privacy policy URL publicly
- [ ] Verify 16 KB native library page alignment in Play Console pre-launch report
- [ ] Final manual device testing & real screenshots

## Apple App Store
- [x] `CFBundleDisplayName = CYBERELLE`, `NSFaceIDUsageDescription`, `NSPhotoLibraryUsageDescription`, and `ITSAppUsesNonExemptEncryption = false` configured in CI iOS step
- [x] Unsigned macOS CI build verified on `macos-15-intel` (Run `53155379389`, job `164603784108`, `Runner.app` 30.0 MB, `CYBERELLE-iOS-unsigned.zip` 15,396,937 B, artifact `NEXARYX-Security-iOS-Unsigned` #18408641105)
- [ ] Add `PrivacyInfo.xcprivacy` declaring UserDefaults / Keychain / file-timestamp APIs if required by Xcode review
- [ ] Apple Developer Program membership, signing certificates & provisioning profile
- [ ] Actual iOS physical-device verification (biometrics, photo picker, SafeArea, fonts)
- [ ] Complete App Store Connect privacy labels, age rating, and screenshots
