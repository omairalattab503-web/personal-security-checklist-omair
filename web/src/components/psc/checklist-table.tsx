import { useArabic, priorityLabel } from '~/store/language';
import { ChecklistContext } from '~/store/checklist-context';
import { useContext, $, component$, useStore, useSignal } from '@builder.io/qwik';
import { useCSSTransition } from 'qwik-transition';

import Icon from '~/components/core/glyph';
import type { Priority, Section, Checklist } from '../../types/PSC';
import { marked } from 'marked';
import { useLocalStorage } from '~/hooks/useLocalStorage';
import styles from './psc.module.css';

export default component$((props: { section: Section }) => {
  const ar = useArabic();
  const checklists = useContext(ChecklistContext);
  const [completed, setCompleted] = useLocalStorage('PSC_PROGRESS', {}, checklists);
  const [ignored, setIgnored] = useLocalStorage('PSC_IGNORED', {}, checklists);

  const showFilters = useSignal(false);
  const { stage } = useCSSTransition(showFilters, { timeout: 300 });

  const sortState = useStore({ column: '', ascending: true });

  const originalFilters = {
    show: 'all', // 'all', 'remaining', 'completed'
    levels: {
      essential: true,
      optional: true,
      advanced: true,
    },
  };

  const filterState = useStore({ ...originalFilters, levels: { ...originalFilters.levels } });

  const getBadgeClass = (priority: Priority, precedeClass: string = '') => {
    switch (priority.toLocaleLowerCase()) {
      case 'essential':
        return `${precedeClass}success`;
      case 'optional':
        return `${precedeClass}warning`;
      case 'advanced':
        return `${precedeClass}error`;
      default:
        return `${precedeClass}neutral`;
    }
  };

  const parseMarkdown = (text: string | undefined): string => {
    return (marked.parse(text || '', { async: false }) as string) || '';
  };

  const isIgnored = (pointId: string) => {
    return ignored.value[pointId] || false;
  };

  const isChecked = (pointId: string) => {
    if (isIgnored(pointId)) return false;
    return completed.value[pointId] || false;
  };

  const filteredChecklist = props.section.checklist.filter((item) => {
    const itemId = item.id;
    const itemCompleted = isChecked(itemId);
    const itemIgnored = isIgnored(itemId);
    const itemLevel = item.priority;

    // Filter by completion status
    if (filterState.show === 'remaining' && (itemCompleted || itemIgnored)) return false;
    if (filterState.show === 'completed' && !itemCompleted) return false;

    // Filter by level
    return filterState.levels[itemLevel.toLocaleLowerCase() as Priority];
  });

  const sortChecklist = (a: Checklist, b: Checklist) => {
    const getValue = (item: Checklist) => {
      switch (sortState.column) {
        case 'done':
          if (isIgnored(item.id)) {
            return 2;
          }
          return isChecked(item.id) ? 0 : 1;
        case 'advice':
          return item.point;
        case 'level':
          return ['essential', 'optional', 'advanced'].indexOf(item.priority.toLowerCase());
        default:
          return 0;
      }
    };
    const valueA = getValue(a);
    const valueB = getValue(b);

    const order =
      typeof valueA === 'string'
        ? valueA.localeCompare(String(valueB), ar.value ? 'ar' : 'en')
        : valueA - Number(valueB);
    return sortState.ascending ? order : -order;
  };

  const handleSort = $((column: string) => {
    if (sortState.column === column) {
      // Reverse direction if same column
      sortState.ascending = !sortState.ascending;
    } else {
      // Sort table by column
      sortState.column = column;
      sortState.ascending = true; // Default to ascending
    }
  });

  const resetFilters = $(() => {
    sortState.column = '';
    sortState.ascending = true;
    filterState.levels = { ...originalFilters.levels };
    filterState.show = originalFilters.show;
  });

  const calculateProgress = (): { done: number; total: number; percent: number; disabled: number } => {
    let done = 0;
    let disabled = 0;
    let total = 0;

    props.section.checklist.forEach((item) => {
      const itemId = item.id;
      if (isIgnored(itemId)) {
        disabled += 1;
      } else if (isChecked(itemId)) {
        done += 1;
        total += 1;
      } else {
        total += 1;
      }
    });

    const percent = total ? Math.round((done / total) * 100) : 0;
    return { done, total, percent, disabled };
  };

  const { done, total, percent, disabled } = calculateProgress();

  return (
    <>
      <div class="flex flex-wrap justify-between items-center">
        <div>
          <progress class="progress w-64" value={percent} max="100"></progress>
          <p class="text-xs text-center">
            {ar.value
              ? `أنجزت ${done} من ${total} (${percent}٪) وتجاهلت ${disabled}`
              : `${done} out of ${total} (${percent}%) complete, ${disabled} ignored`}
          </p>
        </div>

        <div class="flex flex-wrap gap-2 justify-end my-4">
          {(sortState.column || JSON.stringify(filterState) !== JSON.stringify(originalFilters)) && (
            <button class="btn btn-sm hover:btn-primary" onClick$={resetFilters}>
              <Icon size={17} icon="clear" />
              <span>{ar.value ? 'إعادة ضبط الفلاتر' : 'Reset Filters'}</span>
            </button>
          )}
          <button
            class="btn btn-sm hover:btn-primary"
            onClick$={() => {
              showFilters.value = !showFilters.value;
            }}
          >
            <Icon size={17} icon="filters" />
            <span>
              {ar.value
                ? showFilters.value
                  ? 'إخفاء الفلاتر'
                  : 'إظهار الفلاتر'
                : showFilters.value
                  ? 'Hide Filters'
                  : 'Show Filters'}
            </span>
          </button>
        </div>
      </div>

      {showFilters.value && (
        <div
          class="flex flex-wrap justify-between bg-base-100 rounded-sm px-4 py-1 transition-all"
          style={{ opacity: stage.value === 'enterTo' ? 1 : 0, height: stage.value === 'enterTo' ? 'auto' : 0 }}
        >
          {/* Filter by completion */}
          <div class="flex flex-wrap justify-end items-center gap-1">
            <p class="font-bold text-sm">{ar.value ? 'عرض' : 'Show'}</p>
            <label
              onClick$={() => (filterState.show = 'all')}
              class="p-2 rounded-sm hover:bg-front transition-all cursor-pointer flex gap-2"
            >
              <span class="text-sm">{ar.value ? 'الكل' : 'All'}</span>
              <input
                type="radio"
                name="show"
                class="radio radio-sm checked:radio-info"
                checked={filterState.show === 'all'}
              />
            </label>
            <label
              onClick$={() => (filterState.show = 'remaining')}
              class="p-2 rounded-sm hover:bg-front transition-all cursor-pointer flex gap-2"
            >
              <span class="text-sm">{ar.value ? 'المتبقي' : 'Remaining'}</span>
              <input
                type="radio"
                name="show"
                class="radio radio-sm checked:radio-error"
                checked={filterState.show === 'remaining'}
              />
            </label>
            <label
              onClick$={() => (filterState.show = 'completed')}
              class="p-2 rounded-sm hover:bg-front transition-all cursor-pointer flex gap-2"
            >
              <span class="text-sm">{ar.value ? 'المكتمل' : 'Completed'}</span>
              <input
                type="radio"
                name="show"
                class="radio radio-sm checked:radio-success"
                checked={filterState.show === 'completed'}
              />
            </label>
          </div>
          {/* Filter by level */}
          <div class="flex flex-wrap justify-end items-center gap-1">
            <p class="font-bold text-sm">{ar.value ? 'المستوى' : 'Filter'}</p>
            <label class="p-2 rounded-sm hover:bg-front transition-all cursor-pointer flex gap-2">
              <span class="text-sm">{ar.value ? 'أساسي' : 'Basic'}</span>
              <input
                type="checkbox"
                checked={filterState.levels.essential}
                onChange$={() => (filterState.levels.essential = !filterState.levels.essential)}
                class="checkbox checkbox-sm checked:checkbox-success"
              />
            </label>
            <label class="p-2 rounded-sm hover:bg-front transition-all cursor-pointer flex gap-2">
              <span class="text-sm">{ar.value ? 'اختياري' : 'Optional'}</span>
              <input
                type="checkbox"
                checked={filterState.levels.optional}
                onChange$={() => (filterState.levels.optional = !filterState.levels.optional)}
                class="checkbox checkbox-sm checked:checkbox-warning"
              />
            </label>
            <label class="p-2 rounded-sm hover:bg-front transition-all cursor-pointer flex gap-2">
              <span class="text-sm">{ar.value ? 'متقدم' : 'Advanced'}</span>
              <input
                type="checkbox"
                checked={filterState.levels.advanced}
                class="checkbox checkbox-sm checked:checkbox-error"
                onChange$={() => (filterState.levels.advanced = !filterState.levels.advanced)}
              />
            </label>
          </div>
        </div>
      )}

      <table class="table">
        <thead>
          <tr>
            {[
              { id: 'done', text: ar.value ? 'تم؟' : 'Done?' },
              { id: 'advice', text: ar.value ? 'التوصية' : 'Advice' },
              { id: 'level', text: ar.value ? 'المستوى' : 'Level' },
            ].map((item) => (
              <th key={item.id} class="cursor-pointer" onClick$={() => handleSort(item.id)}>
                <span class="flex items-center gap-0.5 hover:text-primary transition">
                  <Icon size={14} icon="sort" />
                  <span>{item.text}</span>
                </span>
              </th>
            ))}
            <th>{ar.value ? 'التفاصيل' : 'Details'}</th>
          </tr>
        </thead>
        <tbody>
          {filteredChecklist.sort(sortChecklist).map((item) => {
            const badgeColor = getBadgeClass(item.priority);
            const itemId = item.id;
            const isItemCompleted = isChecked(itemId);
            const isItemIgnored = isIgnored(itemId);
            return (
              <tr
                key={itemId}
                class={[
                  'rounded-xs transition-all',
                  isItemCompleted ? `bg-${badgeColor}/10` : '',
                  isItemIgnored ? 'bg-neutral/15' : '',
                  !isItemIgnored && !isItemCompleted ? `hover:bg-${badgeColor}/5` : '',
                ]}
              >
                <td class="text-center">
                  <input
                    type="checkbox"
                    class={`checkbox checked:checkbox-${badgeColor} hover:checkbox-${badgeColor}`}
                    id={`done-${itemId}`}
                    checked={isChecked(itemId)}
                    disabled={isIgnored(itemId)}
                    onClick$={() => {
                      const data = completed.value;
                      data[itemId] = !data[itemId];
                      setCompleted(data);
                    }}
                  />
                  <label for={`ignore-${itemId}`} class="text-small block opacity-50 mt-2">
                    {ar.value ? 'تجاهل' : 'Ignore'}
                  </label>
                  <input
                    type="checkbox"
                    id={`ignore-${itemId}`}
                    class={`toggle toggle-xs toggle-${badgeColor}`}
                    checked={isIgnored(itemId)}
                    onClick$={() => {
                      const ignoredData = ignored.value;
                      ignoredData[itemId] = !ignoredData[itemId];
                      setIgnored(ignoredData);

                      const completedData = completed.value;
                      completedData[itemId] = false;
                      setCompleted(completedData);
                    }}
                  />
                </td>
                <td>
                  <label
                    for={`done-${itemId}`}
                    class={`text-base font-bold ${isIgnored(itemId) ? 'line-through' : 'cursor-pointer'}`}
                  >
                    {item.point}
                  </label>
                </td>
                <td>
                  <div class={`badge gap-2 badge-${badgeColor}`}>
                    {ar.value ? priorityLabel(item.priority) : item.priority}
                  </div>
                </td>
                <td class={styles.checklistItemDescription}>
                  <div dangerouslySetInnerHTML={parseMarkdown(item.details)} />
                  {item.original && (
                    <details>
                      <summary class="link text-xs">النص الإنجليزي والمراجع</summary>
                      <div lang="en" dir="ltr" dangerouslySetInnerHTML={parseMarkdown(item.original)} />
                    </details>
                  )}
                </td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </>
  );
});
