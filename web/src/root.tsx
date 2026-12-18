import { Language, setLanguage } from './store/language';
import { $, useSignal, useOnDocument, useContextProvider, component$, useStyles$ } from '@builder.io/qwik';
import { QwikCityProvider, RouterOutlet, ServiceWorkerRegister } from '@builder.io/qwik-city';
import { RouterHead } from './components/router-head/router-head';

import tailwind from './styles/tailwind.css?inline';

import './styles/global.css';

export default component$(() => {
  useStyles$(tailwind);
  const ar = useSignal(false);
  useContextProvider(Language, ar);
  useOnDocument(
    'qinit',
    $(() => {
      try {
        ar.value = localStorage.getItem('PSC_LANGUAGE') === 'ar';
      } catch {
        /* Use English by default. */
      }
      setLanguage(ar.value);
    }),
  );
  /**
   * The root of a QwikCity site always start with the <QwikCityProvider> component,
   * immediately followed by the document's <head> and <body>.
   *
   * Don't remove the `<head>` and `<body>` elements.
   */

  return (
    <QwikCityProvider>
      <head>
        <meta charSet="utf-8" />
        {/* Static pages start in English. Apply the saved direction before first paint. */}
        <script
          dangerouslySetInnerHTML={`try {
  if (localStorage.getItem('PSC_LANGUAGE') === 'ar') {
    document.documentElement.lang = 'ar';
    document.documentElement.dir = 'rtl';
  }
} catch {}`}
        />
        <link
          rel="preload"
          as="font"
          href="/fonts/manrope-latin-wght-normal.woff2"
          type="font/woff2"
          crossOrigin="anonymous"
        />
        <RouterHead />
        <ServiceWorkerRegister />
      </head>
      <body lang={ar.value ? 'ar' : 'en'} data-theme="dark" class="flex flex-col justify-between min-h-screen">
        <RouterOutlet />
      </body>
    </QwikCityProvider>
  );
});
