export function format(source, start, end, mode, lang, tone) {
  const ar = lang === 'ar';
  const placeholders = {
    heading: ar ? 'عنوان فرعي' : 'Heading',
    list: ar ? 'بند' : 'Item',
    quote: ar ? 'اقتباس' : 'Quote',
    link: ar ? 'نص الرابط' : 'Link',
    bold: ar ? 'نص' : 'Text',
    code: 'code',
    block: 'code',
    ordered: ar ? 'بند' : 'Item',
    italic: ar ? 'نص' : 'Text',
    tone: ar ? 'نص' : 'Text',
  };
  const selected = source.slice(start, end) || placeholders[mode];
  let before = '',
    after = '',
    body = selected;
  if (mode === 'italic') before = after = '*';
  else if (mode === 'table') {
    before = start ? '\n\n' : '';
    body =
      '| ' +
      (source.slice(start, end).replace(/[|\n]/g, ' ') || (ar ? 'البند' : 'Item')) +
      ' | ' +
      (ar ? 'الحالة' : 'Status') +
      ' |\n| --- | --- |\n|   |   |\n|   |   |';
    after = '\n\n';
  } else if (mode === 'block') {
    const fence = String.fromCharCode(96).repeat(
      Math.max(3, ...Array.from(selected.matchAll(/\x60+/g), (m) => m[0].length + 1)),
    );
    before = (start ? '\n\n' : '') + fence + '\n';
    after = '\n' + fence + '\n';
  } else if (mode === 'tone') {
    const clean = selected.replace(/==(gold|blue|green|rose):([^\n]+?)==/g, '$2');
    if (!tone) body = clean;
    else {
      before = '==' + tone + ':';
      after = '==';
      body = clean.split('\n').join('==\n' + before);
    }
  } else if (mode === 'bold') before = after = '**';
  else if (mode === 'code') before = after = String.fromCharCode(96);
  else if (mode === 'link') {
    before = '[';
    after = '](https://example.com)';
  } else {
    const marker = { heading: '## ', list: '- ', ordered: '1. ', quote: '> ' }[mode];
    before = (start && source[start - 1] !== '\n' ? '\n' : '') + marker;
    body = selected.split('\n').join('\n' + marker);
    after = end < source.length && source[end] !== '\n' ? '\n' : '';
  }
  const from = start + before.length;
  return { text: before + body + after, from, to: from + body.length };
}
