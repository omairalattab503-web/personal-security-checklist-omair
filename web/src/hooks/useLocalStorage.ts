import type { Sections } from '~/types/PSC';
import { type Signal, $, type QRL, useOnWindow, useStore } from '@builder.io/qwik';

export function useLocalStorage(
  key: string,
  initialState: any,
  sections?: Signal<Sections>,
): [any, QRL<(value: any) => void>] {
  const store = useStore({ value: initialState });

  useOnWindow(
    'load',
    $(() => {
      try {
        const item = window.localStorage.getItem(key);
        if (!item) {
          window.localStorage.setItem(key, JSON.stringify(initialState));
        }
        const saved = item ? JSON.parse(item) : initialState;
        if (key === 'PSC_PROGRESS' || key === 'PSC_IGNORED') {
          // A legacy key represented every occurrence of a repeated title.
          for (const section of sections?.value ?? []) {
            for (const { id } of section.checklist) {
              if (!id.includes(':')) continue;
              const legacy = id.slice(id.indexOf(':') + 1);
              if (!(id in saved) && legacy in saved) saved[id] = saved[legacy];
            }
          }
        }
        store.value = saved;
      } catch (error) {
        console.log(error);
        store.value = initialState;
      }
    }),
  );

  const setValue$ = $((value: any) => {
    try {
      store.value = value;
      if (typeof window !== 'undefined') {
        window.localStorage.setItem(key, JSON.stringify(value));
      }
    } catch (error) {
      console.log(error);
    }
  });

  return [store, setValue$];
}
