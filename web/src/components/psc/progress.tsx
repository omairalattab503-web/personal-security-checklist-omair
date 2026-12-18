import { component$, useContext, useSignal } from '@builder.io/qwik';
import { useArabic, priorityLabel } from '~/store/language';
import { ChecklistContext } from '~/store/checklist-context';
import { useLocalStorage } from '~/hooks/useLocalStorage';
import Glyph from '~/components/core/glyph';
import type { Checklist } from '~/types/PSC';

export default component$(() => {
  const ar = useArabic();
  const sections = useContext(ChecklistContext);
  const [checked] = useLocalStorage('PSC_PROGRESS', {}, sections);
  const [ignored] = useLocalStorage('PSC_IGNORED', {}, sections);
  const show = useSignal(false);
  const stats = (items: Checklist[]) => {
    const active = items.filter((i) => !ignored.value[i.id]);
    const done = active.filter((i) => checked.value[i.id]).length;
    const total = active.length;
    return { done, total, percent: total ? Math.round((100 * done) / total) : 0 };
  };
  const all = sections.value.flatMap((s) => s.checklist);
  const overall = stats(all);
  const levels = ['Essential', 'Optional', 'Advanced'];
  const detail = ar.value ? 'تفاصيل التقدّم' : 'Progress details';
  return (
    <section class="wrap overview">
      <div class="metrics">
        <div class="total">
          <div class="dial" style={{ background: `conic-gradient(var(--gold) ${overall.percent}%,var(--track) 0)` }}>
            <b dir="ltr">{overall.percent}%</b>
          </div>
          <div>
            <h2>{ar.value ? 'تقدّمك العام' : 'Overall progress'}</h2>
            <p>
              {ar.value
                ? `أنجزت ${overall.done} من ${overall.total} بندًا`
                : `${overall.done} of ${overall.total} completed`}
            </p>
          </div>
        </div>
        <div class="levels">
          {levels.map((level) => {
            const v = stats(all.filter((i) => i.priority.toLowerCase() === level.toLowerCase()));
            return (
              <div key={level}>
                <div class="between">
                  <span>{ar.value ? priorityLabel(level) : level}</span>
                  <bdi dir="ltr">
                    {v.done} / {v.total}
                  </bdi>
                </div>
                <progress value={v.done} max={v.total || 1} />
              </div>
            );
          })}
        </div>
        <button
          class="icon-btn more"
          aria-label={detail}
          title={detail}
          aria-expanded={show.value}
          onClick$={() => (show.value = !show.value)}
        >
          <Glyph icon={show.value ? 'close' : 'stat'} />
        </button>
      </div>
      {show.value && (
        <div class="breakdown">
          <h3>{detail}</h3>
          {sections.value.map((s) => {
            const v = stats(s.checklist);
            return (
              <a key={s.slug} href={'/checklist/' + s.slug + '/'}>
                <span>{s.title}</span>
                <progress value={v.done} max={v.total || 1} />
                <bdi>{v.percent}%</bdi>
              </a>
            );
          })}
        </div>
      )}
    </section>
  );
});
