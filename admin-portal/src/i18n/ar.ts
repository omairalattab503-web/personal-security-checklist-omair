import type { PortalStrings } from './en';

export const ar: PortalStrings = {
  appName: 'CYBERELLE',
  adminLabel: 'إدارة',
  portalTitle: 'بوابة الإدارة',
  tagline: 'عالمها الرقمي. قوتها.',
  brandPanelHeading: 'مركز إدارة المحتوى والعمليات الأمنية',
  brandPanelBody:
    'إدارة المحتوى التوعوي ثنائي اللغة، والوسائط الموقّعة، والتنبيهات الأمنية، وصلاحيات الفريق لمنصة CYBERELLE عبر بنية Firebase وCloudinary.',
  brandHighlights: [
    'صلاحيات RBAC ثنائية الطبقة يتم التحقق منها على الخادم',
    'رفع Cloudinary موقّع وآمن دون كشف أي أسرار',
    'توافق كامل مع العربية (RTL) والإنجليزية (LTR)',
  ],

  // Common
  loading: 'جارٍ التحميل...',
  retry: 'إعادة المحاولة',
  refresh: 'تحديث',
  cancel: 'إلغاء',
  confirm: 'تأكيد',
  close: 'إغلاق',
  notificationsRegion: 'الإشعارات',
  staySignedIn: 'البقاء متصلاً',
  skipToContent: 'الانتقال إلى المحتوى الرئيسي',
  openMenu: 'فتح قائمة التنقل',
  closeMenu: 'إغلاق قائمة التنقل',
  toggleThemeLight: 'التبديل إلى الوضع الفاتح',
  toggleThemeDark: 'التبديل إلى الوضع الداكن',
  switchLanguage: 'التبديل إلى الإنجليزية',
  otherLangShort: 'EN',

  // Auth
  loginTitle: 'تسجيل الدخول إلى إدارة CYBERELLE',
  loginSubtitle: 'هذه البوابة مخصصة لفريق التحرير والإدارة المصرّح لهم فقط.',
  emailLabel: 'البريد الإلكتروني',
  emailPlaceholder: 'name@cyberelle.org',
  passwordLabel: 'كلمة المرور',
  passwordPlaceholder: 'أدخل كلمة المرور',
  showPassword: 'إظهار كلمة المرور',
  hidePassword: 'إخفاء كلمة المرور',
  signInBtn: 'تسجيل الدخول',
  signingInBtn: 'جارٍ التحقق من الصلاحيات...',
  forgotPassword: 'نسيت كلمة المرور؟',
  forgotPasswordTitle: 'استعادة كلمة المرور',
  forgotPasswordDesc: 'أدخل بريدك الإلكتروني الموثّق لإرسال رابط إعادة تعيين كلمة المرور.',
  sendResetLink: 'إرسال رابط الاستعادة',
  resetSentToast: 'إذا كان هذا البريد مسجلاً، فقد تم إرسال رابط استعادة كلمة المرور.',
  noPublicSignupNotice: 'لا يوجد تسجيل عام. تُنشأ حسابات الإدارة حصريًا عبر المدير الأعلى.',
  invalidCredentials: 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  networkAuthError: 'تعذّر الاتصال بخدمة المصادقة. تحقّق من الاتصال بالإنترنت.',
  signOutBtn: 'تسجيل الخروج',
  signOutConfirmTitle: 'تسجيل الخروج من بوابة الإدارة؟',
  signOutConfirmDesc: 'سيتم إنهاء جلسة الإدارة النشطة على هذا المتصفح.',

  // Idle / Session
  sessionWarning: 'ستنتهي جلستك قريبًا بسبب عدم النشاط.',
  sessionExpiredTitle: 'انتهت صلاحية الجلسة',
  sessionExpiredDesc: 'حمايةً لحسابك، تم تسجيل خروجك بعد فترة من الخمول. يرجى تسجيل الدخول مجددًا.',
  returnToLogin: 'العودة لتسجيل الدخول',

  // Unauthorized / Email Unverified
  emailUnverifiedTitle: 'تأكيد البريد الإلكتروني مطلوب',
  emailUnverifiedDesc:
    'يتطلب الوصول الإداري بريدًا إلكترونيًا موثّقًا. يرجى تأكيد بريدك ثم إعادة تسجيل الدخول.',
  unauthorizedTitle: 'وصول غير مصرّح به',
  unauthorizedDesc:
    'لا يمتلك هذا الحساب دورًا إداريًا نشطًا في CYBERELLE. تواصل مع المدير الأعلى إذا كنت تعتقد أن هذا خطأ.',
  forbiddenSectionTitle: 'صلاحيات غير كافية (403)',
  forbiddenSectionDesc: 'دورك الحالي لا يسمح بالوصول إلى هذا القسم.',
  backToDashboard: 'العودة للوحة الرئيسية',

  // Roles
  roleLabels: {
    editor: 'محرر',
    admin: 'مدير',
    super_admin: 'مدير أعلى',
  },

  // Navigation Groups & Items
  navGroups: {
    overview: 'نظرة عامة',
    content: 'المحتوى والوسائط',
    governance: 'الحوكمة والإعدادات',
  },
  nav: {
    dashboard: 'لوحة التحكم',
    posts: 'المنشورات',
    categories: 'التصنيفات',
    tags: 'الوسوم',
    media: 'مكتبة الوسائط',
    notifications: 'الإشعارات',
    usersRoles: 'المستخدمون والصلاحيات',
    activityLogs: 'سجل النشاط',
    settings: 'الإعدادات',
  },

  // Dashboard
  welcomeHeading: 'مرحبًا بعودتك',
  welcomeSub: 'إحصائيات Firestore المباشرة من المشروع cyberelle-security (me-central1).',
  sparkSafeBadge: 'بيئة Spark / Emulator آمنة',
  kpiUsers: 'المستخدمون المسجلون',
  kpiUsersRestricted: 'للمدير فأعلى فقط',
  kpiPublished: 'المنشورات المنشورة',
  kpiDrafts: 'المسودات',
  kpiInReview: 'قيد المراجعة',
  kpiScheduled: 'المنشورات المجدولة',
  kpiMedia: 'ملفات الوسائط',
  kpiTaxonomy: 'التصنيفات والوسوم',
  kpiCatsTagsSub: (cats: number, tags: number) => `${cats} تصنيف · ${tags} وسم`,

  pipelineTitle: 'توزيع دورة حياة المحتوى',
  pipelineSub: 'نسب حقيقية ومباشرة لحالات المنشورات داخل Firestore.',
  pipelineEmptyTitle: 'لا توجد منشورات بعد',
  pipelineEmptyDesc: 'ستتوفر أدوات إنشاء ونشر المحتوى في المرحلة M5.',

  cloudinaryTitle: 'استهلاك خطة Cloudinary المجانية',
  cloudinarySub: 'السحابة un4xuu8y · الإعداد cyberelle_media (موقّع)',
  cloudinaryCredits: (used: number, limit: number) => `${used.toFixed(1)} / ${limit} رصيد`,
  cloudinaryStorage: 'التخزين',
  cloudinaryBandwidth: 'النقل (Bandwidth)',
  cloudinaryTransforms: 'التحويلات',
  cloudinaryCached: 'مخزّن مؤقتًا (60 د)',
  cloudinaryLive: 'تحديث مباشر',
  cloudinaryAlertOk: 'سليم',
  cloudinaryAlertWarn: 'تنبيه',
  cloudinaryAlertCritical: 'حرج',
  cloudinaryUnavailable: 'تعذّر جلب مؤشرات استهلاك Cloudinary حاليًا.',

  recentPublishingTitle: 'أحدث المحتوى المنشور',
  recentPublishingSub: 'آخر المنشورات التوعوية الظاهرة للجمهور.',
  recentPublishingEmptyTitle: 'لا توجد منشورات منشورة بعد',
  recentPublishingEmptyDesc: 'ستظهر المنشورات هنا فور إطلاق محرر النشر في المرحلة M5.',

  recentActivityTitle: 'أحدث النشاط الإداري',
  recentActivitySub: 'سجل تدقيق غير قابل للتعديل من /admin_activity_logs.',
  recentActivityEmptyTitle: 'لا يوجد نشاط مسجل بعد',
  recentActivityEmptyDesc: 'تُوثَّق تغييرات الصلاحيات ورفع الوسائط والنشر تلقائيًا.',
  activityCols: {
    action: 'الإجراء',
    target: 'الهدف',
    summary: 'الملخص',
    role: 'الدور',
    time: 'الوقت',
  },
  loadStatsError: 'تعذّر تحميل إحصائيات اللوحة. تحقّق من الاتصال بالخادم.',
  adminOnlyNotice: 'إجمالي المستخدمين واستهلاك Cloudinary وسجل النشاط الكامل متاحة لدوري المدير والمدير الأعلى فقط.',

  // Placeholder pages (M5–M8)
  plannedFor: (m: string) => `مجدول في ${m}`,
  milestoneFoundationNote:
    'تم تجهيز هذا القسم كهيكل أساسي صادق ضمن المرحلة M4. ستُفعَّل جميع عملياته التفاعلية في مرحلته المخصصة دون تكرار منطق الخادم داخل المتصفح.',
  placeholders: {
    posts: {
      milestone: 'المرحلة M5',
      title: 'إدارة المنشورات ودورة النشر',
      desc: 'إنشاء منشورات عربية وإنجليزية بكتل محتوى منظّمة، مع معاينة هاتف حقيقية وجدولة النشر وإدارة حالات مسودة → قيد المراجعة → مجدول → منشور → مؤرشف.',
      highlights: ['كتل محتوى آمنة ضد XSS', 'معاينة هاتف حيّة بالعربية والإنجليزية', 'ضوابط صلاحيات للنشر والأرشفة'],
    },
    categories: {
      milestone: 'المرحلة M5',
      title: 'إدارة التصنيفات',
      desc: 'تعديل وإضافة التصنيفات الثنائية اللغة العشرة المعتمدة لـ CYBERELLE مع عدّادات محفوظة من الخادم.',
      highlights: ['10 تصنيفات معتمدة مجهزة', 'ربط الأيقونات والألوان الدلالية', 'ترتيب مرن وآمن'],
    },
    tags: {
      milestone: 'المرحلة M5',
      title: 'إدارة الوسوم',
      desc: 'إنشاء الوسوم وإعادة تسميتها وتعيينها للمنشورات دون كسر الروابط الثابتة.',
      highlights: ['فهرسة متعددة الوسوم', 'تسميات عربية وإنجليزية', 'منع تكرار المعرّفات'],
    },
    media: {
      milestone: 'المرحلة M6',
      title: 'مكتبة الوسائط وإدارة الفيديو',
      desc: 'رفع الصور والفيديو مباشرة إلى Cloudinary (un4xuu8y / cyberelle_media) عبر تذاكر M3 الموقّعة، مع معاينة البيانات الموثّقة والحذف الآمن.',
      highlights: ['رفع موقّع مع شريط تقدم', 'حذف ثنائي المرحلة بعد فحص المراجع', 'معاينات آمنة للوسائط الخاصة'],
    },
    notifications: {
      milestone: 'المرحلة M8',
      title: 'إشعارات الدفع (FCM)',
      desc: 'إعداد وإرسال تنبيهات محلية للمشتركين حسب اللغة والموضوع مع تأكيد صريح ومنع الإرسال المكرر.',
      highlights: ['مواضيع posts_ar / posts_en / security_alerts', 'حماية idempotency ضد التكرار', 'سجل الإرسال والروابط العميقة'],
    },
    usersRoles: {
      milestone: 'المرحلة M8',
      title: 'المستخدمون والصلاحيات (RBAC)',
      desc: 'واجهة المدير الأعلى لمنح أو سحب أدوار المحرر والمدير والمدير الأعلى عبر خدمات M2 الذرّية.',
      highlights: ['مزامنة claims مع /admin_roles', 'حماية آخر مدير أعلى نشط', 'إلغاء فوري لرموز الجلسة'],
    },
    activityLogs: {
      milestone: 'المرحلة M8',
      title: 'سجل النشاط غير القابل للتعديل',
      desc: 'بحث وتصفية سجلات التدقيق الإدارية مع حجب تلقائي لأي بيانات حساسة أو مفاتيح.',
      highlights: ['تصفية حسب المنفّذ والدور والإجراء', 'حقول diffKeys فقط دون أسرار', 'قراءة فقط من جهة العميل'],
    },
    settings: {
      milestone: 'المرحلة M8',
      title: 'إعدادات المنصة',
      desc: 'تحكم المدير الأعلى في حدود الرفع لـ Cloudinary ونسب التنبيه والحد الأقصى للمنشورات المميزة ولافتات الصيانة.',
      highlights: ['ضبط حدود الصور والفيديو', 'عتبة تنبيه الرصيد المجاني', 'إيقاف/تشغيل النشر العام'],
    },
  },
};
