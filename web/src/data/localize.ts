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
export function localize(sections: Sections, ar: boolean): Sections {
  const seen = new Set<string>();
  const duplicates = new Set<string>();
  for (const section of sections)
    for (const { point } of section.checklist) {
      if (seen.has(point)) duplicates.add(point);
      seen.add(point);
    }
  return sections.map((section) => {
    const copy = ar ? arabic[section.slug] : undefined;
    return {
      ...section,
      title: copy?.title ?? section.title,
      description: copy?.description ?? section.description,
      intro: copy?.intro ?? section.intro,
      originalIntro: copy ? section.intro : undefined,
      softwareLinks: section.softwareLinks?.map((link) => ({ ...link, title: copy?.tools[link.title] ?? link.title })),
      checklist: section.checklist.map((item) => {
        const translated = copy?.items[item.point];
        // Preserve existing storage keys. Qualify repeated titles by section.
        const oldKey = item.point.toLowerCase().replace(/ /g, '-');
        const duplicate = duplicates.has(item.point);
        return {
          ...item,
          id: duplicate ? section.slug + ':' + oldKey : oldKey,
          point: translated?.[0] ?? item.point,
          details: translated?.[1] ?? item.details,
          original: translated ? item.details : undefined,
        };
      }),
    };
  });
}
