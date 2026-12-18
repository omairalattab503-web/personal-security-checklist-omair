import { render } from '../src/data/markdown.mjs';
export function check(value, message = 'بيانات غير صالحة', status = 400) {
  if (!value) throw Object.assign(new Error(message), { status });
}
const same = (a, b) => a.kind === b.kind && a.id === b.id;
export function merge(base, updates) {
  const list = base.slice();
  for (const change of updates) {
    const i = list.findIndex((r) => same(r, change));
    if (i < 0) list.unshift(change);
    else list[i] = change;
  }
  return list;
}
function field(value, max) {
  check(value == null || typeof value === 'string');
  const text = (value ?? '').trim();
  check(text.length <= max, 'النص أطول من الحد المسموح');
  return text;
}
export function edit(base, updates, { record: r, action }) {
  check(r && typeof r.id === 'string' && ['article', 'section', 'item'].includes(r.kind));
  const list = merge(base, updates);
  const old = list.find((a) => same(a, r));
  const { kind, id } = r;
  const section = kind === 'article' ? '' : r.section;
  if (old) check(action !== 'create' && old.section === section, 'الرابط موجود مسبقًا', 409);
  else
    check(
      action === 'create' && kind !== 'section' && /^[a-z0-9]+(-[a-z0-9]+)*$/.test(id) && id.length <= 90,
      'اختر رابطًا قصيرًا بحروف إنجليزية صغيرة وأرقام وشرطات',
    );
  if (section !== '' || kind !== 'article') check(base.some((a) => a.kind === 'section' && a.id === section));
  let change = { kind, id, section };
  if (action === 'hide' || action === 'restore') {
    check(old && kind !== 'section');
    if (action === 'hide' && kind === 'item')
      check(
        list.some((a) => a.section === section && a.kind === 'item' && !a.hidden && a.id !== id),
        'يجب إبقاء بند واحد على الأقل',
      );
    change = { ...old, hidden: action === 'hide' };
  } else {
    check(['create', 'save'].includes(action));
    if (kind === 'item') {
      check(['Essential', 'Optional', 'Advanced'].includes(r.priority));
      change.priority = r.priority;
    }
    for (const lang of ['ar', 'en']) {
      const x = r[lang] ?? {};
      const title = field(x.title, 240),
        body = field(x.body, kind === 'article' ? 200000 : 16000);
      const description = kind === 'item' ? '' : field(x.description, 1000);
      const warning = kind === 'article' ? field(x.warning, 1000) : '';
      if (kind !== 'article' || title || body || description || warning)
        check(
          title && body && (kind === 'item' || description),
          'أكمل العنوان والنص والوصف لكل لغة مستخدمة. بنود الأمان والأقسام تتطلب اللغتين.',
        );
      change[lang] = { title, body, description, warning };
    }
    check(change.ar.title || change.en.title, 'أضف محتوى بلغة واحدة على الأقل');
    change.summary = Boolean(kind === 'article' && r.summary && change.ar.title && change.en.title);
    change.hidden = !!old?.hidden;
  }
  const next = [...updates.filter((a) => !same(a, r)), change];
  check(Buffer.byteLength(JSON.stringify(next)) < 8000000, 'بلغ ملف التعديلات حد التخزين. يلزم تقسيمه قبل المتابعة.');
  return next;
}
export function preview(body) {
  return render(field(body, 200000));
}
