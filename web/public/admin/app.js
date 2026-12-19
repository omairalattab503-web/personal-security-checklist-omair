import { locale, tr, translatePage } from './i18n.js';
translatePage();
import { setupAccount } from './account.js';
import { format } from './format.mjs';
const $ = (id) => document.getElementById(id);
const all = (selector) => document.querySelectorAll(selector);
let visual,
  visualMode = false,
  autosave,
  analytics;
let records = [],
  drafts = [],
  revision,
  tab = 'article',
  lang = 'ar',
  record,
  original,
  dirty = false,
  busy = false,
  timer;
const match = (a, b) => a.kind === b.kind && a.id === b.id;
const title = (r) => r[locale].title || r.ar.title || r.en.title || tr('بدون عنوان');
function message(text, persist = false) {
  clearTimeout(timer);
  $('message').textContent = text;
  $('message').hidden = !text;
  if (!persist) timer = setTimeout(() => ($('message').hidden = true), 6000);
}
async function api(action, input = {}) {
  const res = await fetch('/api/admin/' + action, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(input),
  });
  if (!res.headers.get('Content-Type')?.includes('application/json')) {
    $('hint').textContent = tr('شغّل npm run admin من مجلد web وافتح رابط لوحة الإدارة على المنفذ 5180.');
    throw Error(tr('خادم الإدارة غير متصل.'));
  }
  const data = await res.json();
  if (!res.ok) throw Error(tr(data.error) || tr('تعذّر الاتصال بالخادم'));
  return data;
}
async function run(fn) {
  if (busy) return;
  busy = true;
  try {
    await fn();
  } catch (err) {
    message(err.message);
  } finally {
    busy = false;
  }
}
async function refresh() {
  const data = await api('list');
  ({ records, drafts, revision, analytics } = data);
  const day = (n) => new Date(Date.now() - n * 86400000).toISOString().slice(0, 10);
  const metrics = {
    total: analytics.total,
    today: analytics.days[day(0)] || 0,
    week: Array.from({ length: 7 }, (_, i) => analytics.days[day(i)] || 0).reduce((a, b) => a + b, 0),
    reads: Object.values(analytics.articles).reduce((a, b) => a + b, 0),
  };
  for (const [key, value] of Object.entries(metrics)) $(key).textContent = value.toLocaleString(locale);
  $('gate').hidden = $('editor').hidden = true;
  $('dashboard').hidden = $('logout').hidden = false;
  const old = $('sections').value;
  $('sections').replaceChildren(...records.filter((r) => r.kind === 'section').map((s) => new Option(title(s), s.id)));
  if (old) $('sections').value = old;
  draw();
  scrollTo(0, 0);
}
function draw() {
  const items = tab === 'item';
  $('sections').hidden = $('sectionEdit').hidden = !items;
  $('filter').hidden = tab === 'draft';
  $('add').textContent = items ? tr('＋ بند جديد') : tr('＋ مقال جديد');
  for (const button of all('[data-tab]')) {
    const name = button.dataset.tab;
    button.classList.toggle('active', tab === name);
    button.querySelector('span').textContent =
      name === 'draft' ? drafts.length : records.filter((r) => r.kind === name && !r.hidden).length;
  }
  const q = $('query').value.trim().toLowerCase();
  const list = (
    tab === 'draft'
      ? drafts
      : records.filter(
          (r) =>
            r.kind === tab &&
            (!items || r.section === $('sections').value) &&
            (!$('filter').value || $('filter').value === (r.hidden ? 'hidden' : 'live')),
        )
  ).filter((r) =>
    [r.ar.title, r.en.title, r.ar.description, r.en.description, r.id].join(' ').toLowerCase().includes(q),
  );
  $('list').replaceChildren();
  if (!list.length)
    $('list').textContent = tab === 'draft' && !q ? tr('لا توجد مسودات محفوظة.') : tr('لا توجد نتائج مطابقة.');
  for (const r of list) {
    const el = document.createElement('div');
    el.className = 'entry';
    el.innerHTML =
      '<div class="seal"><svg><use href="/icons.svg#' +
      (r.kind === 'article' ? 'book' : 'shield') +
      '"/></svg></div><div class="text"><h3 dir="auto"></h3><p dir="auto"></p></div><span class="pill"></span><button>تحرير</button>';
    el.querySelector('h3').textContent = title(r);
    el.querySelector('p').textContent =
      r[locale].description || r.ar.description || r.en.description || r[locale === 'ar' ? 'en' : 'ar'].title;
    if (r.kind === 'article' && tab !== 'draft') {
      const views = document.createElement('span');
      views.className = 'views';
      views.textContent =
        (analytics.articles['/article/' + r.id + '/'] || 0).toLocaleString(locale) + ' ' + tr('مشاهدة');
      el.querySelector('.text').append(views);
    }
    const draft = drafts.find((d) => match(d, r));
    const pill = el.querySelector('.pill');
    pill.classList.toggle('muted', !!draft || !!r.hidden);
    pill.textContent =
      tab === 'draft' ? tr('مسودة') : r.hidden ? tr('مخفي') : draft ? tr('منشور • مسودة') : tr('منشور');
    el.querySelector('button').textContent = tr('تحرير');
    el.querySelector('button').onclick = () => openEditor(draft || r);
    $('list').append(el);
  }
}
function openEditor(r) {
  clearTimeout(autosave);
  record = structuredClone(r);
  visualMode = !r.ar.body && !r.en.body;
  original = records.find((a) => match(a, r));
  const item = r.kind === 'item',
    article = r.kind === 'article';
  $('heading').textContent =
    (original ? tr('تحرير ') : tr('إضافة ')) + (article ? tr('مقال') : item ? tr('بند أمان') : tr('قسم'));
  $('dashboard').hidden = true;
  $('editor').hidden = false;
  $('descLabel').hidden = item;
  $('summaryLabel').hidden = $('warningLabel').hidden = $('slugLabel').hidden = !article;
  $('slug').value = r.id;
  $('slug').disabled = !!original || drafts.some((d) => match(d, r));
  $('summary').checked = !!r.summary;
  $('levelLabel').hidden = !item;
  $('level').value = r.priority || 'Essential';
  $('discard').hidden = !drafts.some((d) => match(d, r));
  $('toggle').hidden = !original || r.kind === 'section' || !$('discard').hidden;
  $('toggle').textContent = r.hidden ? tr('إعادة النشر') : tr('إخفاء من الموقع');
  $('publish').textContent = r.hidden ? tr('تحديث المحتوى المخفي') : original ? tr('نشر التعديلات') : tr('نشر الآن');
  $('note').textContent = article
    ? tr('اكتب بلغة واحدة أو باللغتين. يُثبّت الرابط بعد الحفظ. المسودة خاصة بالمدير.')
    : tr('القسم • ') +
      $('sections').querySelector('option[value="' + r.section + '"]')?.textContent +
      tr(' — أكمل النص بالعربية والإنجليزية.');
  lang = r.en.title && !r.ar.title ? 'en' : r.ar.title && !r.en.title ? 'ar' : locale;
  dirty = false;
  $('saveState').textContent = $('discard').hidden ? '' : tr('مسودة محفوظة');
  showLanguage();
  scrollTo(0, 0);
}
const fields = ['title', 'description', 'body', 'warning'];
function updateCount() {
  const value = $('body').value.trim();
  const words = value ? value.split(/\s+/u).length : 0;
  $('count').textContent = words.toLocaleString(locale) + tr(' كلمة');
}
$('body').oninput = updateCount;
function applyFormat(mode, tone) {
  if (visual) return visual.format(mode, tone);
  const body = $('body');
  const { selectionStart: start, selectionEnd: end, value } = body;
  const { text, from, to } = format(value, start, end, mode, lang, tone);
  body.focus();
  body.setRangeText(text, start, end);
  body.setSelectionRange(from, to);
  body.dispatchEvent(new Event('input', { bubbles: true }));
}
$('ink').onchange = () => {
  applyFormat('tone', $('ink').value);
  $('ink').value = 'pick';
};
for (const b of all('[data-format]')) b.onclick = () => applyFormat(b.dataset.format);
function collect() {
  for (const key of fields) record[lang][key] = $(key).value;
  record.priority = $('level').value;
  record.summary = $('summary').checked;
  if (record.kind === 'article' && !$('slug').disabled) record.id = $('slug').value.trim();
}
function showLanguage() {
  for (const btn of all('[data-lang]')) {
    btn.classList.toggle('active', lang === btn.dataset.lang);
    btn.setAttribute('aria-pressed', String(lang === btn.dataset.lang));
  }
  for (const key of fields) {
    $(key).dir = lang === 'ar' ? 'rtl' : 'ltr';
    $(key).value = record[lang][key] || '';
  }
  updateCount();
  mountVisual();
  $('fields').hidden = false;
  $('result').hidden = true;
  $('preview').textContent = tr('معاينة');
}
$('preview').onclick = () =>
  run(async () => {
    collect();
    if ($('fields').hidden) return showLanguage();
    const copy = record[lang];
    const active = lang;
    const { html } = await api('preview', { body: copy.body });
    if (
      active !== lang ||
      copy.body !== $('body').value ||
      copy.title !== $('title').value ||
      copy.warning !== $('warning').value
    )
      return;
    const article = $('result');
    article.dir = lang === 'ar' ? 'rtl' : 'ltr';
    article.innerHTML = '<h1></h1><p></p>' + html;
    article.firstElementChild.textContent = copy.title;
    article.children[1].textContent = copy.warning;
    $('fields').hidden = true;
    article.hidden = false;
    $('preview').textContent = tr('تحرير');
  });
function write(action, automatic = false) {
  return run(async () => {
    collect();
    if (!record.id || (!original && records.some((r) => match(r, record)))) throw Error(tr('اختر رابطًا جديدًا'));
    if (!original && !$('slug').disabled && drafts.some((d) => match(d, record)))
      throw Error(tr('هذا الرابط مستخدم لمسودة أخرى'));
    const draft = ['draft', 'discard'].includes(action);
    if (
      action !== 'draft' &&
      !confirm(
        action === 'discard'
          ? tr('حذف هذه المسودة نهائيًا؟')
          : action === 'hide'
            ? tr('إخفاء هذا المحتوى عن الزوار؟')
            : tr('تطبيق التغيير على الموقع الآن؟'),
      )
    )
      return;
    clearTimeout(autosave);
    if (!automatic) message(draft ? tr('جارٍ الحفظ…') : tr('جارٍ النشر…'), true);
    const focused = document.activeElement;
    $('editor').inert = true;
    try {
      const result = await api('write', { action, revision, record });
      revision = result.revision;
      dirty = false;
      if (action === 'draft') {
        drafts = [structuredClone(record), ...drafts.filter((d) => !match(d, record))];
        $('slug').disabled = true;
        $('toggle').hidden = true;
        $('discard').hidden = false;
        $('saveState').textContent =
          tr('حُفظت المسودة ') + new Date().toLocaleTimeString(locale, { hour: '2-digit', minute: '2-digit' });
        draw();
        if (!automatic) message(tr('حُفظت المسودة'));
        return;
      }
      tab = record.kind === 'article' ? 'article' : 'item';
      $('query').value = $('filter').value = '';
      if (record.section) $('sections').value = record.section;
      await refresh();
      message(draft ? tr('حُذفت المسودة') : tr('تم تحديث الموقع'));
    } finally {
      $('editor').inert = false;
      if (automatic && focused?.isConnected) focused.focus({ preventScroll: true });
    }
  });
}
$('login').onsubmit = (e) => {
  e.preventDefault();
  run(async () => {
    await api($('login').dataset.action, { password: $('password').value, code: $('loginCode').value.trim() });
    $('password').value = $('loginCode').value = '';
    await refresh();
  });
};
$('logout').onclick = () =>
  run(async () => {
    if (dirty && !confirm(tr('ترك التعديلات غير المحفوظة؟'))) return;
    await api('logout');
    dirty = false;
    location.reload();
  });
$('add').onclick = () => {
  const item = tab === 'item';
  openEditor({
    kind: item ? 'item' : 'article',
    section: item ? $('sections').value : '',
    id: (item ? 'item-' : 'post-') + crypto.randomUUID().slice(0, 12),
    ar: {},
    en: {},
  });
};
$('sectionEdit').onclick = () =>
  openEditor([...drafts, ...records].find((r) => r.kind === 'section' && r.id === $('sections').value));
for (const b of all('[data-tab]'))
  b.onclick = () => {
    tab = b.dataset.tab;
    $('query').value = $('filter').value = '';
    draw();
  };
for (const b of all('[data-lang]'))
  b.onclick = () => {
    collect();
    lang = b.dataset.lang;
    showLanguage();
  };
for (const id of ['query', 'sections', 'filter']) $(id).oninput = draw;
$('editor').oninput = () => {
  dirty = true;
  scheduleSave();
  $('saveState').textContent = tr('تغييرات غير محفوظة');
  $('toggle').hidden = true;
  $('discard').hidden = true;
};
document.addEventListener('keydown', (event) => {
  if (!$('editor').hidden && (event.ctrlKey || event.metaKey) && event.code === 'KeyS') {
    event.preventDefault();
    if (!busy && !event.repeat) write('draft');
  }
});
$('backup').onclick = () =>
  run(async () => {
    if (!confirm(tr('تتضمن النسخة المسودات الخاصة والتعديلات. هل تريد تنزيلها على هذا الجهاز؟'))) return;
    const state = await api('backup');
    const link = document.createElement('a');
    link.href = URL.createObjectURL(new Blob([JSON.stringify(state)], { type: 'application/json' }));
    link.download = 'nexaryx-content-' + new Date().toISOString().slice(0, 10) + '-r' + state.revision + '.json';
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 30000);
  });
$('save').onclick = () => write('draft');
$('publish').onclick = () => write(original ? 'save' : 'create');
$('toggle').onclick = () => write(original.hidden ? 'restore' : 'hide');
$('discard').onclick = () => write('discard');
$('back').onclick = () => {
  if (!busy && (!dirty || confirm(tr('ترك التغييرات غير المحفوظة؟')))) {
    dirty = false;
    clearTimeout(autosave);
    $('editor').hidden = true;
    $('dashboard').hidden = false;
  }
};
window.onbeforeunload = (e) => {
  if (dirty) {
    e.preventDefault();
    e.returnValue = true;
  }
};
run(async () => {
  const { logged, setup, twoFactor } = await api('status');
  $('loginFactor').hidden = !twoFactor;
  $('loginCode').required = twoFactor;
  if (logged) return refresh();
  $('login').hidden = false;
  $('login').dataset.action = setup ? 'setup' : 'login';
  $('welcome').textContent = setup ? tr('إعداد حساب المدير') : tr('مرحبًا بعودتك');
  $('hint').textContent = setup
    ? tr('اختر كلمة مرور من 14 حرفًا على الأقل للنسخة المحلية.')
    : tr('سجّل الدخول لإدارة مقالاتك وقوائم الأمان.');
  if (setup) {
    $('password').autocomplete = 'new-password';
    $('enter').textContent = tr('إنشاء الحساب والدخول');
  }
});
function scheduleSave() {
  clearTimeout(autosave);
  autosave = setTimeout(() => {
    if (!dirty || $('editor').hidden) return;
    if (busy || $('picture').open) return scheduleSave();
    if (!$('slug').disabled && $('slug') === document.activeElement) return scheduleSave();
    write('draft', true);
  }, 3500);
}
let generation = 0;
function mountVisual() {
  const current = ++generation;
  visual?.destroy();
  visual = null;
  for (const b of all('[data-table]')) b.hidden = true;
  for (const button of all('[data-format]')) button.removeAttribute('aria-pressed');
  $('visual').hidden = true;
  $('body').hidden = false;
  $('mode').textContent = tr('مرئي');
  if (!visualMode) return;
  import('./visual.js')
    .then(({ createVisual }) => {
      if (current !== generation) return;
      $('visual').dir = $('body').dir;
      visual = createVisual(
        $('visual'),
        $('body'),
        (value) => {
          $('body').value = value;
          $('body').dispatchEvent(new Event('input', { bubbles: true }));
        },
        tr,
      );
      $('body').hidden = true;
      $('visual').hidden = false;
      $('mode').textContent = 'Markdown';
    })
    .catch(() => {
      visualMode = false;
      message(tr('تعذّر تحميل المحرر المرئي'));
    });
}
$('mode').onclick = () => {
  if (
    !visualMode &&
    $('body').value &&
    !confirm(tr('قد يتغير تنسيق الجداول والنصوص المتقدمة عند تحريرها مرئيًا. متابعة؟'))
  )
    return;
  visualMode = !visualMode;
  mountVisual();
};
$('upload').onclick = () => {
  if (busy) return;
  $('image').value = '';
  $('caption').value = '';
  $('picture').returnValue = '';
  $('picture').showModal();
};
$('picture').onclose = () => {
  if ($('picture').returnValue !== 'insert') return;
  run(async () => {
    const file = $('image').files[0];
    if (!file) return;
    if (file.size > 5242880) throw Error(tr('صورة غير صالحة أو كبيرة جدًا'));
    const caption = $('caption').value.trim() || file.name.replace(/\.[^.]+$/, '');
    const alt = caption.replace(/[\[\]\\\r\n]/g, ' ');
    $('editor').inert = true;
    try {
      const src = await new Promise((ok, fail) => {
        const reader = new FileReader();
        reader.onload = () => ok(reader.result.split(',')[1]);
        reader.onerror = fail;
        reader.readAsDataURL(file);
      });
      const { url } = await api('upload', { content: src });
      if (visual) visual.image(url, alt);
      else {
        const el = $('body');
        el.setRangeText('\n![' + alt + '](' + url + ')\n', el.selectionStart, el.selectionEnd, 'end');
        el.dispatchEvent(new Event('input', { bubbles: true }));
      }
    } finally {
      $('editor').inert = false;
    }
  });
};
$('restore').onclick = () => $('restoreFile').click();
$('restoreFile').onchange = () =>
  run(async () => {
    const file = $('restoreFile').files[0];
    $('restoreFile').value = '';
    if (!file) return;
    if (file.size > 64000000) throw Error(tr('ملف النسخة غير صالح'));
    let snapshot;
    try {
      snapshot = JSON.parse(await file.text());
      if (!Array.isArray(snapshot.updates) || !Array.isArray(snapshot.drafts)) throw Error();
    } catch {
      throw Error(tr('ملف النسخة غير صالح'));
    }
    if (
      !confirm(
        tr('استبدال التعديلات والمسودات الحالية؟ سيحفظ الخادم نسخة سابقة.') +
          '\n' +
          tr('التعديلات') +
          ' ' +
          snapshot.updates.length +
          ' · ' +
          tr('المسودات') +
          ' ' +
          snapshot.drafts.length,
      )
    )
      return;
    $('dashboard').inert = true;
    try {
      await api('restore', { snapshot, revision });
      await refresh();
      message(tr('تمت استعادة النسخة'));
    } finally {
      $('dashboard').inert = false;
    }
  });

$('locale').textContent = locale === 'ar' ? 'EN' : 'عربي';
$('locale').title = locale === 'ar' ? 'تغيير لغة اللوحة إلى الإنجليزية' : 'Switch dashboard to Arabic';
$('locale').setAttribute('aria-label', $('locale').title);
$('locale').onclick = async () => {
  if (busy) return;
  if (dirty) {
    await write('draft');
    if (dirty) return;
  }
  localStorage.setItem('studio-language', locale === 'ar' ? 'en' : 'ar');
  location.reload();
};

setupAccount(api, message);
const tools = {
  heading: ['M4 5v14M14 5v14M4 12h10M17 13q3-3 4 0t-4 6h5', 'حوّل السطر إلى عنوان فرعي'],
  bold: ['M6 4h7a4 4 0 0 1 0 8H6zm0 8h8a4 4 0 0 1 0 8H6z', 'أبرز النص المحدد بخط عريض'],
  italic: ['M10 4h9M5 20h9M15 4 9 20', 'اجعل النص مائلًا'],
  list: ['M4 6h1m-1 6h1m-1 6h1M9 6h11M9 12h11M9 18h11', 'أنشئ قائمة نقطية'],
  ordered: ['M3 5l1-1v5M3 15q3-2 3 0l-3 4h3M10 7h10M10 17h10', 'أنشئ قائمة مرقمة'],
  quote: ['M4 6h6v7l-4 5m4-6H4V6m10 0h6v7l-4 5m4-6h-6V6', 'ميّز فقرة مقتبسة'],
  link: ['M10 14l4-4m-5 1 5-5a4 4 0 0 1 6 6l-2 2m-9-4-5 5a4 4 0 0 0 6 6l5-5', 'أضف رابطًا للنص المحدد'],
  code: ['M8 6l-6 6 6 6m8-12 6 6-6 6M14 4l-4 16', 'نسّق أمرًا داخل السطر'],
  block: ['M3 4h18v16H3zM6 9l3 3-3 3m6 0h5', 'أدرج كتلة برمجية متعددة الأسطر'],
  table: ['M3 4h18v16H3zM3 10h18M3 15h18M12 10v10', 'أدرج جدولًا بعمودين'],
  upload: ['M3 4h18v16H3zM3 17l6-6 5 5 3-3 4 4M15 8h1', 'ارفع صورة من جهازك'],
};
for (const button of all('#format button')) {
  const tool = tools[button.dataset.format || button.id];
  if (!tool) {
    button.title = button.textContent;
    continue;
  }
  const [path, label] = tool;
  button.title = tr(label);
  const icon = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  icon.setAttribute('viewBox', '0 0 24 24');
  icon.setAttribute('aria-hidden', 'true');
  const stroke = document.createElementNS(icon.namespaceURI, 'path');
  stroke.setAttribute('d', path);
  icon.append(stroke);
  button.prepend(icon);
}
$('mode').title = tr('بدّل بين التحرير المرئي وMarkdown');
$('ink').title = tr('حدّد النص ثم اختر لونه');
