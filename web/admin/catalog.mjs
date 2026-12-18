import { readFileSync } from 'node:fs';
import { load } from 'js-yaml';
const read = (p) => readFileSync(new URL(p, import.meta.url), 'utf8');
const data = load(read('../../personal-security-checklist.yml'));
const arabic = JSON.parse(read('../src/data/checklist.ar.json'));
const catalog = JSON.parse(read('../src/data/articles.json')).map((a) => ({
  kind: 'article',
  id: a.slug,
  section: '',
  summary: true,
  ar: a.ar,
  en: {
    title: a.title,
    description: a.description,
    warning: a.warningMessage,
    body: read('../../articles/' + a.markdown)
      .replace(/^# [^\n]*\n/, '')
      .trim(),
  },
}));
const points = data.flatMap((s) => s.checklist.map((i) => i.point));
for (const s of data) {
  const ar = arabic[s.slug];
  const copy = (x) => ({ title: x.title, description: x.description, body: x.intro });
  catalog.push({ kind: 'section', section: s.slug, id: s.slug, en: copy(s), ar: copy(ar) });
  for (const item of s.checklist) {
    const { point, details, priority } = item;
    const [title, body] = ar.items[point];
    const id =
      (points.indexOf(point) !== points.lastIndexOf(point) ? s.slug + ':' : '') +
      point.toLowerCase().replace(/ /g, '-');
    catalog.push({
      kind: 'item',
      section: s.slug,
      id,
      priority,
      en: { title: point, body: details },
      ar: { title, body },
    });
  }
}
export default catalog;
