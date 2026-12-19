import { useArabic } from '~/store/language';
import { component$, useContext } from '@builder.io/qwik';

import { ChecklistContext } from '~/store/checklist-context';
import { useLocalStorage } from '~/hooks/useLocalStorage';
import Glyph from '~/components/core/glyph';

export default component$(() => {
  const ar = useArabic();
  const detailsLabel = ar.value ? 'عرض التفاصيل' : 'View details';
  const ignoredLabel = ar.value ? '(متجاهل)' : '(Ignored)';
  const checklists = useContext(ChecklistContext);

  const [ignored] = useLocalStorage('PSC_IGNORED', {}, checklists);
  const [completed, setCompleted] = useLocalStorage('PSC_PROGRESS', {}, checklists);

  return (
    <section class="wrap library checklist-index">
      <h1 class="page-title">{ar.value ? 'قوائم الأمان' : 'Security checklists'}</h1>
      <p>
        {ar.value
          ? 'افتح أي قسم لتحديد ما أنجزته، أو انتقل إلى التفاصيل لقراءة التوصيات.'
          : 'Open a section to mark steps complete, or view the details for guidance.'}
      </p>
      {checklists.value.map((section) => {
        const active = section.checklist.filter((i) => !ignored.value[i.id]);
        const done = active.filter((i) => completed.value[i.id]).length;
        return (
          <details key={section.slug} class="check-group" name="checklists">
            <summary>
              <span class="medallion">
                <Glyph icon={section.icon} size={22} />
              </span>
              <span class="group-title">{section.title}</span>
              <span class="group-progress">
                <span>{ar.value ? done + ' من ' + active.length : done + ' of ' + active.length}</span>
                <progress value={done} max={active.length || 1} />
              </span>
              <Glyph icon="down" class="group-arrow" />
            </summary>
            <div class="group-items">
              <div class="group-description">
                <p>{section.description}</p>
                <a key={detailsLabel} href={'/checklist/' + section.slug + '/'}>
                  <span>{detailsLabel}</span>
                  <Glyph icon="next" class="flip" size={16} />
                </a>
              </div>
              {section.checklist.map((item) => {
                const pointId = item.id;
                return (
                  <label key={pointId} class="group-task">
                    <input
                      class="checkbox checkbox-sm"
                      type="checkbox"
                      disabled={!!ignored.value[pointId]}
                      checked={!ignored.value[pointId] && !!completed.value[pointId]}
                      onChange$={(_, el) => setCompleted({ ...completed.value, [pointId]: el.checked })}
                    />
                    <span>
                      {item.point} {ignored.value[pointId] && ignoredLabel}
                    </span>
                  </label>
                );
              })}
            </div>
          </details>
        );
      })}
    </section>
  );
});

export const head = {
  title: 'Security checklists | NEXARYX',
  frontmatter: {
    titleAr: 'قوائم الأمان | NEXARYX',
    descriptionEn: 'Track the security of your accounts, devices and networks in one place.',
    descriptionAr: 'تابع إجراءات حماية حساباتك وأجهزتك وشبكاتك في مكان واحد.',
  },
};
