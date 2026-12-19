import { component$ } from '@builder.io/qwik';
import { useArabic } from '~/store/language';
export default component$(() => {
  const ar = useArabic();
  return (
    <article class="wrap content-box about">
      <div class="eyebrow">NEXARYX</div>
      <h1>{ar.value ? 'عن المنصة' : 'About NEXARYX'}</h1>
      <p>
        {ar.value
          ? 'تجمع منصة NEXARYX خطوات الأمان الرقمي الشخصي في قوائم تفاعلية بالعربية والإنجليزية، من حماية حساباتك إلى تأمين أجهزتك وشبكتك.'
          : 'NEXARYX brings personal security guidance into interactive Arabic and English checklists, from protecting your accounts to securing your devices and network.'}
      </p>
      <h2>{ar.value ? 'من أين تبدأ؟' : 'Where should I start?'}</h2>
      <p>
        {ar.value
          ? 'اختر قسمًا وابدأ بالبنود الأساسية. حدّد الخطوات التي أنجزتها، وتجاهل ما لا ينطبق عليك ليُستبعد من حساب التقدّم. يمكنك الرجوع إلى البنود الاختيارية والمتقدمة لاحقًا.'
          : 'Choose a checklist and start with the essentials. Mark completed steps and ignore items that do not apply to exclude them from your total. Return for optional and advanced steps when you’re ready.'}
      </p>
      <h2>{ar.value ? 'أين يُحفظ تقدّمي؟' : 'Where is progress saved?'}</h2>
      <p>
        {ar.value
          ? 'يحتفظ متصفحك باختياراتك على هذا الجهاز دون إنشاء حساب. يمكنك التبديل بين اللغتين دون فقدان تقدّمك، أو مسحه من الإعدادات.'
          : 'Your browser stores your choices on this device without an account. Switch languages without losing progress or clear it from settings.'}
      </p>
      <div class="actions">
        <a class="outline-btn" href="/#sections">
          {ar.value ? 'تصفّح الأقسام' : 'Explore checklists'}
        </a>
        <a href="/developer/">{ar.value ? 'عن المطوّر' : 'Meet the developer'}</a>
        <a href="/notices.txt">{ar.value ? 'الحقوق والتراخيص' : 'Credits & licenses'}</a>
      </div>
    </article>
  );
});

export const head = {
  title: 'About the platform | NEXARYX',
  frontmatter: {
    titleAr: 'عن المنصة | NEXARYX',
    descriptionEn: 'Discover how NEXARYX helps you protect your privacy and track your progress.',
    descriptionAr: 'تعرّف على منصة NEXARYX وطريقة متابعة تقدّمك في حماية خصوصيتك.',
  },
};
