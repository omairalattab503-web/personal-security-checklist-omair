import { useArabic } from '~/store/language';
import { component$, useContext } from '@builder.io/qwik';

import { ChecklistContext } from '~/store/checklist-context';
import { useLocalStorage } from '~/hooks/useLocalStorage';
import type { Section } from '~/types/PSC';

export default component$(() => {
  const ar = useArabic();
  const checklists = useContext(ChecklistContext);

  const [ignored] = useLocalStorage('PSC_IGNORED', {}, checklists);
  const [completed, setCompleted] = useLocalStorage('PSC_PROGRESS', {}, checklists);

  return (
    <section class="wrap library stack">
      <h1 class="page-title">{ar.value ? 'قوائم الأمان' : 'Security checklists'}</h1>
      <div class="w-full">
        {checklists.value.map((section: Section, index: number) => (
          <div key={index} class="collapse collapse-plus">
            <input type="radio" aria-label={section.title} name="my-accordion-3" />
            <div class={['collapse-title text-xl font-medium']}>
              <h3>{section.title}</h3>
            </div>
            <div class="collapse-content">
              {section.checklist.map((item) => {
                const pointId = item.id;
                return (
                  <div key={pointId} class="flex justify-between">
                    <label class="flex items gap-2" for={`check-${pointId}`}>
                      <input
                        class="checkbox checkbox-sm"
                        id={`check-${pointId}`}
                        type="checkbox"
                        disabled={!!ignored.value[pointId]}
                        checked={!ignored.value[pointId] && !!completed.value[pointId]}
                        onClick$={() => {
                          const data = completed.value;
                          data[pointId] = !data[pointId];
                          setCompleted(data);
                        }}
                      />
                      <span class="tooltip tooltip-bottom" data-tip={item.details}>
                        {item.point} {ignored.value[pointId] && (ar.value ? '(متجاهل)' : '(Ignored)')}
                      </span>
                    </label>
                  </div>
                );
              })}
              <div class="card-actions justify-end">
                <a class="btn btn-outline" href={`/checklist/${section.slug}/`}>
                  {ar.value ? 'عرض القائمة الكاملة ←' : 'View Full Checklist ➜'}
                </a>
              </div>
            </div>
          </div>
        ))}
      </div>
    </section>
  );
});
