// Run from web after build.client and build.preview, with no concurrent builds.
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { mkdtempSync, rmSync } from 'node:fs';
import { once } from 'node:events';
import sharp from 'sharp';
import { TOTP } from 'otpauth';
const origin = 'http://127.0.0.1:5198';
const data = mkdtempSync(join(tmpdir(), 'nexaryx-test-'));
let cookie = '';
const server = spawn(process.execPath, ['admin/server.mjs'], {
  env: { ...process.env, SITE_ORIGIN: origin, PORT: '5198', NEXARYX_DATA: data, NEXARYX_PREBUILT: '1' },
  stdio: ['ignore', 'pipe', 'inherit'],
});
try {
  await Promise.race([
    once(server.stdout, 'data'),
    once(server, 'exit').then(() => {
      throw Error('Server failed to start');
    }),
  ]);
  async function api(path, input = {}, status = 200) {
    const res = await fetch(origin + '/api/admin/' + path, {
      method: 'POST',
      headers: { origin, 'content-type': 'application/json', cookie },
      body: JSON.stringify(input),
    });
    cookie = res.headers.get('set-cookie')?.split(';')[0] ?? cookie;
    const result = await res.json();
    assert.equal(res.status, status, result.error);
    return result;
  }
  async function get(path, status = 200) {
    const res = await fetch(origin + path);
    assert.equal(res.status, status, path);
    return res.text();
  }
  await api('backup', {}, 401);
  const password = randomUUID(),
    next = randomUUID();
  await api('setup', { password });
  const oldCookie = cookie;
  await api('password', { password, next });
  assert.notEqual(oldCookie, cookie);
  cookie = oldCookie;
  await api('list', {}, 401);
  await api('login', { password }, 401);
  await api('login', { password: next });
  const { secret } = await api('enroll', { password: next });
  const code = new TOTP({ secret }).generate();
  const { codes } = await api('enable', { password: next, code });
  assert.equal((await api('status')).twoFactor, true);
  assert(!JSON.stringify(await api('backup')).includes(secret));
  await api('logout');
  await api('login', { password: next }, 401);
  await api('login', { password: next, code }, 401);
  await api('login', { password: next, code: codes[0] });
  await api('logout-all', { password: next, code: codes[1] });
  await api('list', {}, 401);
  await api('login', { password: next, code: codes[0] }, 401);
  await api('login', { password: next, code: codes[2] });
  await api('disable', { password: next, code: codes[3] });
  assert.equal((await api('status')).twoFactor, false);
  console.log('Password, session invalidation, two-factor login and single-use recovery OK');
  const routes = [...(await get('/sitemap.xml')).matchAll(/<loc>(.*?)<\/loc>/g)].map((m) => new URL(m[1]).pathname);
  const titles = new Set();
  for (const path of routes) {
    const page = await get(path);
    const title = page.match(/<title[^>]*>(.*?)<\/title>/)?.[1];
    assert.ok(title && !titles.has(title), title);
    if (path === '/checklist/') assert.equal((page.match(/<details\b/g) || []).length, 12);
    if (path === '/article/privacy-gadgets/') {
      const images = [...page.matchAll(/<img[^>]*src="(\/devices\/[^"]+\.svg)"/g)];
      assert.equal(new Set(images.map((m) => m[1])).size, 23);
      for (const [, url] of images) assert.match(await get(url), /<svg /);
    }
    if (path.startsWith('/article/')) assert.doesNotMatch(page, /&lt;br\s*\/?&gt;|i\.ibb\.co\//i);
    titles.add(title);
    for (const [, id] of page.matchAll(/href="#([^"]+)"/g))
      assert.ok(page.includes('id="' + id + '"'), path + '#' + id);
  }
  console.log(titles.size, 'unique titles, section anchors OK');
  assert.match(await get('/wrong-url/', 404), /Page not found/);
  const content = (
    await sharp({ create: { width: 32, height: 20, channels: 3, background: 'gold' } })
      .png()
      .toBuffer()
  ).toString('base64');
  const { url } = await api('upload', { content });
  await get(url, 404);
  const record = {
    kind: 'article',
    id: 'test-post',
    section: '',
    ar: { title: 'مقال', body: '![صورة](' + url + ')', description: 'اختبار' },
    en: { title: 'Post QA', body: '![Photo](' + url + ')', description: 'Test post' },
  };
  await api('write', { revision: 0, action: 'draft', record });
  await api('write', { revision: 0, action: 'create', record }, 409);
  await get('/article/test-post/', 404);
  const snapshot = await api('backup');
  assert.equal(snapshot.drafts.length, 1);
  assert.equal(Object.keys(snapshot.media).length, 1);
  const start = Date.now();
  await api('write', { revision: 1, action: 'create', record });
  const page = await get('/article/test-post/');
  assert.ok(page.includes('Post QA') && page.includes(url));
  console.log('Publish and first page render (ms)', Date.now() - start);
  await get(url);
  const published = await api('backup');
  assert.ok((await get('/article/')).includes('Post QA'));
  await api('restore', { revision: 2, snapshot: { ...snapshot, media: {} } }, 400);
  await api('restore', { revision: 2, snapshot });
  await get('/article/test-post/', 404);
  await get(url, 404);
  await api('restore', { revision: 3, snapshot: published });
  await get('/article/test-post/');
  await get(url);
  const { records, analytics } = await api('list');
  assert.equal(analytics.articles['/article/test-post/'], 2);
  const item = records.find((r) => r.kind === 'item');
  item.en.title = 'Checklist QA';
  await api('write', { revision: 4, record: item, action: 'save' });
  assert.ok((await get('/checklist/' + item.section + '/')).includes('Checklist QA'));
  await api('write', { revision: 5, record, action: 'hide' });
  await get('/article/test-post/', 404);
  assert.ok(!(await get('/sitemap.xml')).includes('/test-post/'));
  console.log('Draft, upload, restore, analytics, checklist and unpublish OK');
} finally {
  if (server.exitCode === null) {
    const end = once(server, 'exit');
    server.kill();
    await end;
  }
  rmSync(data, { recursive: true, force: true });
}
