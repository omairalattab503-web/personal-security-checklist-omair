import { Marked } from 'marked';
import { toneToken } from './tone.mjs';
const marked = new Marked({
  extensions: [
    {
      name: 'tone',
      level: 'inline',
      start: (src) => src.indexOf('=='),
      tokenizer(src) {
        return toneToken(src, this.lexer);
      },
      renderer(token) {
        return '<span class="ink-' + token.tone + '">' + this.parser.parseInline(token.tokens) + '</span>';
      },
    },
  ],
});
export function render(text = '') {
  const renderer = new marked.Renderer();
  renderer.html = ({ text }) =>
    /^<br\s*\/?>$/i.test(text) ? '<br>' : text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
  for (const kind of ['link', 'image']) {
    const original = renderer[kind];
    renderer[kind] = function (token) {
      try {
        if (
          !/[&\\\x00-\x20]/.test(token.href.split(/[/?#]/)[0]) &&
          ['https:', 'http:', 'mailto:'].includes(new URL(token.href, 'https://example.org').protocol)
        )
          return original.call(this, token);
      } catch {
        /* Show a text label for invalid links. */
      }
      return renderer.html(token);
    };
  }
  renderer.heading = function ({ tokens, depth }) {
    const title = this.parser.parseInline(tokens);
    const id = title
      .replace(/(?:&#39;|&apos;|['’])/g, '')
      .toLowerCase()
      .replace(/[^\p{L}\p{N}_]+/gu, '-');
    return '<h' + depth + ' id="' + id + '">' + title + '</h' + depth + '>';
  };
  return marked.parse(text, { async: false, renderer });
}
