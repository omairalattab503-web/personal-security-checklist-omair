import { Editor } from '@tiptap/core';
import StarterKit from '@tiptap/starter-kit';
import { Markdown } from '@tiptap/markdown';
import Image from '@tiptap/extension-image';

export function createVisual(element, source, change, translate) {
  const editor = new Editor({
    element,
    extensions: [StarterKit.configure({ link: { openOnClick: false, autolink: false } }), Image, Markdown],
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
      };
      for (const btn of document.querySelectorAll('[data-format]'))
        btn.setAttribute('aria-pressed', String(editor.isActive(names[btn.dataset.format])));
    },
  });
  return {
    destroy: () => editor.destroy(),
    image: (src, alt) => editor.chain().focus().setImage({ src, alt }).run(),
    format(mode) {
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
      };
      actions[mode]().run();
    },
  };
}
