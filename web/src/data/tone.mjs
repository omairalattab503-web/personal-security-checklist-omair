export function toneToken(src, lexer) {
  const m = /^==(gold|blue|green|rose):([^\n]+?)==/.exec(src);
  if (m) return { type: 'tone', raw: m[0], tone: m[1], tokens: lexer.inlineTokens(m[2]) };
}
