export function format(source, start, end, mode, lang) {
  const ar = lang === 'ar';
  const placeholders = {
    heading: ar ? 'عنوان فرعي' : 'Heading',
    list: ar ? 'بند' : 'Item',
    quote: ar ? 'اقتباس' : 'Quote',
    link: ar ? 'نص الرابط' : 'Link',
    bold: ar ? 'نص' : 'Text',
    code: 'code',
  };
  const selected = source.slice(start, end) || placeholders[mode];
  let before = '',
    after = '',
    body = selected;
  if (mode === 'bold') before = after = '**';
  else if (mode === 'code') before = after = String.fromCharCode(96);
  else if (mode === 'link') {
    before = '[';
    after = '](https://example.com)';
  } else {
    const marker = { heading: '## ', list: '- ', quote: '> ' }[mode];
    before = (start && source[start - 1] !== '\n' ? '\n' : '') + marker;
    body = selected.split('\n').join('\n' + marker);
    after = end < source.length && source[end] !== '\n' ? '\n' : '';
  }
  const from = start + before.length;
  return { text: before + body + after, from, to: from + body.length };
}
