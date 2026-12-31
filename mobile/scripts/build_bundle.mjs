import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);

function loadYamlModule() {
  try {
    return require('../../web/node_modules/js-yaml');
  } catch {
    return require('js-yaml');
  }
}

const yaml = loadYamlModule();
const scriptDir = dirname(fileURLToPath(import.meta.url));
const mobileDir = resolve(scriptDir, '..');
const repoRoot = resolve(mobileDir, '..');

const checklistYamlPath = resolve(repoRoot, 'personal-security-checklist.yml');
const checklistArPath = resolve(repoRoot, 'web/src/data/checklist.ar.json');
const articlesMetaPath = resolve(repoRoot, 'web/src/data/articles.json');
const articlesDir = resolve(repoRoot, 'articles');
const outputPath = resolve(mobileDir, 'assets/data/nexaryx_bundle.json');

const rawSections = yaml.load(readFileSync(checklistYamlPath, 'utf8'));
if (!Array.isArray(rawSections)) {
  throw new Error('personal-security-checklist.yml did not parse to an array');
}
const arabicMap = JSON.parse(readFileSync(checklistArPath, 'utf8'));
const rawArticles = JSON.parse(readFileSync(articlesMetaPath, 'utf8'));

// Replicate exact duplicate point detection and ID generation from web/src/data/localize.ts
const seenPoints = new Set();
const duplicatePoints = new Set();
for (const section of rawSections) {
  for (const item of section.checklist ?? []) {
    const point = String(item.point ?? '');
    if (seenPoints.has(point)) duplicatePoints.add(point);
    seenPoints.add(point);
  }
}

const sectionSlugs = new Set();
const itemIds = new Set();
let totalItems = 0;

const sections = rawSections.map((section) => {
  const slug = String(section.slug ?? '').trim();
  if (!slug || sectionSlugs.has(slug)) {
    throw new Error(`Invalid or duplicate section slug: "${slug}"`);
  }
  sectionSlugs.add(slug);

  const arSection = arabicMap[slug] ?? {};
  const arTools = arSection.tools ?? {};
  const arItems = arSection.items ?? {};

  const checklist = (section.checklist ?? []).map((item) => {
    const pointEn = String(item.point ?? '').trim();
    const detailsEn = String(item.details ?? '').trim();
    const priority = String(item.priority ?? 'Essential').trim();
    const key = pointEn.toLowerCase().replace(/ /g, '-');
    const id = duplicatePoints.has(item.point) ? `${slug}:${key}` : key;
    if (!id || itemIds.has(id)) {
      throw new Error(`Invalid or duplicate checklist item id: "${id}" in section "${slug}"`);
    }
    itemIds.add(id);

    const translated = arItems[item.point];
    const pointAr = translated?.[0] ? String(translated[0]).trim() : pointEn;
    const detailsAr = translated?.[1] ? String(translated[1]).trim() : detailsEn;

    return {
      id,
      priority,
      en: { point: pointEn, details: detailsEn },
      ar: { point: pointAr, details: detailsAr },
    };
  });

  totalItems += checklist.length;

  const softwareLinks = (section.softwareLinks ?? []).map((link) => {
    const titleEn = String(link.title ?? '').trim();
    return {
      titleEn,
      titleAr: arTools[titleEn] ? String(arTools[titleEn]).trim() : titleEn,
      url: String(link.url ?? '').trim(),
      description: String(link.description ?? '').trim(),
    };
  });

  return {
    slug,
    icon: String(section.icon ?? 'shield').trim(),
    color: String(section.color ?? 'gold').trim(),
    en: {
      title: String(section.title ?? '').trim(),
      description: String(section.description ?? '').trim(),
      intro: String(section.intro ?? '').trim(),
    },
    ar: {
      title: String(arSection.title ?? section.title ?? '').trim(),
      description: String(arSection.description ?? section.description ?? '').trim(),
      intro: String(arSection.intro ?? section.intro ?? '').trim(),
    },
    softwareLinks,
    checklist,
  };
});

const articles = rawArticles.map((article) => {
  const slug = String(article.slug ?? '').trim();
  const markdownFile = String(article.markdown ?? '').trim();
  const rawMd = readFileSync(resolve(articlesDir, markdownFile), 'utf8');
  const bodyEn = rawMd.replace(/^# [^\n]*\n/, '').trim();
  const ar = article.ar ?? {};
  return {
    slug,
    summary: true,
    en: {
      title: String(article.title ?? '').trim(),
      description: String(article.description ?? '').trim(),
      body: bodyEn,
      warning: String(article.warningMessage ?? '').trim(),
    },
    ar: {
      title: String(ar.title ?? article.title ?? '').trim(),
      description: String(ar.description ?? article.description ?? '').trim(),
      body: String(ar.body ?? '').trim(),
      warning: String(ar.warning ?? '').trim(),
    },
  };
});

// Sanity validation
if (sections.length < 12) {
  throw new Error(`Expected >= 12 sections, found ${sections.length}`);
}
if (totalItems < 250) {
  throw new Error(`Expected >= 250 checklist items, found ${totalItems}`);
}
if (articles.length < 5) {
  throw new Error(`Expected >= 5 articles, found ${articles.length}`);
}

const bundle = {
  version: 1,
  generatedFrom: 'personal-security-checklist',
  sections,
  articles,
};

mkdirSync(dirname(outputPath), { recursive: true });
writeFileSync(outputPath, JSON.stringify(bundle), 'utf8');
console.log(
  `Generated ${outputPath} (${sections.length} sections, ${totalItems} items, ${articles.length} articles)`,
);
