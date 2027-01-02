import { useId } from 'react';

interface CyberelleLogoProps {
  size?: number;
  showWordmark?: boolean;
  showAdminPill?: boolean;
  adminLabel?: string;
}

/**
 * Exact scalable SVG port of CYBERELLE's official Shield + Concentric Fingerprint
 * + 4-Point Sparkle mark from `mobile/lib/core/widgets/nexaryx_logo.dart`,
 * locked to the immutable 5-stop signature brand gradient.
 */
export function CyberelleLogo({
  size = 34,
  showWordmark = true,
  showAdminPill = true,
  adminLabel = 'Admin',
}: CyberelleLogoProps) {
  const gradId = useId();
  const fillGradId = useId();

  return (
    <span
      dir="ltr"
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: '0.6rem',
        userSelect: 'none',
      }}
    >
      <svg
        width={size}
        height={size}
        viewBox="0 0 100 100"
        fill="none"
        aria-hidden="true"
        style={{ flexShrink: 0 }}
      >
        <defs>
          <linearGradient id={gradId} x1="12%" y1="90%" x2="88%" y2="10%">
            <stop offset="0%" stopColor="#FEDA75" />
            <stop offset="25%" stopColor="#FA7E1E" />
            <stop offset="52%" stopColor="#D62976" />
            <stop offset="76%" stopColor="#962FBF" />
            <stop offset="100%" stopColor="#4F5BD5" />
          </linearGradient>
          <linearGradient id={fillGradId} x1="12%" y1="90%" x2="88%" y2="10%">
            <stop offset="0%" stopColor="#FEDA75" stopOpacity="0.2" />
            <stop offset="52%" stopColor="#D62976" stopOpacity="0.22" />
            <stop offset="100%" stopColor="#4F5BD5" stopOpacity="0.22" />
          </linearGradient>
        </defs>
        {/* Rounded Cybersecurity Shield */}
        <path
          d="M50 8 C64 14 77 16 84 18 Q88 19 88 24 C88 56 74 78 52 91 Q50 92.5 48 91 C26 78 12 56 12 24 Q12 19 16 18 C23 16 36 14 50 8 Z"
          fill={`url(#${fillGradId})`}
          stroke={`url(#${gradId})`}
          strokeWidth="7.2"
          strokeLinejoin="round"
        />
        {/* Concentric Digital Fingerprint Arcs */}
        <path
          d="M29.6 57.2 A21 21 0 1 1 70.4 47"
          stroke={`url(#${gradId})`}
          strokeWidth="5.2"
          strokeLinecap="round"
        />
        <path
          d="M39.2 60.9 A14 14 0 1 1 63.7 48.9"
          stroke={`url(#${gradId})`}
          strokeWidth="5.2"
          strokeLinecap="round"
        />
        <path
          d="M46.8 58.2 A7 7 0 1 1 56.8 50.8"
          stroke={`url(#${gradId})`}
          strokeWidth="5.2"
          strokeLinecap="round"
        />
        <circle cx="50" cy="52" r="2.8" fill="#D62976" />
        {/* Four-Point Sparkle Crest */}
        <path
          d="M84 4 Q85.8 14.2 96 16 Q85.8 17.8 84 28 Q82.2 17.8 72 16 Q82.2 14.2 84 4 Z"
          fill="#FEDA75"
        />
      </svg>

      {showWordmark && (
        <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.45rem' }}>
          <span
            style={{
              fontFamily: "'Inter', system-ui, sans-serif",
              fontWeight: 800,
              fontSize: `${Math.max(14, size * 0.5)}px`,
              letterSpacing: '0.14em',
              color: 'var(--cy-text)',
              lineHeight: 1,
            }}
          >
            CYBERELLE
          </span>
          {showAdminPill && (
            <span
              className="cy-badge cy-badge-brand"
              style={{
                fontSize: '0.68rem',
                paddingInline: '0.5rem',
                paddingBlock: '0.15rem',
                textTransform: 'uppercase',
                letterSpacing: '0.05em',
              }}
            >
              {adminLabel}
            </span>
          )}
        </span>
      )}
    </span>
  );
}
