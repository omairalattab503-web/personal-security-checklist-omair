import { TableKit } from '@tiptap/extension-table';
import { toneToken } from '../src/data/tone.mjs';
import { Mark, Editor } from '@tiptap/core';
import StarterKit from '@tiptap/starter-kit';
import { Markdown } from '@tiptap/markdown';
import Image from '@tiptap/extension-image';

const Tone = Mark.create({
  name: 'tone',
  addAttributes: () => ({ tone: { default: 'gold', rendered: false } }),
  parseHTML: () => ['gold', 'blue', 'green', 'rose'].map((tone) => ({ tag: 'span.ink-' + tone, attrs: { tone } })),
  renderHTML: ({ mark }) => ['span', { class: 'ink-' + mark.attrs.tone }, 0],
  markdownTokenizer: {
    name: 'tone',
    level: 'inline',
    start: '==',
    tokenize: (src, tokens, lexer) => toneToken(src, lexer),
  },
  parseMarkdown: (token, h) => h.applyMark('tone', h.parseInline(token.tokens), { tone: token.tone }),
  renderMarkdown: (node, h) => '==' + node.attrs.tone + ':' + h.renderChildren(node) + '==',
});
export function createVisual(element, source, change, translate) {
  const editor = new Editor({
    element,
    extensions: [
      StarterKit.configure({ link: { openOnClick: false, autolink: false } }),
      Image,
      TableKit,
      Tone,
      Markdown,
    ],
    injectCSS: false,
    content: source.value,
    contentType: 'markdown',
    editorProps: {
      attributes: { role: 'textbox', 'aria-multiline': 'true', 'aria-label': translate('المحرر المرئي') },
    },
    onUpdate: ({ editor }) => change(editor.getMarkdown()),
    onTransaction: ({ editor }) => {
      const names = {
        heading: 'heading',
        bold: 'bold',
        list: 'bulletList',
        quote: 'blockquote',
        link: 'link',
        code: 'code',
        block: 'codeBlock',
        table: 'table',
        italic: 'italic',
        ordered: 'orderedList',
      };
      for (const b of document.querySelectorAll('[data-table]')) b.hidden = !editor.isActive('table');
      for (const btn of document.querySelectorAll('[data-format]'))
        if (names[btn.dataset.format])
          btn.setAttribute('aria-pressed', String(editor.isActive(names[btn.dataset.format])));
    },
  });
  return {
    destroy: () => editor.destroy(),
    image: (src, alt) => editor.chain().focus().setImage({ src, alt }).run(),
    format(mode, tone) {
      const chain = editor.chain().focus();
      if (mode === 'link') {
        const href = prompt(translate('وجهة الرابط'), editor.getAttributes('link').href || 'https://');
        if (href === null) return;
        if (!href) return chain.extendMarkRange('link').unsetLink().run();
        if (!/^https?:\/\//i.test(href)) return alert(translate('استخدم رابط HTTP أو HTTPS'));
        if (editor.state.selection.empty && !editor.isActive('link'))
          return chain.insertContent({ type: 'text', text: href, marks: [{ type: 'link', attrs: { href } }] }).run();
        return chain.extendMarkRange('link').setLink({ href }).run();
      }
      const actions = {
        heading: () => chain.toggleHeading({ level: 2 }),
        bold: () => chain.toggleBold(),
        list: () => chain.toggleBulletList(),
        quote: () => chain.toggleBlockquote(),
        code: () => chain.toggleCode(),
        italic: () => chain.toggleItalic(),
        ordered: () => chain.toggleOrderedList(),
        block: () => chain.toggleCodeBlock(),
        table: () => chain.insertTable({ rows: 3, cols: 2, withHeaderRow: true }),
        row: () => chain.addRowAfter(),
        column: () => chain.addColumnAfter(),
        removeTable: () => chain.deleteTable(),
        tone: () => (tone ? chain.setMark('tone', { tone }) : chain.unsetMark('tone')),
      };
      actions[mode]().run();
    },
  };
}
