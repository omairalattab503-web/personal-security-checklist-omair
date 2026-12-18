import artwork from '~/media/nexaryx.svg?url';
import { component$ } from '@builder.io/qwik';
import { useArabic } from '~/store/language';
export default component$(() => {
  const ar = useArabic();
  return (
    <footer class="site-foot">
      <div class="wrap between">
        <a class="wordmark" href="/" dir="ltr">
          <img src={artwork} width="25" height="22" alt="" />
          NEXARYX
        </a>
        <div class="footlinks">
          <a href="/about/">{ar.value ? 'عن المنصة' : 'About'}</a>
          <a href="/developer/">{ar.value ? 'عن المطوّر' : 'Developer'}</a>
          <a href="https://github.com/omairalattab503-web/personal-security-checklist-omair">GitHub</a>
          <a href="/notices.txt">{ar.value ? 'الحقوق والتراخيص' : 'Credits & licenses'}</a>
        </div>
      </div>
    </footer>
  );
});
