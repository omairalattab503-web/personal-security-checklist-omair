import sharp from 'sharp';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { check, edit, merge } from './editor.mjs';
import base from './catalog.mjs';

const digest = (b) => createHash('sha256').update(b).digest('hex');
const maxMedia = 32000000;
export const images = (state) =>
  new Set([...JSON.stringify(state).matchAll(/\/media\/([a-f0-9]{64})\.webp/g)].map((m) => m[1]));
export function storage(dir) {
  const folder = join(dir, 'media');
  mkdirSync(folder, { recursive: true });
  const file = (id) => join(folder, id + '.webp');
  async function upload(encoded) {
    check(typeof encoded === 'string' && encoded.length <= 7000000, 'صورة غير صالحة أو كبيرة جدًا');
    const input = Buffer.from(encoded, 'base64');
    check(input.length <= 5242880, 'صورة غير صالحة أو كبيرة جدًا');
    try {
      const image = sharp(input, { limitInputPixels: 25000000 });
      const meta = await image.metadata();
      check(['jpeg', 'png', 'webp'].includes(meta.format));
      const bytes = await image
        .rotate()
        .resize({ width: 1920, height: 1920, fit: 'inside', withoutEnlargement: true })
        .webp({ quality: 84 })
        .toBuffer();
      const id = digest(bytes);
      if (!existsSync(file(id))) writeFileSync(file(id), bytes);
      return '/media/' + id + '.webp';
    } catch {
      check(false, 'استخدم صورة PNG أو JPEG أو WebP بحد أقصى 5 ميغابايت و25 مليون بكسل');
    }
  }
  function backup(state) {
    const media = {};
    let size = 0;
    for (const id of images(state)) {
      check(existsSync(file(id)), 'صورة مفقودة');
      const bytes = readFileSync(file(id));
      size += bytes.length;
      check(size <= maxMedia, 'حجم الصور يتجاوز حد النسخة الاحتياطية');
      media[id] = bytes.toString('base64');
    }
    return { ...state, media };
  }
  async function restore(snapshot, revision) {
    check(
      Array.isArray(snapshot?.updates) &&
        Array.isArray(snapshot?.drafts) &&
        snapshot.updates.length + snapshot.drafts.length <= 2000,
      'ملف النسخة غير صالح',
    );
    let updates = [];
    for (const record of snapshot.updates) {
      check(
        record && typeof record.id === 'string' && !updates.some((x) => x.kind === record.kind && x.id === record.id),
      );
      const exists = base.some((x) => x.kind === record.kind && x.id === record.id);
      updates = edit(base, updates, { record, action: exists ? 'save' : 'create' });
      if (record.hidden) updates = edit(base, updates, { record, action: 'hide' });
    }
    const drafts = [];
    for (const draft of snapshot.drafts) {
      validateDraft(draft, updates);
      check(!drafts.some((x) => x.id === draft.id && x.kind === draft.kind));
      drafts.push(draft);
    }
    check(Buffer.byteLength(JSON.stringify(drafts)) <= 8000000, 'مساحة المسودات ممتلئة');
    const next = { revision: revision + 1, updates, drafts };
    const files = [];
    let size = 0;
    for (const id of images(next)) {
      const value = snapshot.media?.[id];
      check(typeof value === 'string', 'صورة مفقودة');
      const bytes = Buffer.from(value, 'base64');
      size += bytes.length;
      check(size <= maxMedia && digest(bytes) === id);
      const image = sharp(bytes, { limitInputPixels: 25000000 });
      check((await image.metadata()).format === 'webp');
      await image.stats();
      files.push([id, bytes]);
    }
    for (const [id, bytes] of files) if (!existsSync(file(id))) writeFileSync(file(id), bytes);
    return next;
  }
  return { upload, backup, restore, file };
}
export function validateDraft(r, updates) {
  check(['article', 'section', 'item'].includes(r?.kind) && typeof r.id === 'string' && r.id.length <= 300);
  check(
    ['ar', 'en'].every(
      (lang) =>
        r[lang] &&
        typeof r[lang] === 'object' &&
        !Array.isArray(r[lang]) &&
        ['title', 'body', 'warning', 'description'].every((k) => typeof (r[lang][k] ?? '') === 'string'),
    ),
  );
  const existing = merge(base, updates).find((x) => x.kind === r.kind && r.id === x.id);
  check(
    existing
      ? existing.section === r.section || r.kind === 'article'
      : r.kind !== 'section' && /^[a-z0-9]+(-[a-z0-9]+)*$/.test(r.id) && r.id.length <= 90,
    'اختر رابطًا بحروف إنجليزية صغيرة وأرقام وشرطات',
  );
  check(r.kind === 'article' || base.some((x) => x.kind === 'section' && x.id === r.section));
}
