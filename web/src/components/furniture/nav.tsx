import artwork from '~/media/nexaryx.svg?url';
import { component$, useSignal } from '@builder.io/qwik';
import { useLocation } from '@builder.io/qwik-city';
import { useArabic, setLanguage } from '~/store/language';
import { useTheme } from '~/store/theme-store';
import Glyph from '~/components/core/glyph';

export default component$(() => {
  const ar = useArabic();
  const loc = useLocation();
  const menu = useSignal(false);
  const dialog = useSignal<HTMLDialogElement>();
  const { theme, setTheme } = useTheme();
  const pages = [
    ['/', 'الرئيسية', 'Home'],
    ['/checklist/', 'قوائم الأمان', 'Checklists'],
    ['/article/', 'المقالات', 'Articles'],
    ['/about/', 'عن المنصة', 'About'],
    ['/developer/', 'عن المطوّر', 'Developer'],
  ];
  const mode = ar.value ? 'تبديل المظهر' : 'Switch theme';
  const settings = ar.value ? 'الإعدادات' : 'Settings';
  return (
    <header class="topbar">
      <div class="wrap top-inner">
        <a class="wordmark" dir="ltr" href="/">
          <img width="37" height="32" src={artwork} alt="" />
          NEXARYX
        </a>
        <nav id="pages" class={{ 'is-open': menu.value }}>
          {pages.map(([href, arabic, en]) => (
            <a
              key={href}
              href={href}
              aria-current={
                (href === '/' ? loc.url.pathname === '/' : loc.url.pathname.startsWith(href)) ? 'page' : undefined
              }
            >
              {ar.value ? arabic : en}
            </a>
          ))}
        </nav>
        <div class="tools">
          <button
            class="lang-btn"
            lang={ar.value ? 'en' : 'ar'}
            onClick$={() => {
              ar.value = !ar.value;
              setLanguage(ar.value);
            }}
          >
            <Glyph icon="lang" size={17} />
            <span>{ar.value ? 'English' : 'العربية'}</span>
          </button>
          <button
            class="icon-btn"
            title={mode}
            aria-label={mode}
            onClick$={() => setTheme(theme.theme === 'light' ? 'dark' : 'light')}
          >
            <Glyph icon={theme.theme === 'light' ? 'moon' : 'sun'} />
          </button>
          <button class="icon-btn" title={settings} aria-label={settings} onClick$={() => dialog.value?.showModal()}>
            <Glyph icon="settings" />
          </button>
          <button
            class="icon-btn burger"
            aria-controls="pages"
            aria-label={ar.value ? 'القائمة' : 'Menu'}
            aria-expanded={menu.value}
            onClick$={() => (menu.value = !menu.value)}
          >
            <Glyph icon={menu.value ? 'close' : 'menu'} />
          </button>
        </div>
      </div>
      <dialog ref={dialog} class="modal">
        <div class="modal-box nx-modal">
          <div class="between">
            <h2>{settings}</h2>
            <button class="icon-btn" aria-label={ar.value ? 'إغلاق' : 'Close'} onClick$={() => dialog.value?.close()}>
              <Glyph icon="close" />
            </button>
          </div>
          <label class="between">
            <span>{ar.value ? 'المظهر' : 'Theme'}</span>
            <select class="select w-36" onChange$={(_, el) => setTheme(el.value)}>
              <option value="dark" selected={theme.theme !== 'light'}>
                {ar.value ? 'فحمي' : 'Charcoal'}
              </option>
              <option value="light" selected={theme.theme === 'light'}>
                {ar.value ? 'فاتح' : 'Light'}
              </option>
            </select>
          </label>
          <p>
            {ar.value
              ? 'يُحفظ تقدّمك في هذا المتصفح على جهازك.'
              : 'Your progress is saved in this browser on this device.'}
          </p>
          <button
            class="btn btn-outline btn-error"
            onClick$={() => {
              if (confirm(ar.value ? 'هل تريد مسح التقدّم والبنود المتجاهلة؟' : 'Clear progress and ignored items?')) {
                for (const key of ['PSC_PROGRESS', 'PSC_IGNORED', 'PSC_CLOSE_WELCOME']) localStorage.removeItem(key);
                location.reload();
              }
            }}
          >
            {ar.value ? 'مسح التقدّم' : 'Reset progress'}
          </button>
        </div>
        <form method="dialog" class="modal-backdrop">
          <button aria-label={ar.value ? 'إغلاق' : 'Close'} />
        </form>
      </dialog>
    </header>
  );
});
