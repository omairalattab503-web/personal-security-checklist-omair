import { AlertTriangle, Clock, ExternalLink, Lock, Moon, Shield, Sun } from 'lucide-react';
import { useState } from 'react';
import { StatusBadge } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type {
  AlertSeverity,
  ContentBlock,
  PostContentType,
  PostVisibility,
} from '../../services/portalBackend';

interface MobilePostPreviewProps {
  contentType: PostContentType;
  alertSeverity: AlertSeverity | null;
  visibility: PostVisibility;
  titleAr: string;
  titleEn: string;
  summaryAr: string;
  summaryEn: string;
  blocksAr: ContentBlock[];
  blocksEn: ContentBlock[];
  categoryLabelAr: string;
  categoryLabelEn: string;
  authorDisplayName: string;
  coverUrl?: string | null;
}

/**
 * Realistic XSS-safe CYBERELLE mobile phone preview rendered purely via
 * React text nodes (zero raw HTML injection).
 */
export function MobilePostPreview({
  contentType,
  alertSeverity,
  visibility,
  titleAr,
  titleEn,
  summaryAr,
  summaryEn,
  blocksAr,
  blocksEn,
  categoryLabelAr,
  categoryLabelEn,
  authorDisplayName,
  coverUrl,
}: MobilePostPreviewProps) {
  const { strings, locale } = useI18n();
  const [previewLang, setPreviewLang] = useState<'ar' | 'en'>(locale);
  const [previewTheme, setPreviewTheme] = useState<'dark' | 'light'>('dark');

  const isAr = previewLang === 'ar';
  const title = isAr ? titleAr || titleEn : titleEn || titleAr;
  const summary = isAr ? summaryAr || summaryEn : summaryEn || summaryAr;
  const blocks = isAr ? (blocksAr.length > 0 ? blocksAr : blocksEn) : (blocksEn.length > 0 ? blocksEn : blocksAr);
  const categoryLabel = isAr ? categoryLabelAr : categoryLabelEn;

  const estWords = [
    summary,
    ...blocks.map((b) => {
      if ('items' in b) return b.items.join(' ');
      if ('title' in b && 'text' in b) return `${b.title} ${b.text}`;
      if ('text' in b) return b.text;
      if ('title' in b) return b.title;
      return '';
    }),
  ]
    .join(' ')
    .trim()
    .split(/\s+/)
    .filter(Boolean).length;
  const readingMin = Math.max(1, Math.ceil(estWords / 180));

  return (
    <section className="cy-phone-stage">
      <div
        style={{
          inlineSize: '100%',
          display: 'flex',
          flexWrap: 'wrap',
          justifyContent: 'space-between',
          alignItems: 'center',
          gap: '0.75rem',
        }}
      >
        <div>
          <h3 className="cy-card-title">{strings.cms.preview.title}</h3>
          <p className="cy-card-sub">{strings.cms.preview.sub}</p>
        </div>

        <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
          <div className="cy-lang-pill-group" role="group" aria-label="Preview language">
            <button
              type="button"
              className={`cy-lang-pill ${previewLang === 'ar' ? 'active' : ''}`}
              onClick={() => setPreviewLang('ar')}
            >
              {strings.cms.preview.langAr}
            </button>
            <button
              type="button"
              className={`cy-lang-pill ${previewLang === 'en' ? 'active' : ''}`}
              onClick={() => setPreviewLang('en')}
            >
              {strings.cms.preview.langEn}
            </button>
          </div>
          <div className="cy-lang-pill-group" role="group" aria-label="Preview theme">
            <button
              type="button"
              className={`cy-lang-pill ${previewTheme === 'dark' ? 'active' : ''}`}
              onClick={() => setPreviewTheme('dark')}
            >
              <Moon size={12} style={{ marginInlineEnd: '4px' }} aria-hidden="true" />
              {strings.cms.preview.themeDark}
            </button>
            <button
              type="button"
              className={`cy-lang-pill ${previewTheme === 'light' ? 'active' : ''}`}
              onClick={() => setPreviewTheme('light')}
            >
              <Sun size={12} style={{ marginInlineEnd: '4px' }} aria-hidden="true" />
              {strings.cms.preview.themeLight}
            </button>
          </div>
        </div>
      </div>

      <div
        className="cy-phone-frame"
        data-preview-theme={previewTheme}
        dir={isAr ? 'rtl' : 'ltr'}
        lang={previewLang}
      >
        <div className="cy-phone-notch">
          <span>CYBERELLE</span>
          <span style={{ color: 'var(--p-sub)' }}>9:41</span>
        </div>

        <div className="cy-phone-body">
          {coverUrl && (
            <img
              src={coverUrl}
              alt={title}
              style={{
                inlineSize: '100%',
                blockSize: '175px',
                objectFit: 'cover',
                borderRadius: '18px',
              }}
            />
          )}

          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.4rem', alignItems: 'center' }}>
            <StatusBadge tone="brand">
              <Shield size={11} aria-hidden="true" />
              <span>{categoryLabel}</span>
            </StatusBadge>
            <StatusBadge
              tone={
                contentType === 'security_alert'
                  ? alertSeverity === 'critical'
                    ? 'danger'
                    : 'warn'
                  : 'info'
              }
            >
              {strings.cms.contentTypes[contentType]}
            </StatusBadge>
            {visibility === 'internal' && (
              <StatusBadge tone="muted">
                <Lock size={11} aria-hidden="true" />
                <span>{strings.cms.preview.internalBadge}</span>
              </StatusBadge>
            )}
          </div>

          <h4 style={{ fontSize: '1.22rem', fontWeight: 800, lineHeight: 1.35 }}>
            {title || (isAr ? 'عنوان المنشور' : 'Untitled Post')}
          </h4>

          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '0.65rem',
              fontSize: '0.76rem',
              color: 'var(--p-sub)',
            }}
          >
            <span>{authorDisplayName}</span>
            <span>·</span>
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}>
              <Clock size={12} aria-hidden="true" />
              {strings.cms.readingTime(readingMin)}
            </span>
          </div>

          {summary && (
            <p style={{ fontSize: '0.9rem', lineHeight: 1.65, color: 'var(--p-sub)' }}>
              {summary}
            </p>
          )}

          <hr style={{ border: 0, borderBlockStart: '1px solid var(--p-line)', margin: '0.25rem 0' }} />

          {blocks.length === 0 && !summary && (
            <p style={{ color: 'var(--p-sub)', fontSize: '0.84rem', textAlign: 'center' }}>
              {strings.cms.preview.noContent}
            </p>
          )}

          {blocks.map((b, i) => {
            switch (b.type) {
              case 'heading':
                return b.level === 2 ? (
                  <h5 key={i} style={{ fontSize: '1.05rem', fontWeight: 800 }}>
                    {b.text}
                  </h5>
                ) : (
                  <h6 key={i} style={{ fontSize: '0.95rem', fontWeight: 700 }}>
                    {b.text}
                  </h6>
                );
              case 'paragraph':
                return (
                  <p key={i} style={{ fontSize: '0.9rem', lineHeight: 1.7, whiteSpace: 'pre-wrap' }}>
                    {b.text}
                  </p>
                );
              case 'bullet_list':
                return (
                  <ul key={i} style={{ paddingInlineStart: '1.25rem', fontSize: '0.88rem', lineHeight: 1.7 }}>
                    {b.items.filter(Boolean).map((it, j) => (
                      <li key={j}>{it}</li>
                    ))}
                  </ul>
                );
              case 'ordered_list':
                return (
                  <ol key={i} style={{ paddingInlineStart: '1.25rem', fontSize: '0.88rem', lineHeight: 1.7 }}>
                    {b.items.filter(Boolean).map((it, j) => (
                      <li key={j}>{it}</li>
                    ))}
                  </ol>
                );
              case 'quote':
                return (
                  <blockquote key={i} className="cy-phone-quote">
                    <p style={{ fontSize: '0.88rem', lineHeight: 1.65 }}>{b.text}</p>
                    {b.attribution && (
                      <footer style={{ fontSize: '0.75rem', color: 'var(--p-sub)', marginBlockStart: '0.25rem' }}>
                        — {b.attribution}
                      </footer>
                    )}
                  </blockquote>
                );
              case 'callout_warning':
                return (
                  <div key={i} className="cy-phone-callout">
                    <div
                      style={{
                        display: 'flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        fontWeight: 800,
                        fontSize: '0.86rem',
                        color: 'var(--p-danger)',
                        marginBlockEnd: '0.25rem',
                      }}
                    >
                      <AlertTriangle size={14} aria-hidden="true" />
                      <span>{b.title}</span>
                    </div>
                    <p style={{ fontSize: '0.84rem', lineHeight: 1.6 }}>{b.text}</p>
                  </div>
                );
              case 'link_card':
                return (
                  <div key={i} className="cy-phone-linkcard">
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', fontWeight: 700, fontSize: '0.86rem', color: 'var(--p-primary)' }}>
                      <ExternalLink size={13} aria-hidden="true" />
                      <span>{b.title}</span>
                    </div>
                    {b.description && (
                      <p style={{ fontSize: '0.78rem', color: 'var(--p-sub)', marginBlockStart: '0.2rem' }}>
                        {b.description}
                      </p>
                    )}
                  </div>
                );
              case 'image':
                return (
                  <figure key={i} style={{ margin: 0 }}>
                    <img
                      src={b.url}
                      alt={b.alt}
                      style={{ inlineSize: '100%', borderRadius: '14px', objectFit: 'cover' }}
                    />
                    {b.caption && (
                      <figcaption style={{ fontSize: '0.74rem', color: 'var(--p-sub)', marginBlockStart: '0.25rem', textAlign: 'center' }}>
                        {b.caption}
                      </figcaption>
                    )}
                  </figure>
                );
              case 'video':
                return (
                  <div key={i} className="cy-phone-linkcard" style={{ textAlign: 'center' }}>
                    {b.posterUrl && (
                      <img
                        src={b.posterUrl}
                        alt={b.caption || 'Video'}
                        style={{ inlineSize: '100%', borderRadius: '10px', objectFit: 'cover' }}
                      />
                    )}
                    <p style={{ fontSize: '0.76rem', color: 'var(--p-sub)', marginBlockStart: '0.35rem' }}>
                      {b.caption || 'Cloudinary Video'}
                    </p>
                  </div>
                );
            }
          })}
        </div>
      </div>
    </section>
  );
}
