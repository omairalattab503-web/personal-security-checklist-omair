#!/usr/bin/env python3
"""Patch generated Flutter iOS Runner project with CYBERELLE metadata,
LSApplicationQueriesSchemes, and task-switcher privacy blur overlay.

NOTE: iOS does NOT support universal OS-level screenshot blocking. This script
adds a UIVisualEffectView task-switcher privacy veil in AppDelegate.swift when
the app resigns active state, paired with Flutter's AppSecurityGate.
"""

from __future__ import annotations

import pathlib
import plistlib
import re


def patch_info_plist() -> pathlib.Path:
    plist_path = pathlib.Path("ios/Runner/Info.plist")
    if not plist_path.exists():
        raise SystemExit(f"Missing {plist_path}")

    with plist_path.open("rb") as fh:
        data = plistlib.load(fh)

    data["CFBundleDisplayName"] = "CYBERELLE"
    data["NSFaceIDUsageDescription"] = (
        "Use Face ID or Touch ID to unlock CYBERELLE Cyber Guardian."
    )
    data["NSPhotoLibraryUsageDescription"] = (
        "Allow CYBERELLE to select a screenshot from your photo library for "
        "optional BASIRAH AI security analysis."
    )
    data["ITSAppUsesNonExemptEncryption"] = False
    data["LSApplicationQueriesSchemes"] = ["https", "mailto", "tel", "sms"]

    with plist_path.open("wb") as fh:
        plistlib.dump(data, fh, sort_keys=False)

    return plist_path


PRIVACY_VEIL_SWIFT = """
  private let privacyBlurTag = 991042

  override func applicationWillResignActive(_ application: UIApplication) {
    super.applicationWillResignActive(application)
    guard let keyWindow = self.window ?? UIApplication.shared.windows.first(where: { $0.isKeyWindow }) else {
      return
    }
    if keyWindow.viewWithTag(privacyBlurTag) == nil {
      let blur = UIBlurEffect(style: .systemMaterial)
      let blurView = UIVisualEffectView(effect: blur)
      blurView.frame = keyWindow.bounds
      blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      blurView.tag = privacyBlurTag
      keyWindow.addSubview(blurView)
    }
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    let keyWindow = self.window ?? UIApplication.shared.windows.first(where: { $0.isKeyWindow })
    keyWindow?.viewWithTag(privacyBlurTag)?.removeFromSuperview()
  }
"""


def patch_app_delegate() -> pathlib.Path:
    swift_path = pathlib.Path("ios/Runner/AppDelegate.swift")
    if not swift_path.exists():
        raise SystemExit(f"Missing {swift_path}")

    src = swift_path.read_text(encoding="utf-8")
    if "privacyBlurTag" in src:
        return swift_path

    # Insert lifecycle overrides immediately before the final closing brace of AppDelegate.
    idx = src.rfind("}")
    if idx == -1:
        raise SystemExit(f"Unexpected AppDelegate.swift structure:\n{src}")

    patched = src[:idx] + PRIVACY_VEIL_SWIFT + src[idx:]
    swift_path.write_text(patched, encoding="utf-8")
    return swift_path


def patch_firebase_ios() -> list[pathlib.Path]:
    """Copy tracked GoogleService-Info.plist and wire Google Sign-In URL scheme if present."""
    import shutil

    touched: list[pathlib.Path] = []
    src = pathlib.Path("firebase/GoogleService-Info.plist")
    dst = pathlib.Path("ios/Runner/GoogleService-Info.plist")
    if not src.exists():
        return touched
    shutil.copyfile(src, dst)
    touched.append(dst)

    with src.open("rb") as fh:
        fb = plistlib.load(fh)
    client_id = fb.get("CLIENT_ID")
    reversed_id = fb.get("REVERSED_CLIENT_ID")

    if client_id or reversed_id:
        plist_path = pathlib.Path("ios/Runner/Info.plist")
        with plist_path.open("rb") as fh:
            data = plistlib.load(fh)
        if client_id:
            data["GIDClientID"] = client_id
        if reversed_id:
            url_types = list(data.get("CFBundleURLTypes", []))
            already = any(
                reversed_id in (entry.get("CFBundleURLSchemes") or [])
                for entry in url_types
                if isinstance(entry, dict)
            )
            if not already:
                url_types.append({
                    "CFBundleTypeRole": "Editor",
                    "CFBundleURLSchemes": [reversed_id],
                })
                data["CFBundleURLTypes"] = url_types
        with plist_path.open("wb") as fh:
            plistlib.dump(data, fh, sort_keys=False)
        touched.append(plist_path)

    return touched


def main() -> None:
    plist = patch_info_plist()
    delegate = patch_app_delegate()
    fb = patch_firebase_ios()
    print(f"Configured iOS successfully: {plist}, {delegate}, firebase={fb}")


if __name__ == "__main__":
    main()
