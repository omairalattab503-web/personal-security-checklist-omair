import { useArabic } from '~/store/language';
import { useDocumentHead, useLocation } from '@builder.io/qwik-city';

import { component$ } from '@builder.io/qwik';

export const RouterHead = component$(() => {
  const ar = useArabic();
  const head = useDocumentHead();
  const loc = useLocation();
  const { titleAr, descriptionAr, descriptionEn } = head.frontmatter;
  const title = ar.value
    ? typeof titleAr === 'string'
      ? titleAr
      : 'NEXARYX | قائمة الأمان الرقمي الشخصي'
    : head.title || 'NEXARYX | Personal Security Checklist';
  const description = ar.value
    ? typeof descriptionAr === 'string'
      ? descriptionAr
      : 'دليلك لتأمين حياتك الرقمية وحماية خصوصيتك'
    : typeof descriptionEn === 'string'
      ? descriptionEn
      : 'The ultimate personal security checklist to secure your digital life';

  return (
    <>
      {/* Basics */}
      <title>{title}</title>
      <meta name="description" content={description} />

      {/* Site config */}
      <link rel="canonical" href={new URL(loc.url.pathname, loc.url.origin).href} />
      <meta name="viewport" content="width=device-width, initial-scale=1.0" />
      <link rel="icon" type="image/png" href="/favicon.png" />
      <link rel="apple-touch-icon" href="/favicon.png" />
      <meta name="theme-color" content="#0b0b0c" />
      <link rel="manifest" href="/manifest.json" />

      {/* Open Graph / Facebook */}
      <meta property="og:type" content="website" />
      <meta property="og:url" content={new URL(loc.url.pathname, loc.url.origin).href} />
      <meta property="og:title" content={title} />
      <meta property="og:description" content={description} />
      <meta property="og:image" content={new URL('/banner.png', loc.url).href} />

      {/* Twitter */}
      <meta name="twitter:card" content="summary_large_image" />
      <meta name="twitter:url" content={new URL(loc.url.pathname, loc.url.origin).href} />
      <meta name="twitter:title" content={title} />
      <meta name="twitter:description" content={description} />
      <meta name="twitter:image" content={new URL('/banner.png', loc.url).href} />

      {head.meta
        .filter((m) => !ar.value || m.name !== 'description')
        .map((m) => (
          <meta key={m.key} {...m} />
        ))}

      {head.links.map((l) => (
        <link key={l.key} {...l} />
      ))}

      {head.styles.map((s) => (
        <style
          key={s.key}
          {...s.props}
          {...(s.props?.dangerouslySetInnerHTML ? {} : { dangerouslySetInnerHTML: s.style })}
        />
      ))}

      {head.scripts.map((s) => (
        <script
          key={s.key}
          {...s.props}
          {...(s.props?.dangerouslySetInnerHTML ? {} : { dangerouslySetInnerHTML: s.script })}
        />
      ))}
    </>
  );
});
