# NEXARYX Mobile (Flutter)

<div dir="rtl">

تطبيق موبايل ثنائي اللغة (العربية `RTL` والإنجليزية `LTR`) يعرض نفس محتوى منصة **NEXARYX** (**12 قسمًا · 258 توصية · 5 أدلة**) ويعمل **100% دون اتصال بالإنترنت**.

## البناء السحابي عبر GitHub Actions (دون تثبيت Flutter محليًا)

يُبنى التطبيق ويُختبر تلقائيًا على خوادم GitHub Actions في المسار [.github/workflows/mobile.yml](../.github/workflows/mobile.yml):

- **تحديث تلقائي للمحتوى:** يعيد المسار توليد `assets/data/nexaryx_bundle.json` من ملفات الموقع الأصلية قبل كل بناء (`personal-security-checklist.yml` و`web/src/data/checklist.ar.json` و`web/src/data/articles.json` و`articles/`).
- **تحميل الـ APK:** افتح تبويب **Actions** ← **NEXARYX Mobile** ← آخر تشغيل ناجح ← حمّل **NEXARYX-Security-APK** (يحتوي على `arm64-v8a` الخفيف و`universal`).
- **إنشاء إصدار رسمي (Release):** ادفع وسمًا بصيغة `mobile-v1.0.0` وسيُنشر Release تلقائيًا مع ملفات APK وAAB.

</div>

## Local content bundle regeneration

```sh
node mobile/scripts/build_bundle.mjs
```

## Optional Android release signing

Add these 4 repository/environment secrets in GitHub Settings to sign builds with your own upload keystore (otherwise builds use debug signing fallback):

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
