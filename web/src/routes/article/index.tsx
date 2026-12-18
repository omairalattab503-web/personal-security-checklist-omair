import { useArabic } from '~/store/language';
import { component$ } from '@builder.io/qwik';
import articles from '~/data/articles';
import Glyph from '~/components/core/glyph';

export default component$(() => {
  const ar = useArabic();
  return (
    <section class="wrap library">
      <h1 class="page-title">{ar.value ? 'المقالات والأدلة' : 'Articles & guides'}</h1>
      <div class="tiles">
        {articles.map((article) => (
          <a
            dir={article.only ? (article.only === 'ar' ? 'rtl' : 'ltr') : undefined}
            lang={article.only}
            key={article.slug}
            class="tile"
            href={'/article/' + article.slug + '/'}
          >
            <div class="between">
              <span class="medallion">
                <Glyph icon="book" size={24} />
              </span>
              <Glyph icon="next" class="flip up-arrow" />
            </div>
            <h3>{ar.value ? article.ar.title : article.title}</h3>
            <p>{ar.value ? article.ar.description : article.description}</p>
          </a>
        ))}
      </div>
    </section>
  );
});
