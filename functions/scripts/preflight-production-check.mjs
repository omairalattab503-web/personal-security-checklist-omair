#!/usr/bin/env node
/**
 * Read-Only Production Activation Preflight Check (Phase 04 M10-A -> M10-B)
 *
 * Performs ZERO writes, ZERO deploys, and ZERO billing modifications.
 * Validates local artifacts, rules, indexes, fixture schemas, and secret hygiene.
 */

import fs from 'node:fs';
import path from 'node:path';
import { validateTextPostFixture } from '../lib/src/publishing/textCli.js';

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')), '../..');
const checks = [];

function check(name, fn) {
  try {
    const detail = fn();
    checks.push({ name, ok: true, detail });
  } catch (err) {
    checks.push({
      name,
      ok: false,
      detail: err instanceof Error ? err.message : String(err),
    });
  }
}

check('firebase.json Hosting target & CSP headers', () => {
  const fb = JSON.parse(fs.readFileSync(path.join(root, 'firebase.json'), 'utf8'));
  if (fb.hosting?.target !== 'admin') throw new Error('hosting.target !== admin');
  const keys = (fb.hosting.headers?.[0]?.headers ?? []).map((h) => h.key);
  for (const k of ['Content-Security-Policy', 'Strict-Transport-Security', 'X-Frame-Options', 'X-Content-Type-Options']) {
    if (!keys.includes(k)) throw new Error(`Missing header ${k}`);
  }
  return 'target=admin, CSP/HSTS/XFO/nosniff present';
});

check('.firebaserc cyberelle-admin mapping', () => {
  const rc = JSON.parse(fs.readFileSync(path.join(root, '.firebaserc'), 'utf8'));
  const target = rc.targets?.['cyberelle-security']?.hosting?.admin ?? [];
  if (!target.includes('cyberelle-admin')) throw new Error('Missing cyberelle-admin mapping');
  return 'cyberelle-security -> cyberelle-admin';
});

check('firestore.rules M9 /public_posts & staff-only /posts', () => {
  const rules = fs.readFileSync(path.join(root, 'firestore.rules'), 'utf8');
  if (!rules.includes('match /public_posts/{postId}')) throw new Error('Missing /public_posts match');
  if (!rules.includes('resource.data.publishedAt <= request.time')) throw new Error('Missing publishedAt <= request.time');
  if (!rules.includes('match /notification_rate_limits/{bucketId}')) throw new Error('Missing rate limit deny block');
  if (!rules.includes('match /notification_idempotency/{keyHash}')) throw new Error('Missing idempotency deny block');
  return 'All M9 rules guards present';
});

check('firestore.indexes.json composite index count', () => {
  const idx = JSON.parse(fs.readFileSync(path.join(root, 'firestore.indexes.json'), 'utf8'));
  const pubCount = (idx.indexes ?? []).filter((i) => i.collectionGroup === 'public_posts').length;
  if (pubCount < 5) throw new Error(`Expected >= 5 public_posts indexes, found ${pubCount}`);
  return `${idx.indexes.length} total (${pubCount} public_posts)`;
});

check('functions/lib compiled entrypoint', () => {
  const entry = path.join(root, 'functions/lib/src/index.js');
  if (!fs.existsSync(entry)) throw new Error('functions/lib/src/index.js missing (run npm --prefix functions run build)');
  return 'compiled JS ready';
});

check('12 bilingual text-only awareness posts fixture', () => {
  const raw = JSON.parse(fs.readFileSync(path.join(root, 'functions/fixtures/awareness-posts-12.json'), 'utf8'));
  const v = validateTextPostFixture(raw);
  if (v.posts.length !== 12) throw new Error(`Expected 12 posts, found ${v.posts.length}`);
  return `${v.posts.length} posts, ${v.tags.length} tags validated`;
});

check('admin-portal/dist secret hygiene', () => {
  const dist = path.join(root, 'admin-portal/dist');
  if (!fs.existsSync(dist)) throw new Error('admin-portal/dist missing');
  const bad = ['CLOUDINARY_API_SECRET', 'BEGIN PRIVATE KEY', 'ADMIN_PASSWORD', 'service_account'];
  const walk = (dir) => {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
      const p = path.join(dir, e.name);
      if (e.isDirectory()) walk(p);
      else if (/\.(js|css|html)$/.test(e.name)) {
        const text = fs.readFileSync(p, 'utf8');
        for (const b of bad) {
          if (text.includes(b)) throw new Error(`Forbidden token '${b}' in ${p}`);
        }
      }
    }
  };
  walk(dist);
  return 'Zero secret patterns found';
});

let failed = 0;
for (const c of checks) {
  console.log(`${c.ok ? '[PASS]' : '[FAIL]'} ${c.name}: ${c.detail}`);
  if (!c.ok) failed++;
}

if (failed > 0) {
  console.error(`\nPreflight finished with ${failed} failure(s).`);
  process.exit(1);
}
console.log('\nPREFLIGHT_OK: All local M10-A activation prerequisites verified (zero remote writes).');
