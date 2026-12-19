import { marked } from 'marked';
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
