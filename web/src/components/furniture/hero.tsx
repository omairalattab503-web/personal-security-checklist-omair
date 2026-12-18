import artwork from '~/media/crest.webp?url';
import { component$, useContext } from '@builder.io/qwik';
import { useArabic } from '~/store/language';
import Glyph from '~/components/core/glyph';
import { ChecklistContext } from '~/store/checklist-context';
export default component$(() => {
  const ar = useArabic();
  const sections = useContext(ChecklistContext);
  const count = sections.value.reduce((n, s) => n + s.checklist.length, 0);
  return (
    <section class="intro wrap">
      <div class="intro-copy">
        <div class="eyebrow">{ar.value ? 'دليل الأمان الرقمي الشخصي' : 'Personal security checklist'}</div>
        <h1>
          {ar.value ? 'أمانك الرقمي،' : 'Digital security,'}
          <br />
          <em>{ar.value ? 'خطوة بخطوة.' : 'step by step.'}</em>
        </h1>
        <p>
          {ar.value
            ? `${count} توصية عملية في ${sections.value.length} قسمًا لحماية حساباتك وأجهزتك وخصوصيتك. اختر من أين تبدأ وتابع تقدّمك.`
            : `Protect your accounts, devices and privacy with ${count} practical steps across ${sections.value.length} checklists. Start anywhere and track your progress.`}
        </p>
        <div class="actions">
          <a class="gold-btn" href="#sections">
            <span>{ar.value ? 'ابدأ الآن' : 'Get started'}</span>
            <Glyph class="flip" icon="arrow" />
          </a>
          <a class="outline-btn" href="/checklist/">
            <Glyph icon="list" />
            <span>{ar.value ? 'القائمة الكاملة' : 'Full checklist'}</span>
          </a>
        </div>
      </div>
      <img src={artwork} width="700" height="480" class="crest" alt="" fetchPriority="high" />
    </section>
  );
});
