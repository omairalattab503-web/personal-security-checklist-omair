// src/routes/articles/[slug].tsx
import { useArabic } from '~/store/language';
import { component$ } from '@builder.io/qwik';
import { type DocumentHead, type StaticGenerateHandler, useLocation } from '@builder.io/qwik-city';
import { render } from '~/data/markdown.mjs';

import { catalog } from '~/data/articles';
import { usePublished } from '~/routes/layout';

import styles from './article.module.css';

export default component$(() => {
  const location = useLocation();
  const ar = useArabic();
  const articles = catalog(usePublished().value);

  const slug = location.params.slug;
  const article = articles.find((a) => a.slug === slug);

  if (!article) return <div>{ar.value ? 'المقال غير موجود' : '404 Article Not Found'}</div>;
  const originals = import.meta.glob<string>('../../../../../articles/[0-9]*.md', {
    query: '?raw',
    import: 'default',
    eager: true,
  });
  const arabic = article.only ? article.only === 'ar' : ar.value;
  const content = article.body ?? originals['../../../../../articles/' + article.markdown].replace(/^# [^\n]*\n/, '');
  const warning = arabic ? article.ar.warning : article.warningMessage;
  return (
    <article
      lang={arabic ? 'ar' : 'en'}
      dir={arabic ? 'rtl' : 'ltr'}
      class={['wrap content-box reading prose', styles.psc_article]}
    >
      {warning && (
        <div role="alert" class={styles.notice}>
          <svg
            xmlns="http://www.w3.org/2000/svg"
            class="stroke-current shrink-0 h-6 w-6"
            fill="none"
            viewBox="0 0 24 24"
          >
            <path
              stroke-linecap="round"
              stroke-linejoin="round"
              stroke-width="2"
              d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z"
            />
          </svg>
          <span>
            <b>{arabic ? 'تنبيه' : 'Warning'}</b> <span>{warning}</span>
          </span>
        </div>
      )}

      <h1>{arabic ? article.ar.title : article.title}</h1>
      {arabic && article.summary && <p>نسخة عربية مختصرة</p>}
      <div dangerouslySetInnerHTML={render(arabic ? article.ar.body : content) as string} />
      {arabic && article.summary && (
        <details>
          <summary class="link">المقال الكامل والمراجع بالإنجليزية</summary>
          <div lang="en" dir="ltr" dangerouslySetInnerHTML={render(content) as string} />
        </details>
      )}
    </article>
  );
});

export const head: DocumentHead = ({ params, resolveValue }) => {
  const a = catalog(resolveValue(usePublished)).find((a) => a.slug === params.slug);
  return a
    ? {
        title: a.title + ' | NEXARYX',
        frontmatter: {
          titleAr: a.ar.title + ' | NEXARYX',
          descriptionAr: a.ar.description,
          descriptionEn: a.description,
        },
      }
    : {};
};

export const onStaticGenerate: StaticGenerateHandler = () => ({
  params: catalog().map((article) => ({ slug: article.slug })),
});
