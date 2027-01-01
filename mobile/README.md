# NEXARYX Mobile (Flutter)

<div dir="rtl">

تطبيق موبايل ثنائي اللغة (العربية `RTL` والإنجليزية `LTR`) يعرض نفس محتوى منصة **NEXARYX** (**12 قسمًا · 258 توصية · 5 أدلة**) ويعمل **100% دون اتصال بالإنترنت**.

## التحديث التلقائي المباشر فور الاتصال بالإنترنت

بعد تثبيت النسخة الموقّعة مرة واحدة، يعمل التطبيق بطبقتَي تحديث تلقائيتين:

1. **تحديث صامت فوري للمحتوى:** فور فتح التطبيق أو عودة الإنترنت، يراجع التطبيق `update.json` ويحدّث القوائم والمقالات محليًا (مع التحقّق من بصمة `SHA-256`) دون فقدان تقدّمك أو محفوظاتك.
2. **تحديث تلقائي موقّع للـ APK:** عند توفر إصدار أحدث، ينزّل التطبيق تلقائيًا النسخة المطابقة لمعالج هاتفك (`arm64-v8a` أو `universal`)، ويتحقّق من بصمة `SHA-256`، ثم يفتح نافذة التحديث الأصلية لـ Android فورًا (قد يطلب نظام Android تفعيل إذن «تثبيت التطبيقات غير المعروفة» مرة واحدة فقط).

يمكنك أيضًا إيقاف/تفعيل التحديث التلقائي أو فحص التحديث يدويًا من **الإعدادات**.

- **رابط أحدث إصدار موقّع دائمًا:**
  https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/latest
- يُبنى التطبيق ويُوقّع تلقائيًا على **GitHub Actions** بمفتاح Release دائم (**4096-bit RSA**) مع زيادة تلقائية لرقم البناء (`build number`) ونشر ملف `update.json` و`nexaryx_bundle.json` مع كل إصدار.

</div>

## Local content bundle regeneration

```sh
node mobile/scripts/build_bundle.mjs
```

## Release signing secrets (configured in GitHub Settings)

Builds on `master` and `mobile-v*` tags **require** these 4 repository secrets (debug fallback is allowed only on pull requests):

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

## Phase 6 Documentation Index

- Baseline & Screen Audit: `../docs/PHASE_6_BASELINE.md`
- Architecture & Release Guide: `../docs/ARCHITECTURE.md`
- Security Threat Model: `../docs/security/THREAT_MODEL.md`
- OWASP MASVS v2 Assessment: `../docs/security/MASVS_ASSESSMENT.md`
- Dependency Audit & SBOM: `../docs/security/DEPENDENCY_AUDIT.md`, `../docs/security/sbom.cdx.json`
- Content Quality Report: `../docs/CONTENT_QUALITY_REPORT.md`
- Privacy Policy Drafts & Data Inventory: `../docs/privacy/`
- Store Listing Drafts & Readiness: `../docs/store/`
- Third-Party Notices: `../docs/licenses/THIRD_PARTY_NOTICES.md`
- Final Manual Acceptance Checklist: `../docs/FINAL_MANUAL_ACCEPTANCE_CHECKLIST.md`
- Changelog: `../CHANGELOG.md`
