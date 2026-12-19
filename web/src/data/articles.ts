import base from './articles.json';
import changes, { type Change } from './updates';
interface Article {
  ar: { title: string; description: string; body: string; warning?: string };
  title: string;
  description: string;
  slug: string;
  markdown?: string;
  body?: string;
  summary?: boolean;
  warningMessage?: string;
  only?: 'ar' | 'en';
}
export function catalog(updates: Change[] = changes) {
  const articles: Article[] = base.map((a) => ({ ...a, summary: true }));
  for (const record of updates.filter((c) => c.kind === 'article')) {
    const index = articles.findIndex((a) => a.slug === record.id);
    if (index >= 0) articles.splice(index, 1);
    if (record.hidden) continue;
    const en = record.en.title ? record.en : record.ar;
    const ar = record.ar.title ? record.ar : record.en;
    const article: Article = {
      slug: record.id,
      ar,
      title: en.title,
      description: en.description,
      body: en.body,
      warningMessage: en.warning,
      summary: record.summary,
      only: !record.ar.title ? 'en' : !record.en.title ? 'ar' : undefined,
    };
    articles.splice(Math.max(0, index), 0, article);
  }
  return articles;
}
export default catalog();
