// src/routes/articles/[slug].tsx
import { useArabic } from '~/store/language';
import { component$ } from '@builder.io/qwik';
import { type DocumentHead, type StaticGenerateHandler, useLocation } from '@builder.io/qwik-city';
import { marked } from 'marked';

import articles from '~/data/articles';

import styles from './article.module.css';

export default component$(() => {
  const location = useLocation();
  const ar = useArabic();

  const slug = location.params.slug;
  const article = articles.find((a) => a.slug === slug);

  const parseMarkdown = (text: string | undefined): string => {
    if (!text) return '';

    // Custom renderer
    const renderer = new marked.Renderer();

    // Override function to handle headings
    renderer.heading = function ({ tokens, depth }) {
      const text = this.parser.parseInline(tokens);
      const escapedText = text.toLowerCase().replace(/[^\w]+/g, '-');
      return `<h${depth} id="${escapedText}">${text}</h${depth}>`;
    };

    // Sanitize the input to remove <script> tags
    const sanitizeHtml = (html: string): string => {
      return html.replace(/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/gi, '');
    };

    // Parse the markdown, then sanitize the HTML to remove <script> tags
    const rawHtml = marked.parse(text, { async: false, renderer }) as string;
    const sanitizedHtml = sanitizeHtml(rawHtml);

    return sanitizedHtml;
  };

  if (!article) return <div>{ar.value ? 'المقال غير موجود' : '404 Article Not Found'}</div>;
  const originals = import.meta.glob<string>('../../../../../articles/[0-9]*.md', {
    query: '?raw',
    import: 'default',
    eager: true,
  });
  const content = originals['../../../../../articles/' + article.markdown];
  const warning = ar.value ? article.ar.warning : article.warningMessage;
  return (
    <article class={['wrap content-box reading prose', styles.psc_article]}>
      {warning && (
        <div role="alert" class="alert alert-warning opacity-75 mb-4">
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
            <b>{ar.value ? 'تنبيه' : 'Warning'}</b> {warning}
          </span>
        </div>
      )}

      {ar.value ? (
        <>
          <h1>{article.ar.title}</h1>
          <p>نسخة عربية مختصرة</p>
          <div dangerouslySetInnerHTML={marked.parse(article.ar.body, { async: false }) as string} />
          <details>
            <summary class="link">المقال الكامل والمراجع بالإنجليزية</summary>
            <div lang="en" dir="ltr" dangerouslySetInnerHTML={parseMarkdown(content)} />
          </details>
        </>
      ) : (
        <div dangerouslySetInnerHTML={parseMarkdown(content)} />
      )}
    </article>
  );
});

export const head: DocumentHead = {
  title: 'NEXARYX | Articles',
  meta: [
    {
      name: 'description',
      content: '',
    },
  ],
};

export const onStaticGenerate: StaticGenerateHandler = () => ({
  params: articles.map((article) => ({ slug: article.slug })),
});
