import { createContextId, useContext, type Signal } from '@builder.io/qwik';

export const Language = createContextId<Signal<boolean>>('psc.arabic');
export const useArabic = () => useContext(Language);
export function setLanguage(arabic: boolean) {
  const lang = arabic ? 'ar' : 'en';
  document.documentElement.lang = lang;
  document.documentElement.dir = arabic ? 'rtl' : 'ltr';
  try {
    localStorage.setItem('PSC_LANGUAGE', lang);
  } catch {
    // Switching languages still works when storage is blocked.
  }
}
export function priorityLabel(priority: string) {
  return (
    ({ essential: 'أساسي', optional: 'اختياري', advanced: 'متقدم' } as Record<string, string>)[
      priority.toLowerCase()
    ] ?? priority
  );
}
