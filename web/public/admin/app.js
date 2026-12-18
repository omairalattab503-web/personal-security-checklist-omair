const $ = (id) => document.getElementById(id);
const all = (selector) => document.querySelectorAll(selector);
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
const title = (r) => r.ar.title || r.en.title || 'بدون عنوان';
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
    $('hint').textContent = 'شغّل npm run admin من مجلد web وافتح رابط لوحة الإدارة على المنفذ 5180.';
    throw Error('خادم الإدارة غير متصل.');
  }
  const data = await res.json();
  if (!res.ok) throw Error(data.error || 'تعذّر الاتصال بالخادم');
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
  ({ records, drafts, revision } = data);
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
  $('add').textContent = items ? '＋ بند جديد' : '＋ مقال جديد';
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
  if (!list.length) $('list').textContent = tab === 'draft' && !q ? 'لا توجد مسودات محفوظة.' : 'لا توجد نتائج مطابقة.';
  for (const r of list) {
    const el = document.createElement('div');
    el.className = 'entry';
    el.innerHTML =
      '<div class="seal"><svg><use href="/icons.svg#' +
      (r.kind === 'article' ? 'book' : 'shield') +
      '"/></svg></div><div class="text"><h3 dir="auto"></h3><p dir="auto"></p></div><span class="pill"></span><button>تحرير</button>';
    el.querySelector('h3').textContent = title(r);
    el.querySelector('p').textContent = r.ar.description || r.en.description || r.en.title;
    const draft = drafts.find((d) => match(d, r));
    const pill = el.querySelector('.pill');
    pill.classList.toggle('muted', !!draft || !!r.hidden);
    pill.textContent = tab === 'draft' ? 'مسودة' : r.hidden ? 'مخفي' : draft ? 'منشور • مسودة' : 'منشور';
    el.querySelector('button').onclick = () => openEditor(draft || r);
    $('list').append(el);
  }
}
function openEditor(r) {
  record = structuredClone(r);
  original = records.find((a) => match(a, r));
  const item = r.kind === 'item',
    article = r.kind === 'article';
  $('heading').textContent = (original ? 'تحرير ' : 'إضافة ') + (article ? 'مقال' : item ? 'بند أمان' : 'قسم');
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
  $('toggle').textContent = r.hidden ? 'إعادة النشر' : 'إخفاء من الموقع';
  $('publish').textContent = r.hidden ? 'تحديث المحتوى المخفي' : original ? 'نشر التعديلات' : 'نشر الآن';
  $('note').textContent = article
    ? 'اكتب بلغة واحدة أو باللغتين. يُثبّت الرابط بعد الحفظ. المسودة خاصة بالمدير.'
    : 'القسم • ' +
      $('sections').querySelector('option[value="' + r.section + '"]')?.textContent +
      ' — أكمل النص بالعربية والإنجليزية.';
  lang = r.en.title && !r.ar.title ? 'en' : 'ar';
  dirty = false;
  showLanguage();
  scrollTo(0, 0);
}
const fields = ['title', 'description', 'body', 'warning'];
function collect() {
  for (const key of fields) record[lang][key] = $(key).value;
  record.priority = $('level').value;
  record.summary = $('summary').checked;
  if (record.kind === 'article' && !$('slug').disabled) record.id = $('slug').value.trim();
}
function showLanguage() {
  for (const btn of all('[data-lang]')) btn.classList.toggle('active', lang === btn.dataset.lang);
  for (const key of fields) {
    $(key).dir = lang === 'ar' ? 'rtl' : 'ltr';
    $(key).value = record[lang][key] || '';
  }
  $('fields').hidden = false;
  $('result').hidden = true;
  $('preview').textContent = 'معاينة';
}
$('preview').onclick = () =>
  run(async () => {
    collect();
    if ($('fields').hidden) return showLanguage();
    const copy = record[lang];
    const { html } = await api('preview', { body: copy.body });
    const article = $('result');
    article.dir = lang === 'ar' ? 'rtl' : 'ltr';
    article.innerHTML = '<h1></h1><p></p>' + html;
    article.firstElementChild.textContent = copy.title;
    article.children[1].textContent = copy.warning;
    $('fields').hidden = true;
    article.hidden = false;
    $('preview').textContent = 'تحرير';
  });
function write(action) {
  return run(async () => {
    collect();
    if (!record.id || (!original && records.some((r) => match(r, record)))) throw Error('اختر رابطًا جديدًا');
    if (!original && !$('slug').disabled && drafts.some((d) => match(d, record)))
      throw Error('هذا الرابط مستخدم لمسودة أخرى');
    const draft = ['draft', 'discard'].includes(action);
    if (
      action !== 'draft' &&
      !confirm(
        action === 'discard'
          ? 'حذف هذه المسودة نهائيًا؟'
          : action === 'hide'
            ? 'إخفاء هذا المحتوى عن الزوار؟'
            : 'تطبيق التغيير على الموقع الآن؟',
      )
    )
      return;
    message(draft ? 'جارٍ الحفظ…' : 'جارٍ بناء الموقع ونشر التغييرات…', true);
    $('editor').inert = true;
    try {
      await api('write', { action, revision, record });
      dirty = false;
      tab = action === 'draft' ? 'draft' : record.kind === 'article' ? 'article' : 'item';
      $('query').value = $('filter').value = '';
      if (record.section) $('sections').value = record.section;
      await refresh();
      message(draft ? (action === 'discard' ? 'حُذفت المسودة' : 'حُفظت المسودة') : 'تم تحديث الموقع');
    } finally {
      $('editor').inert = false;
    }
  });
}
$('login').onsubmit = (e) => {
  e.preventDefault();
  run(async () => {
    await api($('login').dataset.action, { password: $('password').value });
    $('password').value = '';
    await refresh();
  });
};
$('logout').onclick = () =>
  run(async () => {
    if (dirty && !confirm('ترك التعديلات غير المحفوظة؟')) return;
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
$('editor').oninput = () => (dirty = true);
$('save').onclick = () => write('draft');
$('publish').onclick = () => write(original ? 'save' : 'create');
$('toggle').onclick = () => write(original.hidden ? 'restore' : 'hide');
$('discard').onclick = () => write('discard');
$('back').onclick = () => {
  if (!busy && (!dirty || confirm('ترك التغييرات غير المحفوظة؟'))) {
    dirty = false;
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
  const { logged, setup } = await api('status');
  if (logged) return refresh();
  $('login').hidden = false;
  $('login').dataset.action = setup ? 'setup' : 'login';
  $('welcome').textContent = setup ? 'إعداد حساب المدير' : 'مرحبًا بعودتك';
  $('hint').textContent = setup
    ? 'اختر كلمة مرور من 14 حرفًا على الأقل للنسخة المحلية.'
    : 'سجّل الدخول لإدارة مقالاتك وقوائم الأمان.';
  if (setup) {
    $('password').autocomplete = 'new-password';
    $('enter').textContent = 'إنشاء الحساب والدخول';
  }
});
