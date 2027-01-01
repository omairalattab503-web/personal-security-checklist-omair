# CYBERELLE — Final Manual Physical-Device Acceptance Checklist

> Every item starts as **`[ ] PENDING`**. Do NOT mark passed until tested on an actual physical device.

## 1. Installation & Upgrade
- [ ] Fresh install of `NEXARYX-Security-arm64-v8a.apk` — icon (`CYBERELLE`) & name correct.
- [ ] In-place upgrade over previous signed release (`v1.0.46` or `v1.0.43`) preserves ALL progress, XP, checklist, bookmarks, themes, API key, and trusted contacts.

## 2. Visual & Responsive Review (All 4 Themes × AR RTL / EN LTR)
- [ ] Splash screen framing on phone portrait & tablet/landscape.
- [ ] All 4 Onboarding slides (3:4 portrait artwork uncropped).
- [ ] Home, Learning, BASIRAH AI, Protection, Profile tabs (`instaLight`, `instaDark`, `auroraViolet`, `obsidianGold`).
- [ ] Mascot portrait in Profile (`CircleAvatar`) un-distorted, hair uncropped.
- [ ] System text scaling (`1.0x`, `1.4x`, `2.0x`), keyboard avoidance, cutouts, gesture navigation.

## 3. Functional Review
- [ ] 258 lessons, 6 pathways, XP awarding (no duplicate XP on repeated tap), Daily Challenge, 8 badges.
- [ ] 9 real-world stories (4:3 cover images, references open safely).
- [ ] 32-item Digital Safety Checklist & Security Score recalculation.
- [ ] Cyber SOS: all 6 workflows offline, call confirmation opens dialer, SMS preview opens composer (never auto-sends), encrypted note save/delete, delete-all.
- [ ] Threat Radar: radar visualization markers, search, filters, bookmarks, read/unread, refresh, offline airplane mode, Scam Watch (12 entries), Platform Safety (10 platforms + StopNCII/Take It Down), Notification Center (3 tabs + quiet hours + personalization).
- [ ] Backup export/import JSON round-trip & auto-update check.

## 4. Security & Privacy Review
- [ ] Cyber Guardian biometric lock: enable, cancel, fail, lock/resume after 30s, disable.
- [ ] BASIRAH AI with a real developer-provided Gemini API key (NEVER commit key): model discovery, test connection, message/link/situation/screenshot analysis, invalid key error, consent checkbox required, EXIF stripped, history opt-in off by default, delete key.
- [ ] Confirm suspicious URLs never auto-open or auto-fetch.

## 5. Performance & Accessibility
- [ ] Cold startup feel, smooth scrolling through 258 items, TalkBack / VoiceOver readback on Threat Radar, RadialProgress, and CustomToggleSwitch.
