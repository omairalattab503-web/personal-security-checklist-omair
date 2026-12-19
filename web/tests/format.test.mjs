import { test } from 'node:test';
import assert from 'node:assert/strict';
import { format } from '../public/admin/format.mjs';
test('Arabic text remains selected inside Markdown delimiters', () => {
  const source = 'مرحبا بكم';
  const result = format(source, 0, 5, 'bold', 'ar');
  assert.equal(result.text, '**مرحبا**');
  assert.equal(result.text.slice(result.from, result.to), 'مرحبا');
});
test('preserve adjacent lines and format every selected item', () => {
  assert.equal(format('a\nb\nc', 0, 3, 'list', 'en').text, '- a\n- b');
  assert.equal(format('word', 2, 2, 'heading', 'ar').text, '\n## عنوان فرعي\n');
  assert.equal(format('', 0, 0, 'link', 'en').text, '[Link](https://example.com)');
});
