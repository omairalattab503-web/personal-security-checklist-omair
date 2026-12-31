/// Normalizes Arabic & English text for forgiving instant search.
String normalizeSearch(String input) {
  var s = input.trim().toLowerCase();
  // Remove Arabic diacritics (harakat) and tatweel
  s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
  // Normalize common Arabic letter variants
  s = s
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  return s.replaceAll(RegExp(r'\s+'), ' ');
}

/// Centralized bilingual UI copy (Arabic default, English secondary).
class AppStrings {
  const AppStrings(this.isAr);

  final bool isAr;

  String t(String ar, String en) => isAr ? ar : en;

  // Navigation tabs
  String get tabHome => t('الرئيسية', 'Home');
  String get tabChecklists => t('قوائم الأمان', 'Checklists');
  String get tabArticles => t('المقالات', 'Articles');
  String get tabSettings => t('الإعدادات', 'Settings');

  // Home
  String get eyebrow => t('دليل الأمان الرقمي الشخصي', 'PERSONAL SECURITY CHECKLIST');
  String get heroTitleLine1 => t('أمانك الرقمي،', 'Digital security,');
  String get heroTitleLine2 => t('خطوة بخطوة.', 'step by step.');
  String heroSummary(int items, int sections) => isAr
      ? '$items توصية عملية في $sections قسمًا لحماية حساباتك وأجهزتك وخصوصيتك.'
      : '$items practical steps across $sections checklists to protect your accounts and devices.';
  String get startNow => t('ابدأ الآن', 'Get started');
  String get fullChecklist => t('القائمة الكاملة', 'Full checklist');
  String get overallProgress => t('تقدّمك العام', 'Overall progress');
  String completedOfTotal(int done, int total) =>
      isAr ? 'أنجزت $done من $total بندًا' : '$done of $total completed';
  String get progressDetails => t('تفاصيل التقدّم حسب القسم', 'Progress by section');
  String get nextStepTitle => t('خطوتك التالية المقترحة', 'Recommended next step');
  String get allDoneTitle => t('أحسنت! أتممت كل البنود النشطة', 'All active steps completed!');
  String get allDoneSubtitle => t(
        'يمكنك مراجعة البنود المتجاهلة أو قراءة الأدلة الإضافية لتعزيز أمانك.',
        'Review ignored items or explore the guides for deeper protection.',
      );
  String get openSection => t('افتح القسم', 'Open section');
  String get markDone => t('تحديد كمنجز', 'Mark done');
  String get sectionsHeading => t('أقسام الأمان', 'Security checklists');

  // Priorities
  String priorityLabel(String priority) {
    return switch (priority.toLowerCase()) {
      'essential' => t('أساسي', 'Essential'),
      'optional' => t('اختياري', 'Optional'),
      'advanced' => t('متقدم', 'Advanced'),
      _ => priority,
    };
  }

  // Checklists & Section Detail
  String get searchAllHint => t('ابحث في الأقسام أو الـ 258 توصية…', 'Search sections or all tips…');
  String get matchingSections => t('الأقسام المطابقة', 'Matching sections');
  String get matchingItems => t('التوصيات المطابقة', 'Matching recommendations');
  String get noResults => t('لم نجد نتائج مطابقة لبحثك.', 'No matching results found.');
  String get clearSearch => t('مسح البحث', 'Clear search');
  String get viewDetails => t('عرض التفاصيل الكاملة', 'View full details');
  String get ignoredTag => t('(متجاهل)', '(Ignored)');
  String doneCountShort(int done, int total) =>
      isAr ? '$done من $total' : '$done of $total done';
  String sectionStats(int done, int total, int percent, int ignored) => isAr
      ? 'أنجزت $done من $total ($percent٪) وتجاهلت $ignored'
      : '$done of $total ($percent%) complete · $ignored ignored';
  String get introTitle => t('مقدمة القسم', 'Section overview');
  String get englishIntroRef => t('المقدمة الإنجليزية والمراجع', 'English intro & references');
  String get englishRef => t('النص الإنجليزي والمراجع', 'English text & references');
  String get filterAll => t('الكل', 'All');
  String get filterRemaining => t('المتبقي', 'Remaining');
  String get filterCompleted => t('المكتمل', 'Completed');
  String get filterIgnored => t('المتجاهل', 'Ignored');
  String get sortDefault => t('الترتيب الافتراضي', 'Default order');
  String get sortStatus => t('حسب الحالة', 'By status');
  String get sortPriority => t('حسب الأولوية', 'By priority');
  String get sortAlpha => t('أبجديًا', 'Alphabetical');
  String get resetFilters => t('إعادة ضبط الفلاتر', 'Reset filters');
  String get ignore => t('تجاهل', 'Ignore');
  String get unignore => t('إلغاء التجاهل', 'Restore');
  String get bookmark => t('حفظ بالمفضّلة', 'Bookmark');
  String get bookmarked => t('محفوظ', 'Saved');
  String get usefulLinks => t('روابط وموارد مفيدة', 'Useful resources & tools');
  String get noFilteredItems => t(
        'لا توجد بنود مطابقة للفلاتر المختارة.',
        'No checklist items match the selected filters.',
      );

  // Articles
  String get articlesTitle => t('المقالات والأدلة', 'Articles & guides');
  String get articlesSubtitle => t(
        'أدلة عملية لفهم الخصوصية وحماية الحسابات والأجهزة.',
        'Practical guides to privacy, devices and personal security.',
      );
  String get savedOnly => t('المحفوظة', 'Saved');
  String get noSavedArticles => t('لم تحفظ أي مقال بعد.', 'No saved articles yet.');
  String get warningLabel => t('تنبيه', 'Warning');
  String get arabicSummaryNote => t('نسخة عربية مختصرة', 'Concise Arabic summary');
  String get fullEnglishArticle => t('المقال الكامل والمراجع بالإنجليزية', 'Full English article & references');

  // Settings
  String get settingsTitle => t('الإعدادات', 'Settings');
  String get language => t('اللغة', 'Language');
  String get theme => t('المظهر', 'Appearance');
  String get themeDark => t('فحمي داكن', 'Charcoal');
  String get themeLight => t('فاتح', 'Light');
  String get themeSystem => t('حسب النظام', 'System');
  String get privacyTitle => t('الخصوصية أولًا', 'Privacy first');
  String get privacyNote => t(
        'يُحفظ تقدّمك ومفضّلتك محليًا على هاتفك دون حساب أو تتبع أو إرسال بيانات لأي خادم.',
        'Your progress and bookmarks stay on this device with no account, tracking, or cloud upload.',
      );
  String get bookmarksTitle => t('المحفوظات (المفضّلة)', 'Bookmarks');
  String bookmarksCount(int n) => isAr ? '$n عنصر محفوظ' : '$n saved items';
  String get noBookmarks => t('لا توجد بنود أو مقالات محفوظة بعد.', 'No bookmarked items or articles yet.');
  String get backupRestoreTitle => t('نسخ احتياطي واستعادة التقدّم', 'Backup & restore progress');
  String get exportProgress => t('تصدير التقدّم (JSON)', 'Export progress (JSON)');
  String get importProgress => t('استعادة من نص (JSON)', 'Restore from JSON');
  String get copyJson => t('نسخ النص', 'Copy JSON');
  String get copied => t('تم النسخ إلى الحافظة', 'Copied to clipboard');
  String get pasteJsonHint => t('الصق هنا ملف النسخة الاحتياطية JSON', 'Paste backup JSON here');
  String get restoreConfirm => t('استعادة واستبدال', 'Restore & replace');
  String get invalidBackup => t('ملف النسخة الاحتياطية غير صالح.', 'Invalid backup JSON.');
  String get backupRestored => t('تمت استعادة تقدّمك بنجاح.', 'Your progress has been restored.');
  String get resetProgress => t('مسح التقدّم', 'Reset progress');
  String get resetConfirmTitle => t('مسح التقدّم بالكامل؟', 'Reset all progress?');
  String get resetConfirmBody => t(
        'سيتم مسح جميع البنود المكتملة والمتجاهلة. لا يمكن التراجع عن هذا الإجراء إلا من نسخة احتياطية.',
        'This clears all completed and ignored items. You can only recover them from a backup.',
      );
  String get cancel => t('إلغاء', 'Cancel');
  String get confirm => t('تأكيد', 'Confirm');
  String get aboutSection => t('عن المنصة', 'About');
  String get aboutPlatform => t('عن NEXARYX', 'About NEXARYX');
  String get aboutPlatformBody => t(
        'تجمع منصة NEXARYX خطوات الأمان الرقمي الشخصي في قوائم تفاعلية بالعربية والإنجليزية، من حماية حساباتك إلى تأمين أجهزتك وشبكتك. ابدأ بالبنود الأساسية وتجاهل ما لا ينطبق عليك ليُستبعد من حساب التقدّم.',
        'NEXARYX brings personal security guidance into interactive Arabic and English checklists, from protecting your accounts to securing your devices and network. Start with essential steps and ignore items that do not apply.',
      );
  String get meetDeveloper => t('عن المطوّر', 'Meet the developer');
  String get developerSubtitle => t('م. عمير العطاب — مهندس أمن سيبراني', 'Omair Alattab — Cybersecurity Engineer');
  String get creditsLicenses => t('الحقوق والتراخيص', 'Credits & licenses');
  String get versionLabel => t('الإصدار', 'Version');
  String get autoUpdateTitle => t('التحديث التلقائي عند الاتصال', 'Auto-update when online');
  String get autoUpdateSubtitle => t(
        'تنزيل أحدث التوصيات والإصدارات الموقّعة تلقائيًا فور اتصال الهاتف بالإنترنت',
        'Automatically fetch updated checklists and signed APKs when online',
      );
  String get checkUpdates => t('التحقق من التحديثات', 'Check for updates');
  String get checkUpdatesSubtitle => t(
        'فحص آخر إصدار موقّع ومحتوى القوائم الآن',
        'Check latest signed release and checklist content now',
      );
  String get checkingUpdates => t('جارٍ التحقق من التحديثات…', 'Checking for updates…');
  String get upToDate => t('أنت على أحدث إصدار', 'You are on the latest version');
  String get updateError => t('تعذّر التحقق من التحديث حاليًا', 'Could not check for updates right now');
  String updateAvailable(String v) => isAr ? 'يتوفر تحديث جديد: v$v' : 'New update available: v$v';
  String downloadingUpdate(int pct) =>
      isAr ? 'جارٍ تنزيل التحديث تلقائيًا ($pct٪)…' : 'Downloading update ($pct%)…';
  String get updateReady => t('التحديث جاهز للتثبيت المباشر', 'Update ready to install');
  String get installNow => t('تثبيت الآن', 'Install now');
  String get downloadAndInstall => t('تنزيل وتثبيت', 'Download & install');
  String get allowInstallTitle => t('اسمح بتثبيت التحديثات لهذا التطبيق', 'Allow updates from this app');
  String get allowInstallSubtitle => t(
        'إذن لمرة واحدة من إعدادات Android ليُثبّت التحديث فوق النسخة الحالية',
        'One-time Android permission so updates install in place',
      );
  String get allowPermissionBtn => t('تفعيل الإذن', 'Allow');
  String get contentSyncedSnack => t(
        'تم تحديث القوائم والمقالات تلقائيًا إلى أحدث نسخة',
        'Checklists & articles updated automatically',
      );
  String get openReleasesPage => t('فتح صفحة الإصدارات على GitHub', 'Open GitHub Releases page');
  String get openLinkFailed => t('تعذّر فتح الرابط على هذا الجهاز.', 'Could not open link on this device.');
  String get githubRepo => t('مستودع المشروع على GitHub', 'Project repository on GitHub');

  // Developer
  String get devEyebrow => t('عن مطوّر المنصة', 'MEET THE DEVELOPER');
  String get devName => t('م. عمير العطاب', 'Omair Alattab');
  String get devRole => t(
        'مهندس أمن سيبراني متخصص في اختبار الاختراق',
        'Cybersecurity engineer specializing in penetration testing',
      );
  String get devBio => t(
        'متخصص في اختبار الاختراق، وأطوّر مواقع الويب وتطبيقات الهاتف. جمعتُ هذين الاهتمامين في NEXARYX لأساعدك على اختيار أول خطوة لحماية حساباتك وأجهزتك، ومتابعة تقدّمك بالعربية والإنجليزية.',
        'I specialize in penetration testing and build websites and mobile apps. NEXARYX brings those interests together to help you choose a first step toward protecting your accounts and devices, then track your progress in Arabic or English.',
      );
  String get devGithub => t('حسابي على GitHub', 'My GitHub profile');
  String get devSpecialtyLabel => t('تخصصي وشغفي', 'My specialty and passion');
  String get devSpecialtyTitle => t('اختبار الاختراق', 'Penetration testing');
  String get devSpecialtyBody => t(
        'أكثر ما يشدّني في اختبار الاختراق هو كيف يمكن لتفصيل صغير في تصميم تطبيق أن يؤثر في أمانه. أحبّ أن أفهم سبب المشكلة، وأشرح أثرها بلغة واضحة، ثم أتحقّق من نجاح الإصلاح.',
        'What fascinates me about penetration testing is how one small design decision can affect the security of an entire app. I enjoy understanding why a problem occurs, explaining its impact in plain language and checking that the fix works.',
      );
  String get devExpertiseTitle => t('مجالات عملي', 'My expertise');

  // Theme Studio (youth-friendly skins)
  String get themeStudioTitle => t('اختر طابعك', 'Choose your vibe');
  String get themeStudioSubtitle => t(
        '4 تصاميم عصرية تناسب ذوقك — تتغيّر الألوان والتوهج بنعومة فورية',
        '4 modern designer skins with smooth animated color transitions',
      );
  String skinName(String skinId) => switch (skinId) {
        'auroraViolet' => t('أورورا بنفسجي', 'Aurora Violet'),
        'rosePearl' => t('روز بيرل', 'Rose Pearl'),
        'cyberEmerald' => t('زمردي رقمي', 'Cyber Emerald'),
        _ => t('ذهبي فاخر', 'Obsidian Gold'),
      };
  String skinTagline(String skinId) => switch (skinId) {
        'auroraViolet' => t('ليلي بلمسة لافندر ووردي', 'Midnight lavender & rose'),
        'rosePearl' => t('فاتح ناعم بلمسة روز جولد', 'Chic luminous rose-gold'),
        'cyberEmerald' => t('تقني هادئ بلمسة زمردية', 'Futuristic mint & cyan'),
        _ => t('فحمي كلاسيكي بلمسة ذهبية', 'Classic charcoal & gold'),
      };

  // Security Ranks & Celebration
  String securityRankLabel(int rankIndex) => switch (rankIndex) {
        4 => t('نخبة NEXARYX', 'NEXARYX Elite'),
        3 => t('خبير أمان', 'Vault Master'),
        2 => t('محترف حماية', 'Cyber Guardian'),
        1 => t('حارس مبتدئ', 'Shield Scout'),
        _ => t('بداية الرحلة', 'Starter'),
      };
  String get stepSecuredSnack => t('خطوة رائعة نحو أمانك ✨', 'Awesome! Step secured ✨');

  // Typography Studio (4 bundled offline font personalities)
  String get fontStudioTitle => t('خط التطبيق', 'Typography');
  String get fontStudioSubtitle => t(
        'اختر الخط المفضل لديك — معاينة فورية مدمجة تعمل دون إنترنت',
        'Pick your favorite Arabic & Latin font pairing (100% offline)',
      );
  String fontStyleName(String id) => switch (id) {
        'cairo' => t('كايرو', 'Cairo'),
        'tajawal' => t('تجوّل', 'Tajawal'),
        'editorial' => t('توقيع NEXARYX', 'NEXARYX Signature'),
        _ => t('أليكساندريا', 'Alexandria'),
      };
  String fontStyleSample(String id) => switch (id) {
        'cairo' => t('جريء وعصري جدًا', 'Bold & modern'),
        'tajawal' => t('ناعم ورشيق وأنيق', 'Soft & graceful'),
        'editorial' => t('تقني مطابق للموقع', 'Classic editorial'),
        _ => t('عناوين هندسية فخمة', 'Luxury geometric'),
      };
  String get fontPreviewPhrase => t('أمانك الرقمي', 'Your security');
}
