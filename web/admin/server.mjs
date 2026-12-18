import { createServer } from 'node:http';
import { randomBytes, scryptSync, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import { execFile } from 'node:child_process';
import { existsSync, readFileSync, writeFileSync, renameSync, mkdirSync, readFile, readdirSync, rmSync } from 'node:fs';
import { cp } from 'node:fs/promises';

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
let root = resolve('dist'),
  busy = false;
async function build(updates) {
  const input = join(data, 'published.json');
  save(
    'published.json',
    updates.map((r) => (r.hidden ? { kind: r.kind, section: r.section, id: r.id, hidden: true } : r)),
  );
  const env = { ...process.env, NEXARYX_UPDATES: input, SITE_ORIGIN: origin };
  const vite = resolve('node_modules/vite/bin/vite.js');
  for (const args of [[], ['-c', 'adapters/static/vite.config.mts']]) {
    await promisify(execFile)(process.execPath, [vite, 'build', ...args], { env, timeout: 240000, maxBuffer: 8000000 });
  }
  check(existsSync('dist/index.html') && existsSync('dist/admin/index.html'), 'تعذّر توليد الموقع', 500);
  const dest = join(data, 'site-' + random());
  await cp('dist', dest, { recursive: true });
  return dest;
}
function clean(previous) {
  for (const name of readdirSync(data)) {
    if (/^site-[a-f0-9]{64}$/.test(name) && ![root, previous].includes(join(data, name)))
      rmSync(join(data, name), { recursive: true, force: true });
  }
}
root = await build(state.updates);
let previous;
clean();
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
  const chunks = [];
  let size = 0;
  for await (const chunk of req) {
    size += chunk.length;
    check(size <= 2000000, 'حجم الطلب كبير جدًا', 413);
    chunks.push(chunk);
  }
  const input = JSON.parse(Buffer.concat(chunks).toString());
  const token = req.headers.cookie
    ?.split(/;\s*/)
    .find((v) => v.startsWith(cookie + '='))
    ?.slice(cookie.length + 1);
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
  if (path === 'list')
    return send({ revision: state.revision, records: merge(base, state.updates), drafts: state.drafts });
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
    check(
      record.ar &&
        record.en &&
        ['ar', 'en'].every((lang) =>
          ['title', 'body', 'warning', 'description'].every((key) => typeof (record[lang][key] ?? '') === 'string'),
        ),
    );
    const existing = merge(base, state.updates).find((a) => a.id === record.id && a.kind === record.kind);
    check(
      existing || (/^[a-z0-9]+(-[a-z0-9]+)*$/.test(record.id) && record.id.length <= 90),
      'اختر رابطًا بحروف إنجليزية صغيرة وأرقام وشرطات',
    );
    check(record.kind === 'article' || base.some((a) => a.kind === 'section' && a.id === record.section));
    drafts.unshift(record);
  } else if (action !== 'discard') updates = edit(base, updates, input);
  check(Buffer.byteLength(JSON.stringify(drafts)) <= 8000000, 'مساحة المسودات ممتلئة');
  const next = { revision: state.revision + 1, drafts, updates };
  busy = true;
  try {
    const site = updates === state.updates ? root : await build(updates);
    save('content.json', next);
    state = next;
    if (site !== root) {
      previous = root;
      root = site;
      try {
        clean(previous);
      } catch (e) {
        console.error(e);
      }
    }
    send({ revision: state.revision });
  } finally {
    busy = false;
  }
}
const types = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.woff2': 'font/woff2',
  '.png': 'image/png',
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
    const file = path.replace(/^\/+/, '') + (path.endsWith('/') ? 'index.html' : extname(path) ? '' : '/index.html');
    const read = promisify(readFile);
    let bytes = await read(join(root, file)).catch(() => null);
    if (!bytes && previous && /^(build|assets)\//.test(file))
      bytes = await read(join(previous, file)).catch(() => null);
    if (!bytes) {
      res.statusCode = 404;
      return res.end('404');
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
