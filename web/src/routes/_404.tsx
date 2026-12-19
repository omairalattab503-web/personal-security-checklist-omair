import { component$ } from '@builder.io/qwik';
import { useArabic } from '~/store/language';
export default component$(() => {
  const ar = useArabic();
  return (
    <section class="wrap content-box reading text-center">
      <p class="eyebrow">NEXARYX · 404</p>
      <h1 class="page-title">{ar.value ? 'لم نجد هذه الصفحة' : 'Page not found'}</h1>
      <p>
        {ar.value
          ? 'ربما تغيّر الرابط أو أُزيل المحتوى. تفضّل بالعودة إلى أحد الأقسام التالية.'
          : 'This link may have changed or the content may have been removed.'}
      </p>
      <div class="actions justify-center">
        <a class="gold-btn" href="/">
          {ar.value ? 'الرئيسية' : 'Home'}
        </a>
        <a class="outline-btn" href="/article/">
          {ar.value ? 'المقالات' : 'Articles'}
        </a>
        <a class="outline-btn" href="/checklist/">
          {ar.value ? 'قوائم الأمان' : 'Checklists'}
        </a>
      </div>
    </section>
  );
});
export const head = {
  title: '404 · Page not found | NEXARYX',
  frontmatter: { titleAr: '404 · الصفحة غير موجودة | NEXARYX' },
  meta: [{ name: 'robots', content: 'noindex' }],
};
