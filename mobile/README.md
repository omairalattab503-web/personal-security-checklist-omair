# NEXARYX Mobile (Flutter)

<div dir="rtl">

تطبيق موبايل ثنائي اللغة (العربية `RTL` والإنجليزية `LTR`) يعرض نفس محتوى منصة **NEXARYX** (**12 قسمًا · 258 توصية · 5 أدلة**) ويعمل **100% دون اتصال بالإنترنت**.

## التنزيل والتحديثات الموقّعة مباشرةً من GitHub Releases

- **رابط أحدث إصدار موقّع دائمًا:**
  https://github.com/omairalattab503-web/personal-security-checklist-omair/releases/latest
- يُبنى التطبيق ويُوقّع تلقائيًا على **GitHub Actions** بمفتاح Release دائم (**4096-bit RSA**) مع زيادة تلقائية لرقم البناء (`build number`) عند كل دفع إلى `master` أو وسم `mobile-v*`.
- ثبّت `NEXARYX-Security-arm64-v8a.apk` فوق النسخة السابقة وسيتم **التحديث مباشرةً دون فقدان تقدّمك أو محفوظاتك**.
- يعيد مسار [.github/workflows/mobile.yml](../.github/workflows/mobile.yml) توليد `assets/data/nexaryx_bundle.json` من ملفات الموقع الأصلية قبل كل بناء، ثم يتحقّق من صحة شهادة التوقيع قبل نشر الإصدار.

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
