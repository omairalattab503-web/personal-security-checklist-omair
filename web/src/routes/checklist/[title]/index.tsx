import { useArabic } from '~/store/language';
import { component$, useContext } from '@builder.io/qwik';
import { useLocation, type StaticGenerateHandler } from '@builder.io/qwik-city';
import { usePublished } from '~/routes/layout';
import { localize } from '~/data/localize';
import { type DocumentHead } from '@builder.io/qwik-city';
import { render } from '~/data/markdown.mjs';

import Icon from '~/components/core/glyph';
import checklistData from '~/data/checklist';
import { ChecklistContext } from '~/store/checklist-context';
import type { Section } from '~/types/PSC';
import Table from '~/components/psc/checklist-table';

export default component$(() => {
  const ar = useArabic();
  const checklists = useContext(ChecklistContext);

  const loc = useLocation();
  const slug = loc.params.title;

  const section: Section | undefined = checklists.value.find((item: Section) => item.slug === slug);

  const parseMarkdown = (text: string | undefined): string => {
    return render(text || '') as string;
  };

  return (
    <div class="wrap">
      <article class="content-box">
        <h1 class={['gap-2 text-5xl font-bold capitalize flex']}>
          <Icon size={36} icon={section?.icon || 'star'} />
          <span>{section?.title}</span>
        </h1>
        <div class="py-2 subtext" dangerouslySetInnerHTML={parseMarkdown(section?.intro)} />

        {section?.originalIntro && (
          <details class="mb-3">
            <summary class="link text-sm">المقدمة الإنجليزية والمراجع</summary>
            <div lang="en" dir="ltr" dangerouslySetInnerHTML={parseMarkdown(section.originalIntro)} />
          </details>
        )}
        <div class="overflow-x-auto">{section && <Table section={section} />}</div>

        {section && section.softwareLinks && (
          <>
            <div class="divider my-4">{ar.value ? 'روابط مفيدة' : 'Useful Links'}</div>
            <h3 class="text-xl my-2">{ar.value ? 'موارد وأدوات' : 'Resources & tools'}</h3>
            <ul class="list-disc ps-4">
              {section.softwareLinks.map((link, index) => (
                <li key={index}>
                  <a class="link link-primary" href={link.url} title={link.description}>
                    {link.title} · <bdi dir="ltr">{new URL(link.url).hostname}</bdi>
                  </a>
                </li>
              ))}
            </ul>
          </>
        )}
      </article>
    </div>
  );
});

export const head: DocumentHead = ({ params, resolveValue }) => {
  const changes = resolveValue(usePublished);
  const get = (ar: boolean) => localize(checklistData, ar, changes).find((s) => s.slug === params.title);
  const en = get(false),
    ar = get(true);
  return en && ar
    ? {
        title: en.title + ' | NEXARYX',
        frontmatter: { titleAr: ar.title + ' | NEXARYX', descriptionAr: ar.description, descriptionEn: en.description },
      }
    : {};
};
export const onStaticGenerate: StaticGenerateHandler = () => ({
  params: checklistData.map((section) => ({ title: section.slug })),
});
