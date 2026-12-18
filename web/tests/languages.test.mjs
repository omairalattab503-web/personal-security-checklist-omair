import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { load } from 'js-yaml';
import { createServer } from 'vite';

test('Arabic covers every section, item and software link and preserves progress keys', async (t) => {
  const server = await createServer({
    configFile: false,
    server: { middlewareMode: true, hmr: false, watch: null },
    optimizeDeps: { noDiscovery: true },
  });
  t.after(() => server.close());
  const { localize } = await server.ssrLoadModule('/src/data/localize.ts');
  const data = load(readFileSync(new URL('../../personal-security-checklist.yml', import.meta.url), 'utf8'));
  const en = localize(data, false);
  const ar = localize(data, true);
  const ids = new Set();
  for (const [i, section] of en.entries()) {
    const translated = ar[i];
    assert.equal(translated.slug, section.slug);
    for (const field of ['title', 'intro', 'description']) assert.match(translated[field], /\p{Script=Arabic}/u);
    assert.equal(translated.checklist.length, section.checklist.length);
    for (const [j, item] of section.checklist.entries()) {
      const other = translated.checklist[j];
      assert.equal(item.id, other.id);
      assert.ok(item.id && !ids.has(item.id), item.id);
      ids.add(item.id);
      assert.equal(other.priority, item.priority);
      assert.equal(other.original, item.details);
      assert.match(other.point, /\p{Script=Arabic}/u);
      assert.match(other.details, /\p{Script=Arabic}/u);
    }
    for (const [j, link] of (section.softwareLinks ?? []).entries()) {
      assert.equal(translated.softwareLinks[j].url, link.url);
      assert.match(translated.softwareLinks[j].title, /\p{Script=Arabic}/u);
    }
  }
});
