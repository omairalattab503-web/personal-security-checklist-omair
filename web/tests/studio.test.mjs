import assert from 'node:assert/strict';
import test from 'node:test';
import base from '../admin/catalog.mjs';
import { edit, merge, preview } from '../admin/editor.mjs';
const post = { kind: 'article', id: 'news', ar: { title: 'مقال', description: 'مثال', body: 'محتوى' }, en: {} };
test('Arabic posts support publication, editing, hiding and restoring', () => {
  let changes = edit(base, [], { action: 'create', record: post });
  assert.equal(merge(base, changes)[0].ar.title, 'مقال');
  assert.throws(() => edit(base, changes, { action: 'create', record: post }));
  assert.throws(() => edit(base, [], { action: 'create', record: { ...post, id: '../test' } }));
  for (const action of ['save', 'hide', 'restore']) {
    changes = edit(base, changes, { action, record: post });
    assert.equal(changes.length, 1);
    assert.equal(changes[0].hidden, action === 'hide');
  }
});
test('checklist translations and IDs survive changes to titles', () => {
  const item = structuredClone(base.find((a) => a.kind === 'item'));
  item.en.title = 'Edited';
  item.ar.title = 'عنوان';
  const section = base.find((a) => a.kind === 'section');
  let changes = edit(base, [], { action: 'save', record: item });
  changes = edit(base, changes, { action: 'save', record: section });
  changes = edit(base, changes, { action: 'create', record: { ...item, id: 'item-abc' } });
  const list = merge(base, changes);
  assert.equal(list.length, base.length + 1);
  assert.equal(list.find((a) => a.id === item.id).ar.title, 'عنوان');
  assert.throws(() => edit(base, [], { action: 'save', record: { ...item, ar: {} } }));
  assert.throws(() => edit(base, [], { action: 'hide', record: section }));
});
test('preview escapes embedded markup and blocks unsafe protocols', () => {
  const html = preview('**safe** [link](javascript:alert) <img src=x onerror=alert(1)>');
  assert.match(html, /<strong>safe/);
  assert.doesNotMatch(html, /href=|<img/);
  assert.match(preview('[test](https://example.org)'), /href="https:/);
});

test('render line breaks without accepting raw HTML or attributes', () => {
  assert.match(preview('one<br>two<br />three'), /one<br>two<br>three/);
  assert.doesNotMatch(preview('one<br onclick="alert(1)">two'), /<br onclick/i);
});
