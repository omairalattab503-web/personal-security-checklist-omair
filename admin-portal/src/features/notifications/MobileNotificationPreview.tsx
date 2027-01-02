import { Bell, Link2, ShieldAlert, Sparkles } from 'lucide-react';
import { StatusBadge } from '../../design-system/States';
import { useI18n } from '../../i18n/I18nContext';
import type {
  NotificationAudience,
  NotificationType,
} from '../../services/portalBackend';

interface MobileNotificationPreviewProps {
  lang: 'ar' | 'en';
  onLangChange: (lang: 'ar' | 'en') => void;
  type: NotificationType;
  audience: NotificationAudience;
  titleAr: string;
  titleEn: string;
  bodyAr: string;
  bodyEn: string;
  route: string;
  topics: string[];
}

export function MobileNotificationPreview({
  lang,
  onLangChange,
  type,
  titleAr,
  titleEn,
  bodyAr,
  bodyEn,
  route,
  topics,
}: MobileNotificationPreviewProps) {
  const { strings } = useI18n();
  const isAr = lang === 'ar';
  const title =
    (isAr ? titleAr : titleEn).trim() ||
    strings.governance.notifications.previewPlaceholderTitle;
  const body =
    (isAr ? bodyAr : bodyEn).trim() ||
    strings.governance.notifications.previewPlaceholderBody;

  const CategoryIcon =
    type === 'security_alert'
      ? ShieldAlert
      : type === 'featured_content'
        ? Sparkles
        : Bell;

  const tone =
    type === 'security_alert'
      ? 'danger'
      : type === 'featured_content'
        ? 'brand'
        : type === 'announcement'
          ? 'info'
          : 'ok';

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: '0.5rem',
        }}
      >
        <h3 className="cy-card-title" style={{ fontSize: '0.92rem' }}>
          {strings.governance.notifications.previewHeading}
        </h3>
        <div className="cy-lang-pill-group" role="group" aria-label="Preview language">
          <button
            type="button"
            className={`cy-lang-pill ${isAr ? 'active' : ''}`}
            onClick={() => onLangChange('ar')}
          >
            AR
          </button>
          <button
            type="button"
            className={`cy-lang-pill ${!isAr ? 'active' : ''}`}
            onClick={() => onLangChange('en')}
          >
            EN
          </button>
        </div>
      </div>

      <div className="cy-phone-preview" dir={isAr ? 'rtl' : 'ltr'}>
        <div className="cy-phone-notch" aria-hidden="true" />
        <div className="cy-phone-clock" aria-hidden="true">
          9:41
        </div>
        <div style={{ textAlign: 'center', fontSize: '0.74rem', color: 'var(--cy-sub)' }}>
          {isAr ? 'السبت · 2 يناير' : 'Saturday · January 2'}
        </div>

        <article className="cy-phone-notif-card">
          <div className="cy-phone-notif-icon" aria-hidden="true">
            <CategoryIcon size={18} />
          </div>
          <div style={{ minInlineSize: 0, flex: 1, display: 'flex', flexDirection: 'column', gap: '0.2rem' }}>
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: '0.5rem',
                fontSize: '0.72rem',
                color: 'var(--cy-sub)',
              }}
            >
              <span style={{ fontWeight: 700, color: 'var(--cy-primary)' }}>
                {strings.governance.notifications.previewAppName}
              </span>
              <span>{strings.governance.notifications.previewNow}</span>
            </div>
            <div
              style={{
                fontWeight: 700,
                fontSize: '0.88rem',
                color: 'var(--cy-text)',
                overflowWrap: 'anywhere',
              }}
            >
              {title}
            </div>
            <p
              style={{
                fontSize: '0.79rem',
                color: 'var(--cy-sub)',
                lineHeight: 1.45,
                overflowWrap: 'anywhere',
              }}
            >
              {body}
            </p>
            <div style={{ marginBlockStart: '0.25rem' }}>
              <StatusBadge tone={tone}>
                {strings.governance.notifications.types[type]}
              </StatusBadge>
            </div>
          </div>
        </article>

        <div
          style={{
            background: 'var(--cy-elevated)',
            borderRadius: '12px',
            padding: '0.6rem 0.75rem',
            display: 'flex',
            flexDirection: 'column',
            gap: '0.35rem',
            fontSize: '0.74rem',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.35rem', color: 'var(--cy-sub)' }}>
            <Link2 size={12} aria-hidden="true" />
            <span>{strings.governance.notifications.previewRouteLabel}:</span>
          </div>
          <code className="cy-mono" dir="ltr" style={{ color: 'var(--cy-text)', overflowWrap: 'anywhere', textAlign: isAr ? 'right' : 'left' }}>
            {route}
          </code>
          <div dir="ltr" style={{ display: 'flex', flexWrap: 'wrap', gap: '0.3rem', marginBlockStart: '0.15rem', justifyContent: isAr ? 'flex-end' : 'flex-start' }}>
            {topics.map((topic) => (
              <StatusBadge key={topic} tone="muted">
                {topic}
              </StatusBadge>
            ))}
          </div>
        </div>
      </div>

      <p style={{ fontSize: '0.75rem', color: 'var(--cy-sub)', lineHeight: 1.45 }}>
        {strings.governance.notifications.privacyNotice}
      </p>
    </div>
  );
}
