import type { ContentBlock } from '../types/models';

function escapeMarkdownText(text: string): string {
  return text.replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

/**
 * Deterministic, XSS-safe Markdown renderer for structured M5 content blocks.
 * Never emits raw HTML tags or unsafe URI schemes.
 */
export function blocksToMarkdown(blocks: readonly ContentBlock[]): string {
  const parts: string[] = [];

  for (const block of blocks) {
    switch (block.type) {
      case 'heading': {
        const hashes = block.level === 2 ? '##' : '###';
        parts.push(`${hashes} ${escapeMarkdownText(block.text.trim())}`);
        break;
      }
      case 'paragraph': {
        parts.push(escapeMarkdownText(block.text.trim()));
        break;
      }
      case 'bullet_list': {
        parts.push(
          block.items.map((item) => `- ${escapeMarkdownText(item.trim())}`).join('\n'),
        );
        break;
      }
      case 'ordered_list': {
        parts.push(
          block.items
            .map((item, idx) => `${idx + 1}. ${escapeMarkdownText(item.trim())}`)
            .join('\n'),
        );
        break;
      }
      case 'quote': {
        const lines = block.text
          .trim()
          .split('\n')
          .map((line) => `> ${escapeMarkdownText(line)}`);
        if (block.attribution?.trim()) {
          lines.push(`> — ${escapeMarkdownText(block.attribution.trim())}`);
        }
        parts.push(lines.join('\n'));
        break;
      }
      case 'callout_warning': {
        parts.push(
          `> **${escapeMarkdownText(block.title.trim())}**\n> ${escapeMarkdownText(block.text.trim()).replace(/\n/g, '\n> ')}`,
        );
        break;
      }
      case 'link_card': {
        const title = escapeMarkdownText(block.title.trim());
        const desc = block.description?.trim()
          ? ` — ${escapeMarkdownText(block.description.trim())}`
          : '';
        parts.push(`[${title}](${block.url})${desc}`);
        break;
      }
      case 'image': {
        const alt = escapeMarkdownText(block.alt.trim());
        const caption = block.caption?.trim()
          ? `\n*${escapeMarkdownText(block.caption.trim())}*`
          : '';
        parts.push(`![${alt}](${block.url})${caption}`);
        break;
      }
      case 'video': {
        const label = block.caption?.trim()
          ? escapeMarkdownText(block.caption.trim())
          : 'Video';
        parts.push(`[![${label}](${block.posterUrl})](${block.streamUrl})`);
        break;
      }
    }
  }

  return parts.filter(Boolean).join('\n\n').slice(0, 40000);
}

function countWords(text: string): number {
  const cleaned = text.trim();
  if (!cleaned) return 0;
  return cleaned.split(/\s+/).filter(Boolean).length;
}

function blockWordCount(blocks: readonly ContentBlock[]): number {
  let words = 0;
  for (const b of blocks) {
    switch (b.type) {
      case 'heading':
      case 'paragraph':
        words += countWords(b.text);
        break;
      case 'bullet_list':
      case 'ordered_list':
        for (const item of b.items) words += countWords(item);
        break;
      case 'quote':
        words += countWords(b.text) + countWords(b.attribution ?? '');
        break;
      case 'callout_warning':
        words += countWords(b.title) + countWords(b.text);
        break;
      case 'link_card':
        words += countWords(b.title) + countWords(b.description ?? '');
        break;
      case 'image':
        words += countWords(b.caption ?? '');
        break;
      case 'video':
        words += countWords(b.caption ?? '');
        break;
    }
  }
  return words;
}

/**
 * Estimates reading time in minutes (minimum 1) using the richer language track
 * (~180 wpm bilingual cybersecurity awareness reading speed).
 */
export function estimateReadingTimeMin(input: {
  summaryAr?: string;
  summaryEn?: string;
  blocksAr: readonly ContentBlock[];
  blocksEn: readonly ContentBlock[];
}): number {
  const arWords = countWords(input.summaryAr ?? '') + blockWordCount(input.blocksAr);
  const enWords = countWords(input.summaryEn ?? '') + blockWordCount(input.blocksEn);
  const primaryWords = Math.max(arWords, enWords);
  if (primaryWords <= 0) return 1;
  return Math.max(1, Math.ceil(primaryWords / 180));
}

export function extractInlineMediaIds(
  blocks: readonly ContentBlock[],
): { imageIds: string[]; videoIds: string[] } {
  const imageSet = new Set<string>();
  const videoSet = new Set<string>();
  for (const b of blocks) {
    if (b.type === 'image') imageSet.add(b.mediaId);
    else if (b.type === 'video') videoSet.add(b.mediaId);
  }
  return { imageIds: [...imageSet], videoIds: [...videoSet] };
}
