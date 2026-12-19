import { build } from 'vite';
import { createServer } from 'node:http';
import { randomBytes, scryptSync, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import { execFile } from 'node:child_process';
import {
  existsSync,
  readFileSync,
  writeFileSync,
  renameSync,
  mkdirSync,
  readFile,
  statSync,
  readdirSync,
} from 'node:fs';
import { storage, images, validateDraft } from './storage.mjs';

import { resolve, join, extname } from 'node:path';
import { fileURLToPath } from 'node:url';
import base from './catalog.mjs';
import { merge, edit, preview, check } from './editor.mjs';

process.chdir(fileURLToPath(new URL('../', import.meta.url)));
const port = Number(process.env.PORT || 5180);
const local = 'http://127.0.0.1:' + port;
const origin = process.env.SITE_ORIGIN || local;
const production = origin !== local;
if (production && (!origin.startsWith('https://') || new URL(origin).origin !== origin))
  throw Error('Set SITE_ORIGIN to the public HTTPS origin without a trailing slash');
const data = resolve(process.env.NEXARYX_DATA || resolve('../.nexaryx'));
mkdirSync(data, { recursive: true, mode: 0o700 });
const random = () => randomBytes(32).toString('hex');
const load = (name, fallback) =>
  existsSync(join(data, name)) ? JSON.parse(readFileSync(join(data, name), 'utf8')) : fallback;
function save(name, value) {
  const file = join(data, name);
  writeFileSync(file + '.tmp', JSON.stringify(value), { mode: 0o600 });
  renameSync(file + '.tmp', file);
}
function hash(password) {
  check(
    typeof password === 'string' && password.length >= 14 && password.length <= 256,
    'اختر كلمة مرور من 14 إلى 256 حرفًا',
  );
  const salt = random();
  return { salt, key: scryptSync(password, salt, 64).toString('hex') };
}
const auth = production
  ? hash(readFileSync(process.env.ADMIN_PASSWORD_FILE || '/run/secrets/admin_password', 'utf8').trim())
  : load('auth.json', null);
let credentials = auth;
let state = load('content.json', { revision: 0, updates: [], drafts: [] });
const root = resolve('dist');
const media = storage(data);
let busy = false;
process.env.SITE_ORIGIN = origin;
if (process.env.NEXARYX_PREBUILT !== '1') {
  const vite = resolve('node_modules/vite/bin/vite.js');
  for (const args of [[], ['--ssr', 'src/entry.preview.tsx']]) {
    await promisify(execFile)(process.execPath, [vite, 'build', ...args], { timeout: 240000, maxBuffer: 8000000 });
  }
}
const [visual] = await build({
  configFile: false,
  logLevel: 'error',
  publicDir: false,
  build: { write: false, lib: { entry: resolve('admin/visual.js'), formats: ['es'], fileName: 'visual' } },
});
const { default: app } = await import('../server/entry.preview.mjs');
// Match the asset set to this renderer even if a later build replaces dist.
const assets = new Map();
for (const name of readdirSync(root, { recursive: true })) {
  const path = join(root, name);
  if (statSync(path).isFile()) assets.set(name.replaceAll('\\', '/'), readFileSync(path));
}
const analytics = load('views.json', { total: 0, articles: {}, days: {} });
let pending = false;
function view(path) {
  const today = new Date().toISOString().slice(0, 10);
  analytics.days[today] = (analytics.days[today] || 0) + 1;
  analytics.total++;
  if (path.startsWith('/article/') && path !== '/article/')
    analytics.articles[path] = (analytics.articles[path] || 0) + 1;
  if (!pending) {
    pending = true;
    setTimeout(() => {
      pending = false;
      try {
        save('views.json', analytics);
      } catch (e) {
        console.error(e);
      }
    }, 500);
  }
}
function index(next) {
  const pages = new Set(['/', '/article/', '/checklist/', '/about/', '/developer/']);
  const published = next.updates.map((r) =>
    r.hidden ? { kind: r.kind, id: r.id, section: r.section, hidden: true } : r,
  );
  for (const r of merge(base, published))
    if (!r.hidden && r.kind !== 'item')
      pages.add('/' + (r.kind === 'section' ? 'checklist' : 'article') + '/' + r.id + '/');
  return { pages, published, visible: images(published) };
}
let live = index(state);
function commit(next) {
  const result = index(next);
  let size = 0;
  for (const id of images(next)) {
    check(existsSync(media.file(id)), 'صورة مفقودة');
    size += statSync(media.file(id)).size;
    check(size <= 32000000, 'حجم الصور يتجاوز حد النسخة الاحتياطية');
  }
  save('content.json', next);
  state = next;
  live = result;
}
const sessions = new Map();
const cookie = production ? '__Host-nexaryx' : 'nexaryx';
let attempts = [];
async function api(req, res, path) {
  const send = (obj) => res.end(JSON.stringify(obj));
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  check(
    req.method === 'POST' && req.headers.origin === origin && req.headers['content-type'] === 'application/json',
    'طلب غير مصرح به',
    403,
  );
  const token = req.headers.cookie
    ?.split(/;\s*/)
    .find((v) => v.startsWith(cookie + '='))
    ?.slice(cookie.length + 1);
  const authenticated = sessions.get(token) > Date.now();
  const limit =
    authenticated && path === 'restore'
      ? 64000000
      : authenticated && path === 'upload'
        ? 7100000
        : authenticated
          ? 2000000
          : 4096;
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    check(size <= limit, 'حجم الطلب كبير جدًا', 413);
    chunks.push(chunk);
  }
  let input;
  try {
    input = JSON.parse(Buffer.concat(chunks).toString());
  } catch {
    check(false, 'صيغة الطلب غير صالحة');
  }
  check(input && typeof input === 'object' && !Array.isArray(input));
  const now = Date.now();
  for (const [key, end] of sessions) if (end <= now) sessions.delete(key);
  const setCookie = (value) =>
    res.setHeader(
      'Set-Cookie',
      cookie +
        '=' +
        value +
        '; HttpOnly; SameSite=Strict; Path=/; Max-Age=' +
        (value ? 28800 : 0) +
        (production ? '; Secure' : ''),
    );
  if (path === 'status') return send({ setup: !credentials, logged: sessions.has(token) });
  if (path === 'login' || path === 'setup') {
    attempts = attempts.filter((t) => now - t < 60000);
    check(attempts.length < 8, 'انتظر دقيقة قبل إعادة المحاولة', 429);
    attempts.push(now);
    if (path === 'setup') {
      check(!production && !credentials, 'تم إعداد الحساب', 403);
      const created = hash(input.password);
      save('auth.json', created);
      credentials = created;
    } else {
      check(
        credentials && typeof input.password === 'string' && input.password.length <= 256,
        'كلمة المرور غير صحيحة',
        401,
      );
      const key = await promisify(scrypt)(input.password, credentials.salt, 64);
      check(timingSafeEqual(key, Buffer.from(credentials.key, 'hex')), 'كلمة المرور غير صحيحة', 401);
    }
    const id = random();
    sessions.set(id, now + 28800000);
    setCookie(id);
    return send({});
  }
  if (path === 'logout') {
    sessions.delete(token);
    setCookie('');
    return send({});
  }
  check(sessions.has(token), 'انتهت الجلسة. سجّل الدخول مجددًا', 401);
  if (path === 'backup') return send(media.backup(state));
  if (path === 'upload') return send({ url: await media.upload(input.content) });
  if (path === 'restore') {
    check(
      !busy && input.revision === state.revision,
      'هناك عملية نشر أو تعديل أحدث. حدّث الصفحة بعد نسخ تغييراتك.',
      409,
    );
    busy = true;
    try {
      const next = await media.restore(input.snapshot, state.revision);
      save('before-restore.json', state);
      commit(next);
      return send({ revision: state.revision });
    } finally {
      busy = false;
    }
  }
  if (path === 'list')
    return send({ revision: state.revision, records: merge(base, state.updates), drafts: state.drafts, analytics });
  if (path === 'preview') return send({ html: preview(input.body) });
  check(path === 'write', 'غير موجود', 404);
  check(!busy && input.revision === state.revision, 'هناك عملية نشر أو تعديل أحدث. حدّث الصفحة بعد نسخ تغييراتك.', 409);
  const { action, record } = input;
  check(
    ['item', 'section', 'article'].includes(record?.kind) && typeof record.id === 'string' && record.id.length <= 300,
  );
  const drafts = state.drafts.filter((d) => d.kind !== record.kind || d.id !== record.id);
  let updates = state.updates;
  if (action === 'draft') {
    validateDraft(record, state.updates);
    drafts.unshift(record);
  } else if (action !== 'discard') updates = edit(base, updates, input);
  check(Buffer.byteLength(JSON.stringify(drafts)) <= 8000000, 'مساحة المسودات ممتلئة');
  const next = { revision: state.revision + 1, drafts, updates };
  commit(next);
  send({ revision: state.revision });
}
const types = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.json': 'application/json',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.xml': 'application/xml',
  '.txt': 'text/plain',
  '.yml': 'text/yaml',
};
createServer(async (req, res) => {
  try {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'same-origin');
    check(req.headers.host === new URL(origin).host, 'Invalid Host', 403);
    const path = decodeURIComponent(new URL(req.url, origin).pathname);
    if (path.startsWith('/api/admin/')) return await api(req, res, path.slice(11));
    check(
      ['GET', 'HEAD'].includes(req.method) &&
        !path.includes('\\') &&
        !path.includes('\0') &&
        !path.includes(':') &&
        !path.split('/').includes('..'),
      'Invalid path',
    );
    if (path === '/admin/visual.js') {
      res.setHeader('Content-Type', 'text/javascript');
      res.setHeader('Cache-Control', 'no-cache');
      return res.end(visual.output[0].code);
    }
    if (path === '/healthz') return res.end('ok');
    if (path === '/admin') {
      res.writeHead(302, { Location: '/admin/' });
      return res.end();
    }
    if (path.startsWith('/admin/')) {
      res.setHeader(
        'Content-Security-Policy',
        "default-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
      );
      res.setHeader('X-Robots-Tag', 'noindex');
    }
    if (path === '/sitemap.xml') {
      res.setHeader('Content-Type', 'application/xml');
      return res.end(
        '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' +
          [...live.pages].map((p) => '<url><loc>' + origin + p + '</loc></url>').join('') +
          '</urlset>',
      );
    }
    const image = path.match(/^\/media\/([a-f0-9]{64})\.webp$/);
    if (image) {
      const id = image[1];
      const session = req.headers.cookie
        ?.split(/;\s*/)
        .find((v) => v.startsWith(cookie + '='))
        ?.slice(cookie.length + 1);
      if ((live.visible.has(id) || sessions.get(session) > Date.now()) && existsSync(media.file(id))) {
        res.setHeader('Content-Type', 'image/webp');
        res.setHeader('Cache-Control', 'private, no-store');
        return res.end(await promisify(readFile)(media.file(id)));
      }
      res.statusCode = 404;
      return res.end();
    }
    const canonical = path.replace(/(?:q-data\.json|index\.html)$/, '').replace(/\/?$/, '/');
    if (live.pages.has(canonical)) {
      if (!path.endsWith('/') && !path.endsWith('q-data.json')) {
        res.writeHead(302, { Location: canonical });
        return res.end();
      }
      req.published = live.published;
      if (req.method === 'GET' && path.endsWith('/') && !req.headers.purpose && !req.headers['sec-purpose'])
        res.once('finish', () => {
          if (res.statusCode === 200) view(canonical);
        });
      return await app.router(req, res, () => {
        res.statusCode = 404;
        res.end();
      });
    }
    const file = path.replace(/^\/+/, '') + (path.endsWith('/') ? 'index.html' : extname(path) ? '' : '/index.html');
    const bytes = assets.get(file);
    if (!bytes) {
      if (extname(path) && !path.endsWith('.html')) {
        res.statusCode = 404;
        return res.end('404');
      }
      req.url = '/missing/';
      res.setHeader('X-Robots-Tag', 'noindex');
      return await app.router(req, res, () => {
        res.statusCode = 404;
        res.end('404');
      });
    }
    res.setHeader('Content-Type', types[extname(file)] || 'application/octet-stream');
    res.setHeader('Cache-Control', 'no-cache');
    res.end(bytes);
  } catch (e) {
    if (!e.status) console.error(e);
    res.statusCode = e.status || 500;
    res.end(JSON.stringify({ error: e.status ? e.message : 'تعذّر حفظ التغيير. راجع سجل الخادم.' }));
  }
}).listen(port, process.env.NEXARYX_CONTAINER === '1' && production ? '0.0.0.0' : '127.0.0.1', () =>
  console.log(origin + '/admin/'),
);
