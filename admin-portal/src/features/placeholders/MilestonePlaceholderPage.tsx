import { CheckCircle2, Info, type LucideIcon } from 'lucide-react';
import { StatusBadge } from '../../design-system/States';
import type { PortalStrings } from '../../i18n/en';
import { useI18n } from '../../i18n/I18nContext';

type PlaceholderKey = keyof PortalStrings['placeholders'];

export function MilestonePlaceholderPage({
  sectionKey,
  icon: Icon,
}: {
  sectionKey: PlaceholderKey;
  icon: LucideIcon;
}) {
  const { strings } = useI18n();
  const data = strings.placeholders[sectionKey];

  return (
    <section className="cy-card" style={{ padding: '2rem' }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem', flexWrap: 'wrap', marginBlockEnd: '1rem' }}>
        <span
          style={{
            inlineSize: '50px',
            blockSize: '50px',
            borderRadius: '14px',
            background: 'var(--cy-tint)',
            border: '1px solid var(--cy-stroke)',
            color: 'var(--cy-primary)',
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <Icon size={24} aria-hidden="true" />
        </span>
        <div>
          <div style={{ marginBlockEnd: '0.3rem' }}>
            <StatusBadge tone="brand">{strings.plannedFor(data.milestone)}</StatusBadge>
          </div>
          <h2 style={{ fontSize: '1.35rem', fontWeight: 800 }}>{data.title}</h2>
        </div>
      </div>

      <p style={{ color: 'var(--cy-sub)', fontSize: '0.95rem', lineHeight: 1.7, maxWidth: '68ch', marginBlockEnd: '1.25rem' }}>
        {data.desc}
      </p>

      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))',
          gap: '0.75rem',
          marginBlockEnd: '1.5rem',
        }}
      >
        {data.highlights.map((item) => (
          <div
            key={item}
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '0.55rem',
              padding: '0.85rem 1rem',
              borderRadius: '12px',
              background: 'var(--cy-elevated)',
              border: '1px solid var(--cy-line)',
              fontSize: '0.86rem',
              fontWeight: 600,
            }}
          >
            <CheckCircle2 size={16} style={{ color: 'var(--cy-essential)', flexShrink: 0 }} aria-hidden="true" />
            <span>{item}</span>
          </div>
        ))}
      </div>

      <div className="cy-banner cy-banner-info">
        <Info size={17} style={{ color: 'var(--cy-info)', flexShrink: 0, marginBlockStart: '2px' }} aria-hidden="true" />
        <span>{strings.milestoneFoundationNote}</span>
      </div>
    </section>
  );
}
