import { component$, useSignal, useContext } from '@builder.io/qwik';
import { useArabic } from '~/store/language';
import { ChecklistContext } from '~/store/checklist-context';
import { useLocalStorage } from '~/hooks/useLocalStorage';
import Glyph from '~/components/core/glyph';
export default component$(() => {
  const ar = useArabic();
  const sections = useContext(ChecklistContext);
  const [checked] = useLocalStorage('PSC_PROGRESS', {}, sections);
  const [ignored] = useLocalStorage('PSC_IGNORED', {}, sections);
  const query = useSignal('');
  const normalize = (s: string) =>
    s
      .trim()
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u064b-\u065f]/g, '');
  const results = sections.value.filter((s) =>
    normalize([s.title, s.description, s.slug.replaceAll('-', ' ')].join(' ')).includes(normalize(query.value)),
  );
  const search = ar.value ? 'ابحث في الأقسام' : 'Search sections';
  return (
    <section class="wrap library" id="sections">
      <div class="between">
        <h2>
          {ar.value ? 'أقسام الأمان' : 'Security checklists'}
          <small>{sections.value.length}</small>
        </h2>
        <label class="finder">
          <Glyph icon="search" size={18} />
          <input
            type="search"
            value={query.value}
            aria-label={search}
            placeholder={search}
            onInput$={(_, el) => (query.value = el.value)}
          />
        </label>
      </div>
      <div class="tiles">
        {results.map((section) => {
          const active = section.checklist.filter((i) => !ignored.value[i.id]);
          const done = active.filter((i) => checked.value[i.id]).length;
          const percent = active.length ? Math.round((100 * done) / active.length) : 0;
          return (
            <a class="tile" key={section.slug} href={'/checklist/' + section.slug + '/'}>
              <div class="between">
                <span class="medallion">
                  <Glyph icon={section.icon} size={24} />
                </span>
                <Glyph class="flip up-arrow" icon="next" size={21} />
              </div>
              <h3>{section.title}</h3>
              <p>{section.description}</p>
              <div class="tile-foot">
                <div class="between">
                  <bdi>{ar.value ? `${done} من ${active.length}` : `${done} of ${active.length} done`}</bdi>
                  <span>{percent}%</span>
                </div>
                <progress value={done} max={active.length || 1} />
              </div>
            </a>
          );
        })}
      </div>
      {!results.length && (
        <div class="empty">
          <p>{ar.value ? 'لم نجد قسمًا مطابقًا.' : 'No sections match your search.'}</p>
          <button class="outline-btn" onClick$={() => (query.value = '')}>
            {ar.value ? 'عرض الكل' : 'Show all'}
          </button>
        </div>
      )}
    </section>
  );
});
