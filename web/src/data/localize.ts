import changes from './updates';
import translations from './checklist.ar.json';
import type { Sections } from '~/types/PSC';

interface ArabicSection {
  title: string;
  description: string;
  intro: string;
  tools: Record<string, string>;
  items: Record<string, string[]>;
}

const arabic: Record<string, ArabicSection> = translations;
export function localize(sections: Sections, ar: boolean, published = changes): Sections {
  const seen = new Set<string>();
  const duplicates = new Set<string>();
  for (const section of sections)
    for (const { point } of section.checklist) {
      if (seen.has(point)) duplicates.add(point);
      seen.add(point);
    }
  return sections.map((section) => {
    const copy = ar ? arabic[section.slug] : undefined;
    const updates = published.filter((c) => c.section === section.slug);
    const language = ar ? 'ar' : 'en';
    const info = updates.find((c) => c.kind === 'section');
    const list = section.checklist.map((item) => {
      const translated = copy?.items[item.point];
      const key = item.point.toLowerCase().replace(/ /g, '-');
      return {
        ...item,
        id: duplicates.has(item.point) ? section.slug + ':' + key : key,
        point: translated?.[0] ?? item.point,
        details: translated?.[1] ?? item.details,
        original: translated ? item.details : undefined,
      };
    });
    for (const change of updates.filter((c) => c.kind === 'item')) {
      const index = list.findIndex((i) => i.id === change.id);
      if (index >= 0) list.splice(index, 1);
      if (!change.hidden)
        list.splice(index < 0 ? list.length : index, 0, {
          id: change.id,
          priority: change.priority,
          point: change[language].title,
          details: change[language].body,
          original: ar ? change.en.body : undefined,
        });
    }
    return {
      ...section,
      title: info?.[language].title ?? copy?.title ?? section.title,
      description: info?.[language].description ?? copy?.description ?? section.description,
      intro: info?.[language].body ?? copy?.intro ?? section.intro,
      originalIntro: copy ? (info?.en.body ?? section.intro) : undefined,
      softwareLinks: section.softwareLinks?.map((link) => ({ ...link, title: copy?.tools[link.title] ?? link.title })),
      checklist: list,
    };
  });
}
