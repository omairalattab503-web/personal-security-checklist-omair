import {
  AlertTriangle,
  ArrowDown,
  ArrowUp,
  Bold,
  Code2,
  Heading2,
  Image as ImageIcon,
  Italic,
  Link2,
  List,
  ListOrdered,
  Pilcrow,
  Quote,
  Trash2,
  Video,
} from 'lucide-react';
import { useEffect, useId, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { StatusBadge } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type { ContentBlock, VerifiedMediaItem } from '../../services/portalBackend';

interface BlockEditorProps {
  blocks: ContentBlock[];
  dir: 'rtl' | 'ltr';
  onChange: (next: ContentBlock[]) => void;
  disabled?: boolean;
  onRequestMediaPick: (
    resourceType: 'image' | 'video',
    onSelect: (media: VerifiedMediaItem) => void,
  ) => void;
}

const BLOCK_ICONS = {
  heading: Heading2,
  paragraph: Pilcrow,
  bullet_list: List,
  ordered_list: ListOrdered,
  quote: Quote,
  callout_warning: AlertTriangle,
  link_card: Link2,
  image: ImageIcon,
  video: Video,
} as const;

export function BlockEditor({
  blocks,
  dir,
  onChange,
  disabled = false,
  onRequestMediaPick,
}: BlockEditorProps) {
  const { strings } = useI18n();

  function updateBlock(index: number, next: ContentBlock) {
    const copy = [...blocks];
    copy[index] = next;
    onChange(copy);
  }

  function removeBlock(index: number) {
    onChange(blocks.filter((_, i) => i !== index));
  }

  function moveBlock(index: number, delta: -1 | 1) {
    const target = index + delta;
    if (target < 0 || target >= blocks.length) return;
    const copy = [...blocks];
    [copy[index], copy[target]] = [copy[target], copy[index]];
    onChange(copy);
  }

  function addBlock(type: ContentBlock['type']) {
    if (type === 'image') {
      onRequestMediaPick('image', (media) => {
        const url =
          media.deliveryUrls?.card800 ?? media.deliveryUrls?.hero1200 ?? '';
        onChange([
          ...blocks,
          {
            type: 'image',
            mediaId: media.id,
            url,
            alt: media.altAr || media.altEn || 'CYBERELLE media',
          },
        ]);
      });
      return;
    }
    if (type === 'video') {
      onRequestMediaPick('video', (media) => {
        const streamUrl = media.deliveryUrls?.streamUrl ?? '';
        const posterUrl = media.deliveryUrls?.posterUrl ?? '';
        onChange([
          ...blocks,
          {
            type: 'video',
            mediaId: media.id,
            streamUrl,
            posterUrl,
            ...(media.durationSec ? { durationSec: media.durationSec } : {}),
          },
        ]);
      });
      return;
    }
    const defaults: Record<Exclude<ContentBlock['type'], 'image' | 'video'>, ContentBlock> = {
      heading: { type: 'heading', level: 2, text: '' },
      paragraph: { type: 'paragraph', text: '' },
      bullet_list: { type: 'bullet_list', items: [''] },
      ordered_list: { type: 'ordered_list', items: [''] },
      quote: { type: 'quote', text: '' },
      callout_warning: { type: 'callout_warning', title: '', text: '' },
      link_card: { type: 'link_card', title: '', url: 'https://' },
    };
    onChange([...blocks, defaults[type]]);
  }

  function applyFormat(index: number, block: ContentBlock, mode: 'bold' | 'italic' | 'code' | 'link') {
    if (block.type !== 'paragraph') return;
    const token =
      mode === 'bold'
        ? '**text**'
        : mode === 'italic'
          ? '*text*'
          : mode === 'code'
            ? '`code`'
            : '[label](https://example.com)';
    updateBlock(index, {
      ...block,
      text: block.text ? `${block.text} ${token}` : token,
    });
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
      {blocks.length === 0 && (
        <div
          style={{
            padding: '1.25rem',
            borderRadius: '14px',
            border: '1px dashed var(--cy-stroke)',
            color: 'var(--cy-sub)',
            fontSize: '0.86rem',
            textAlign: 'center',
          }}
        >
          {strings.cms.blocks.emptyBlocks}
        </div>
      )}

      {blocks.map((block, index) => {
        const Icon = BLOCK_ICONS[block.type];
        return (
          <div key={index} className="cy-block-card" dir={dir}>
            <div className="cy-block-card-head">
              <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem' }}>
                <StatusBadge tone={block.type === 'callout_warning' ? 'danger' : 'muted'}>
                  <Icon size={12} aria-hidden="true" />
                  <span>{strings.cms.blocks[block.type]}</span>
                </StatusBadge>
                {block.type === 'paragraph' && !disabled && (
                  <div className="cy-format-bar" aria-label="Formatting">
                    <button
                      type="button"
                      className="cy-format-btn"
                      title={strings.cms.blocks.formatBold}
                      aria-label={strings.cms.blocks.formatBold}
                      onClick={() => applyFormat(index, block, 'bold')}
                    >
                      <Bold size={13} aria-hidden="true" />
                    </button>
                    <button
                      type="button"
                      className="cy-format-btn"
                      title={strings.cms.blocks.formatItalic}
                      aria-label={strings.cms.blocks.formatItalic}
                      onClick={() => applyFormat(index, block, 'italic')}
                    >
                      <Italic size={13} aria-hidden="true" />
                    </button>
                    <button
                      type="button"
                      className="cy-format-btn"
                      title={strings.cms.blocks.formatCode}
                      aria-label={strings.cms.blocks.formatCode}
                      onClick={() => applyFormat(index, block, 'code')}
                    >
                      <Code2 size={13} aria-hidden="true" />
                    </button>
                    <button
                      type="button"
                      className="cy-format-btn"
                      title={strings.cms.blocks.formatLink}
                      aria-label={strings.cms.blocks.formatLink}
                      onClick={() => applyFormat(index, block, 'link')}
                    >
                      <Link2 size={13} aria-hidden="true" />
                    </button>
                  </div>
                )}
              </div>

              {!disabled && (
                <div style={{ display: 'flex', gap: '0.25rem' }}>
                  <button
                    type="button"
                    className="cy-format-btn"
                    onClick={() => moveBlock(index, -1)}
                    disabled={index === 0}
                    aria-label={strings.cms.blocks.moveUp}
                  >
                    <ArrowUp size={14} aria-hidden="true" />
                  </button>
                  <button
                    type="button"
                    className="cy-format-btn"
                    onClick={() => moveBlock(index, 1)}
                    disabled={index === blocks.length - 1}
                    aria-label={strings.cms.blocks.moveDown}
                  >
                    <ArrowDown size={14} aria-hidden="true" />
                  </button>
                  <button
                    type="button"
                    className="cy-format-btn"
                    onClick={() => removeBlock(index)}
                    aria-label={strings.cms.blocks.remove}
                    style={{ color: 'var(--cy-advanced)' }}
                  >
                    <Trash2 size={14} aria-hidden="true" />
                  </button>
                </div>
              )}
            </div>

            {block.type === 'heading' && (
              <div style={{ display: 'flex', gap: '0.5rem' }}>
                <select
                  className="cy-select"
                  style={{ inlineSize: '84px' }}
                  disabled={disabled}
                  value={block.level}
                  aria-label="Heading level"
                  onChange={(e) =>
                    updateBlock(index, {
                      ...block,
                      level: Number(e.target.value) === 3 ? 3 : 2,
                    })
                  }
                >
                  <option value={2}>H2</option>
                  <option value={3}>H3</option>
                </select>
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.text}
                  onChange={(e) => updateBlock(index, { ...block, text: e.target.value })}
                  placeholder={strings.cms.blocks.heading}
                />
              </div>
            )}

            {block.type === 'paragraph' && (
              <textarea
                className="cy-textarea"
                disabled={disabled}
                value={block.text}
                onChange={(e) => updateBlock(index, { ...block, text: e.target.value })}
                placeholder={strings.cms.blocks.paragraph}
              />
            )}

            {(block.type === 'bullet_list' || block.type === 'ordered_list') && (
              <textarea
                className="cy-textarea"
                disabled={disabled}
                value={block.items.join('\n')}
                onChange={(e) =>
                  updateBlock(index, {
                    ...block,
                    items: e.target.value.split('\n'),
                  })
                }
                placeholder={strings.cms.blocks.oneItemPerLine}
              />
            )}

            {block.type === 'quote' && (
              <>
                <textarea
                  className="cy-textarea"
                  disabled={disabled}
                  value={block.text}
                  onChange={(e) => updateBlock(index, { ...block, text: e.target.value })}
                  placeholder={strings.cms.blocks.quote}
                />
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.attribution ?? ''}
                  onChange={(e) =>
                    updateBlock(index, { ...block, attribution: e.target.value })
                  }
                  placeholder={strings.cms.blocks.attribution}
                />
              </>
            )}

            {block.type === 'callout_warning' && (
              <>
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.title}
                  onChange={(e) => updateBlock(index, { ...block, title: e.target.value })}
                  placeholder={strings.cms.blocks.warningTitle}
                />
                <textarea
                  className="cy-textarea"
                  disabled={disabled}
                  value={block.text}
                  onChange={(e) => updateBlock(index, { ...block, text: e.target.value })}
                  placeholder={strings.cms.blocks.callout_warning}
                />
              </>
            )}

            {block.type === 'link_card' && (
              <>
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.title}
                  onChange={(e) => updateBlock(index, { ...block, title: e.target.value })}
                  placeholder={strings.cms.blocks.link_card}
                />
                <input
                  type="url"
                  dir="ltr"
                  className="cy-input"
                  disabled={disabled}
                  value={block.url}
                  onChange={(e) => updateBlock(index, { ...block, url: e.target.value })}
                  placeholder={strings.cms.blocks.linkUrl}
                />
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.description ?? ''}
                  onChange={(e) =>
                    updateBlock(index, { ...block, description: e.target.value })
                  }
                  placeholder={strings.cms.blocks.caption}
                />
              </>
            )}

            {block.type === 'image' && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.5rem' }}>
                {block.url && (
                  <img
                    src={block.url}
                    alt={block.alt}
                    style={{ maxBlockSize: '180px', borderRadius: '10px', objectFit: 'cover' }}
                  />
                )}
                <span className="cy-mono" style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
                  mediaId: {block.mediaId}
                </span>
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.alt}
                  onChange={(e) => updateBlock(index, { ...block, alt: e.target.value })}
                  placeholder={strings.cms.blocks.altText}
                />
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.caption ?? ''}
                  onChange={(e) =>
                    updateBlock(index, { ...block, caption: e.target.value })
                  }
                  placeholder={strings.cms.blocks.caption}
                />
              </div>
            )}

            {block.type === 'video' && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.5rem' }}>
                <span className="cy-mono" style={{ fontSize: '0.73rem', color: 'var(--cy-sub)' }}>
                  video mediaId: {block.mediaId}
                  {block.durationSec ? ` · ${Math.round(block.durationSec)}s` : ''}
                </span>
                <input
                  type="text"
                  className="cy-input"
                  disabled={disabled}
                  value={block.caption ?? ''}
                  onChange={(e) =>
                    updateBlock(index, { ...block, caption: e.target.value })
                  }
                  placeholder={strings.cms.blocks.caption}
                />
              </div>
            )}
          </div>
        );
      })}

      {!disabled && (
        <div className="cy-add-block-row" aria-label={strings.cms.blocks.addBlock}>
          {(
            [
              'heading',
              'paragraph',
              'bullet_list',
              'ordered_list',
              'quote',
              'callout_warning',
              'link_card',
              'image',
              'video',
            ] as const
          ).map((type) => {
            const Icon = BLOCK_ICONS[type];
            return (
              <button
                key={type}
                type="button"
                className="cy-chip-btn"
                onClick={() => addBlock(type)}
              >
                <Icon size={13} aria-hidden="true" />
                <span>{strings.cms.blocks[type]}</span>
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
}

interface VerifiedMediaPickerDialogProps {
  open: boolean;
  resourceType: 'image' | 'video';
  items: VerifiedMediaItem[];
  loading: boolean;
  onSelect: (media: VerifiedMediaItem) => void;
  onClose: () => void;
}

export function VerifiedMediaPickerDialog({
  open,
  resourceType,
  items,
  loading,
  onSelect,
  onClose,
}: VerifiedMediaPickerDialogProps) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  const { strings } = useI18n();
  const [selected, setSelected] = useState<string | null>(null);
  const [query, setQuery] = useState('');

  useEffect(() => {
    const d = ref.current;
    if (!d) return;
    if (open && !d.open) {
      if (typeof d.showModal === 'function') d.showModal();
      else d.setAttribute('open', '');
    } else if (!open && d.open) {
      if (typeof d.close === 'function') d.close('');
      else d.removeAttribute('open');
    }
  }, [open]);

  const q = query.trim().toLowerCase();
  const filteredItems = q
    ? items.filter((it) =>
        `${it.fileName ?? ''} ${it.id} ${it.altAr} ${it.altEn} ${it.format}`
          .toLowerCase()
          .includes(q),
      )
    : items;

  return (
    <dialog
      ref={ref}
      className="cy-dialog cy-dialog-lg"
      aria-labelledby={titleId}
      onClose={() => {
        setSelected(null);
        setQuery('');
        onClose();
      }}
    >
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '0.5rem', marginBlockEnd: '0.75rem' }}>
        <div>
          <h2 id={titleId} style={{ fontSize: '1.1rem', fontWeight: 800, marginBlockEnd: '0.2rem' }}>
            {strings.cms.blocks.selectMedia} ({resourceType})
          </h2>
          <p style={{ color: 'var(--cy-sub)', fontSize: '0.8rem' }}>
            Cloudinary · un4xuu8y · ready &amp; public
          </p>
        </div>
        <Link
          to="/media"
          className="cy-btn cy-btn-secondary"
          style={{ minBlockSize: '32px', fontSize: '0.76rem' }}
          onClick={() => ref.current?.close('cancel')}
        >
          {strings.mediaLib.manageLibraryLink}
        </Link>
      </div>

      {items.length > 0 && (
        <input
          type="search"
          className="cy-input"
          style={{ marginBlockEnd: '0.85rem', minBlockSize: '38px' }}
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder={strings.mediaLib.searchPlaceholder}
          aria-label={strings.mediaLib.searchPlaceholder}
        />
      )}

      {loading ? (
        <p style={{ color: 'var(--cy-sub)', fontSize: '0.88rem' }}>{strings.loading}</p>
      ) : filteredItems.length === 0 ? (
        <div
          style={{
            padding: '1.5rem',
            borderRadius: '14px',
            border: '1px dashed var(--cy-stroke)',
            textAlign: 'center',
            color: 'var(--cy-sub)',
            fontSize: '0.86rem',
          }}
        >
          {strings.mediaLib.emptyTitle}
        </div>
      ) : (
        <div className="cy-media-pick-grid">
          {filteredItems.map((item) => {
            const thumb =
              item.deliveryUrls?.thumb400 ??
              item.deliveryUrls?.posterUrl ??
              item.deliveryUrls?.card800;
            return (
              <button
                key={item.id}
                type="button"
                className="cy-media-pick-card"
                style={
                  selected === item.id ? { borderColor: 'var(--cy-primary)' } : undefined
                }
                onClick={() => {
                  setSelected(item.id);
                  onSelect(item);
                  onClose();
                }}
              >
                {thumb && (
                  <img
                    src={thumb}
                    loading="lazy"
                    alt={item.altAr || item.altEn || item.fileName || item.id}
                    style={{ inlineSize: '100%', blockSize: '92px', objectFit: 'cover', borderRadius: '8px' }}
                  />
                )}
                <span style={{ fontSize: '0.74rem', fontWeight: 700, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap', inlineSize: '100%' }}>
                  {item.fileName || item.id}
                </span>
                <span className="cy-mono" style={{ fontSize: '0.68rem', color: 'var(--cy-sub)' }}>
                  {item.format.toUpperCase()} · {item.width}×{item.height}
                  {item.referenceCount > 0 ? ` · #${item.referenceCount}` : ''}
                </span>
              </button>
            );
          })}
        </div>
      )}

      <div className="cy-dialog-actions">
        <button
          type="button"
          autoFocus
          className="cy-btn cy-btn-secondary"
          onClick={() => ref.current?.close('cancel')}
        >
          {strings.close}
        </button>
      </div>
    </dialog>
  );
}
