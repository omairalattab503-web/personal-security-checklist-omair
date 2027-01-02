export const en = {
  appName: 'CYBERELLE',
  adminLabel: 'Admin',
  portalTitle: 'Admin Portal',
  tagline: 'Her Digital World. Her Power.',
  brandPanelHeading: 'Editorial & Security Operations Center',
  brandPanelBody:
    'Manage bilingual awareness content, signed media assets, security advisories, and role-based access for CYBERELLE — powered by Firebase & Cloudinary.',
  brandHighlights: [
    'Dual-layer RBAC enforced server-side',
    'Signed Cloudinary uploads (zero secret exposure)',
    'Arabic RTL & English LTR parity',
  ],

  // Common
  loading: 'Loading...',
  retry: 'Retry',
  refresh: 'Refresh',
  cancel: 'Cancel',
  confirm: 'Confirm',
  close: 'Close',
  notificationsRegion: 'Notifications',
  staySignedIn: 'Stay Signed In',
  skipToContent: 'Skip to main content',
  openMenu: 'Open navigation menu',
  closeMenu: 'Close navigation menu',
  toggleThemeLight: 'Switch to light mode',
  toggleThemeDark: 'Switch to dark mode',
  switchLanguage: 'Switch to Arabic',
  otherLangShort: 'عربي',

  // Auth
  loginTitle: 'Sign in to CYBERELLE Admin',
  loginSubtitle: 'Authorized editorial and administrative staff only.',
  emailLabel: 'Email address',
  emailPlaceholder: 'name@cyberelle.org',
  passwordLabel: 'Password',
  passwordPlaceholder: 'Enter your password',
  showPassword: 'Show password',
  hidePassword: 'Hide password',
  signInBtn: 'Sign In',
  signingInBtn: 'Verifying access...',
  forgotPassword: 'Forgot password?',
  forgotPasswordTitle: 'Reset Password',
  forgotPasswordDesc: 'Enter your verified staff email to receive a password reset link.',
  sendResetLink: 'Send Reset Link',
  resetSentToast: 'If this email is registered, a password reset link has been sent.',
  noPublicSignupNotice: 'No public registration. Accounts are provisioned strictly by the Super Admin.',
  invalidCredentials: 'Invalid email or password. Please try again.',
  networkAuthError: 'Unable to reach authentication service. Check your connection.',
  signOutBtn: 'Sign Out',
  signOutConfirmTitle: 'Sign out of Admin Portal?',
  signOutConfirmDesc: 'Your active editorial session will be ended on this browser.',

  // Idle / Session
  sessionWarning: 'Your session will expire soon due to inactivity.',
  sessionExpiredTitle: 'Session Expired',
  sessionExpiredDesc: 'For your security, you were signed out after inactivity. Please sign in again.',
  returnToLogin: 'Return to Sign In',

  // Unauthorized / Email Unverified
  emailUnverifiedTitle: 'Email Verification Required',
  emailUnverifiedDesc:
    'Administrative access requires a verified email address. Please verify your email and sign in again.',
  unauthorizedTitle: 'Access Restricted',
  unauthorizedDesc:
    'Your account does not hold an active administrative role on CYBERELLE. Contact the Super Admin if you believe this is an error.',
  forbiddenSectionTitle: 'Insufficient Permissions (403)',
  forbiddenSectionDesc: 'Your current role does not permit access to this section.',
  backToDashboard: 'Back to Dashboard',

  // Roles
  roleLabels: {
    editor: 'Editor',
    admin: 'Admin',
    super_admin: 'Super Admin',
  },

  // Navigation Groups & Items
  navGroups: {
    overview: 'Overview',
    content: 'Content & Media',
    governance: 'Governance',
  },
  nav: {
    dashboard: 'Dashboard',
    posts: 'Posts',
    categories: 'Categories',
    tags: 'Tags',
    media: 'Media Library',
    notifications: 'Notifications',
    usersRoles: 'Users & Permissions',
    activityLogs: 'Activity Logs',
    settings: 'Settings',
  },

  // Dashboard
  welcomeHeading: 'Welcome back',
  welcomeSub: 'Live Firestore aggregates from project cyberelle-security (me-central1).',
  sparkSafeBadge: 'Emulator / Spark Safe',
  kpiUsers: 'Registered Users',
  kpiUsersRestricted: 'Admin+ only',
  kpiPublished: 'Published Posts',
  kpiDrafts: 'Draft Posts',
  kpiInReview: 'in review',
  kpiScheduled: 'Scheduled Posts',
  kpiMedia: 'Media Assets',
  kpiTaxonomy: 'Categories & Tags',
  kpiCatsTagsSub: (cats: number, tags: number) => `${cats} categories · ${tags} tags`,

  pipelineTitle: 'Content Lifecycle Breakdown',
  pipelineSub: 'Live proportional distribution across Firestore post statuses.',
  pipelineEmptyTitle: 'No posts created yet',
  pipelineEmptyDesc: 'Post creation and lifecycle workflows unlock in Milestone M5.',

  cloudinaryTitle: 'Cloudinary Free Plan Usage',
  cloudinarySub: 'Cloud un4xuu8y · Preset cyberelle_media (Signed)',
  cloudinaryCredits: (used: number, limit: number) => `${used.toFixed(1)} / ${limit} credits`,
  cloudinaryStorage: 'Storage',
  cloudinaryBandwidth: 'Bandwidth',
  cloudinaryTransforms: 'Transformations',
  cloudinaryCached: 'Cached (60 min)',
  cloudinaryLive: 'Live refresh',
  cloudinaryAlertOk: 'Healthy',
  cloudinaryAlertWarn: 'Warning',
  cloudinaryAlertCritical: 'Critical',
  cloudinaryUnavailable: 'Cloudinary usage metrics are unavailable right now.',

  recentPublishingTitle: 'Recent Published Content',
  recentPublishingSub: 'Latest publicly visible awareness posts.',
  recentPublishingEmptyTitle: 'No published posts yet',
  recentPublishingEmptyDesc: 'Published posts will appear here as soon as M5 editorial publishing goes live.',

  recentActivityTitle: 'Recent Administrative Activity',
  recentActivitySub: 'Immutable audit trail from /admin_activity_logs.',
  recentActivityEmptyTitle: 'No activity recorded yet',
  recentActivityEmptyDesc: 'Role changes, media uploads, and publishing actions are logged automatically.',
  activityCols: {
    action: 'Action',
    target: 'Target',
    summary: 'Summary',
    role: 'Role',
    time: 'Time',
  },
  loadStatsError: 'Failed to load live dashboard metrics. Please verify backend connectivity.',
  adminOnlyNotice: 'User counts, Cloudinary usage, and full audit trails are visible to Admin and Super Admin roles only.',

  // Placeholder pages (M5–M8)
  plannedFor: (m: string) => `Scheduled for ${m}`,
  milestoneFoundationNote:
    'This section is intentionally scoped as a foundation view during M4. Full interactive workflows will ship in its dedicated milestone without duplicating backend business logic.',
  placeholders: {
    posts: {
      milestone: 'Milestone M5',
      title: 'Posts & Editorial Workflow',
      desc: 'Create bilingual AR/EN posts, edit structured content blocks with live mobile preview, schedule releases, and manage draft → in_review → scheduled → published → archived transitions.',
      highlights: ['Structured XSS-safe content blocks', 'Realistic AR/EN mobile preview', 'Role-gated publish & archive actions'],
    },
    categories: {
      milestone: 'Milestone M5',
      title: 'Categories Management',
      desc: 'Manage the 10 approved CYBERELLE bilingual categories and extend taxonomy safely with server-maintained post counts.',
      highlights: ['10 pre-seeded bilingual categories', 'Icon & semantic token mapping', 'Safe sort order controls'],
    },
    tags: {
      milestone: 'Milestone M5',
      title: 'Tags Management',
      desc: 'Create, rename, filter, and assign bilingual tags across awareness posts without breaking existing slugs.',
      highlights: ['Multi-tag post indexing', 'Arabic & English labels', 'Duplicate slug prevention'],
    },
    media: {
      milestone: 'Milestone M6',
      title: 'Media Library & Video Management',
      desc: 'Upload images and videos directly to Cloudinary (un4xuu8y / cyberelle_media) using M3 signed upload tickets, inspect verified metadata, and safely delete unreferenced assets.',
      highlights: ['Signed ticket upload with progress', 'Reference-checked two-phase deletion', 'Private authenticated asset previews'],
    },
    notifications: {
      milestone: 'Milestone M8',
      title: 'Push Notifications',
      desc: 'Compose and dispatch localized FCM alerts to opt-in topic subscribers with explicit confirmation and idempotency deduplication.',
      highlights: ['posts_ar / posts_en / security_alerts topics', 'Duplicate-send idempotency protection', 'Delivery history & deep links'],
    },
    usersRoles: {
      milestone: 'Milestone M8',
      title: 'Users & Permissions (RBAC)',
      desc: 'Super Admin governance console to grant or revoke editor, admin, and super_admin roles using the M2 transactional backend.',
      highlights: ['Dual-layer claims + /admin_roles sync', 'Last active super_admin safeguard', 'Instant refresh-token revocation'],
    },
    activityLogs: {
      milestone: 'Milestone M8',
      title: 'Immutable Activity Logs',
      desc: 'Search and filter append-only administrative audit logs with automatic sensitive-data redaction.',
      highlights: ['Actor, role, action & target filters', 'Diff-key metadata (zero secrets)', 'Strict read-only client guarantee'],
    },
    settings: {
      milestone: 'Milestone M8',
      title: 'Platform Settings',
      desc: 'Super Admin configuration for Cloudinary upload caps, warning thresholds, featured post limits, and maintenance banners.',
      highlights: ['Image & video cap controls', 'Free-plan credit alert threshold', 'Public publishing toggle'],
    },
  },
};

export type PortalStrings = typeof en;
