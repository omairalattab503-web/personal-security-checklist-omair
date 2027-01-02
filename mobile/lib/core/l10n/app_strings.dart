import '../theme/cyberelle_theme_models.dart';
import '../theme/cyberelle_theme_registry.dart';

/// Normalizes Arabic & English text for forgiving instant search.
String normalizeSearch(String input) {
  var s = input.trim().toLowerCase();
  s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
  s = s
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  return s.replaceAll(RegExp(r'\s+'), ' ');
}

/// Centralized bilingual UI copy with a warm, empowering, intelligent feminine tone.
class AppStrings {
  const AppStrings(this.isAr);

  final bool isAr;

  String t(String ar, String en) => isAr ? ar : en;

  // Navigation tabs (Phase 01 unified 5-tab architecture)
  String get tabHome => t('الرئيسية', 'Home');
  String get tabLearning => t('تعلّمي', 'Learning');
  String get tabBasirah => t('بصيرة AI', 'BASIRAH');
  String get tabProtection => t('الحماية', 'Protection');
  String get tabChecklists => t('المكتبة', 'Library');
  String get tabStories => t('قصص', 'Stories');
  String get tabArticles => t('الأدلة', 'Guides');
  String get tabSettings => t('حسابي', 'Profile');

  // Unified Learning Hub (TAB 02)
  String get learningHubSubtitle => t(
        'مكتبة التوعية والقصص الواقعية والأدلة العملية في مكان واحد',
        'Lessons, real-world stories, and practical guides in one place',
      );
  String get continueLearningTitle => t('تابعي رحلة التعلّم', 'Continue learning');
  String get continueLearningSubtitle => t(
        'افتحي مكتبة الدروس والقصص الواقعية لتعزيز وعيكِ الرقمي',
        'Open the lessons library and real-world stories to build your awareness',
      );
  String get featuredStoryTitle => t('قصة واقعية مميزة', 'Featured real-world story');

  // Central Protection Center (TAB 04)
  String get protectionTitle => t('مركز الحماية', 'Protection Center');
  String get protectionSubtitle => t(
        'أدواتكِ العملية لقياس وعيكِ وتأمين حساباتكِ وهاتفكِ بخطوات واضحة.',
        'Your practical hub to track awareness and secure your accounts & devices.',
      );
  String get protectionHomeShortcutSubtitle => t(
        'مؤشر الوعي، تأمين الحسابات، تحليل الرسائل، وقفل البصمة',
        'Awareness score, account security, message review & biometric lock',
      );
  String get protectionIndicatorTitle => t('مؤشر الوعي الرقمي الشخصي', 'Personal Awareness Indicator');
  String get protectionActiveToolsTitle => t('أدوات الحماية المتاحة الآن', 'Active protection tools');
  String get protectionChecklistTitle => t('قائمة الأمان الرقمي الشخصية', 'Personal Digital Safety Checklist');
  String get protectionChecklistSubtitle => t(
        'راجعي وطبّقي خطوات الأمان الموصى بها خطوة بخطوة',
        'Review and apply recommended safety steps one by one',
      );
  String get protectionDeviceAccountsTitle => t('حماية الهاتف والحسابات', 'Smartphone & Account Protection');
  String get protectionDeviceAccountsSubtitle => t(
        'اختصارات سريعة لأهم تصنيفات حماية أجهزتكِ وحساباتكِ',
        'Quick shortcuts to your key device and account security categories',
      );
  String get protectionMsgAnalysisTitle => t('تحليل الرسائل المشبوهة', 'Suspicious Message Analysis');
  String get protectionMsgAnalysisSubtitle => t(
        'حلّلي نص أي رسالة مشبوهة تعليمياً مع بصيرة AI دون فتح الروابط',
        'Review pasted message text educationally with BASIRAH AI without opening links',
      );
  String get protectionGuidanceTitle => t('إرشادات الأمان السيبراني', 'Security Guidance');
  String get protectionGuidanceSubtitle => t(
        'تصفحي الأدلة العملية والقصص الواقعية لتفادي المخاطر',
        'Browse practical guides and real-world stories to avoid threats',
      );
  String get protectionBiometricActive => t('مفعّل', 'Active');
  String get protectionBiometricInactive => t('غير مفعّل', 'Off');
  String get protectionComingSoonTitle => t('ميزات قيد الإعداد للمراحل القادمة', 'Scheduled for future phases');
  String get protectionComingSoonBadge => t('قريباً', 'Coming soon');
  String get protectionSosTitle => t('الطوارئ السيبرانية (Cyber SOS)', 'Cyber SOS');
  String get protectionSosSubtitle => t(
        'خطة استجابة فورية موجّهة عند الاشتباه باختراق — قريباً في المرحلة القادمة',
        'Guided rapid response workflow for suspected compromise — coming in next phase',
      );
  String get protectionLinkCheckTitle => t('فحص أمان الروابط', 'Link Safety Analysis');
  String get protectionLinkCheckSubtitle => t(
        'أداة فحص متقدمة للروابط المشبوهة — قريباً في المرحلة القادمة',
        'Advanced suspicious link inspection — coming in next phase',
      );
  String get protectionHonestyNote => t(
        'شفافية وأمان: لا ينفّذ التطبيق أي فحص وهمي لجهازكِ ولا يصدر تنبيهات مصطنعة. كل المؤشرات المعروضة تستند إلى تقدّمكِ الفعلي فقط.',
        'Transparency note: This app never runs fake device scans or fabricates security alerts. Every metric shown reflects your actual progress only.',
      );
  String get protectionComingSoonSnack => t(
        'هذه الميزة مجدولة للمرحلة القادمة ولن تُفعّل قبل جاهزيتها الكاملة.',
        'This capability is scheduled for a future phase and stays disabled until ready.',
      );

  // Real-World Cybersecurity Stories
  String get storiesSectionTitle => t('قصص اختراق من الواقع', 'Real-World Stories');
  String get storiesSectionSubtitle => t('Real-World Cybersecurity Stories', 'Real-World Cybersecurity Stories');
  String get storiesSectionIntro => t(
        'وراء كل اختراق قصة، ووراء كل قصة درس أمني. اكتشفي كيف تحدث الهجمات الحقيقية وتعلمي كيف تحمين نفسك في العالم الرقمي.',
        'Behind every breach is a story, and behind every story is a lesson. Explore how real incidents happen and learn how to stay safe online.',
      );
  String get storiesSearchHint => t('ابحثي في القصص والحوادث…', 'Search stories & incidents…');
  String get storiesFeaturedLabel => t('قصة مميزة', 'Featured story');
  String get storiesReadBadge => t('مقروءة', 'Read');
  String get storiesUnreadBadge => t('جديدة', 'New');
  String storiesProgressLabel(int read, int total) =>
      isAr ? 'قرأتِ $read من $total قصص' : '$read of $total stories read';
  String get storiesHomeCta => t('استكشفي القصص الواقعية', 'Explore real-world stories');
  String get storiesCategorySocial => t('الهندسة الاجتماعية والوعي البشري', 'Social Engineering');
  String get storiesCategoryAi => t('هجمات الذكاء الاصطناعي والتزييف العميق', 'AI & Deepfakes');
  String get storiesCategoryBreaches => t('اختراقات أمنية واقعية', 'Security Breaches');
  String get storyStatusBreach => t('اختراق فعلي', 'Confirmed Breach');
  String get storyStatusFraud => t('احتيال مالي', 'Financial Fraud');
  String get storyStatusThwarted => t('محاولة أُحبطت', 'Thwarted Attempt');
  String get storyAiBadge => t('تهديد مدعوم بالذكاء الاصطناعي', 'AI-Powered Threat');
  String get storyQuizTitle => t('اختبري وعيك الأمني', 'Test your awareness');
  String get storyQuizRetry => t('إعادة الاختبار', 'Retry quiz');
  String storyQuizScore(int score, int total) =>
      isAr ? 'نتيجتكِ: $score من $total' : 'Your score: $score of $total';
  String get storyWhatWouldYouDo => t('ماذا ستفعلين لو واجهتِ موقفاً مشابهاً؟', 'What would you do in a similar situation?');
  String get storyRelatedTitle => t('قصص أخرى قد تهمّكِ', 'Related stories');
  String get storySourcesTitle => t('المصادر والمراجع الموثوقة', 'Verified sources & references');
  String get storyNoResults => t('لا توجد قصص مطابقة لبحثكِ أو الفلتر المختار.', 'No stories match your search or filter.');

  // Cyber Guardian Biometric Experience
  String get cgBadge => t('CYBER GUARDIAN', 'CYBER GUARDIAN');
  String get cgWelcomeTitle => t('أهلاً بعودتك!', 'Welcome back!');
  String cgWelcomeWithName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return cgWelcomeTitle;
    return isAr ? 'أهلاً بعودتك، $trimmed!' : 'Welcome back, $trimmed!';
  }

  String get cgWelcomeSubtitle => t('مساحتك الرقمية الآمنة بانتظارك.', 'Your safe digital space is waiting for you.');
  String get cgInstructionFingerprint => t('ضعي إصبعك للتحقق من هويتك', 'Place your finger to verify your identity');
  String get cgInstructionFace => t('استخدمي بصمة الوجه للتحقق من هويتك', 'Use Face ID to verify your identity');
  String get cgScanningLabel => t('جارٍ التحقق عبر نظام الجهاز…', 'Verifying with device biometrics…');
  String get brandName => 'CYBERELLE';
  String get brandEnglishTagline => 'Her Digital World. Her Power.';
  String get brandArabicTagline => 'عالمك الرقمي أكثر أماناً، ووعيك هو قوتك.';

  String get cgAuthReason => t(
        'تحققي من هويتك لفتح مساحة CYBERELLE الآمنة',
        'Verify your identity to unlock CYBERELLE',
      );
  String get cgSuccessTitle => t('تم التحقق من هويتك بنجاح', 'Identity verified successfully');
  String get cgSuccessSubtitle => t('أهلاً بعودتك إلى عالمك الرقمي الآمن.', 'Welcome back to your safe digital world.');
  String get cgFailedTitle => t('لم يكتمل التحقق من البصمة', 'Biometric verification did not complete');
  String get cgFailedBody => t('يمكنكِ المحاولة مجدداً لفتح التطبيق بأمان.', 'Please try again to unlock the app securely.');
  String get cgRetryBtn => t('المحاولة مجدداً', 'Try again');
  String get cgLockedOutTitle => t('تم إيقاف البصمة مؤقتاً', 'Biometrics temporarily locked');
  String get cgLockedOutBody => t(
        'تجاوزتِ عدد المحاولات المسموح به في النظام. انتظري قليلاً ثم حاولي مرة أخرى.',
        'Too many attempts. Please wait a moment and try again.',
      );
  String get cgPermLockedTitle => t('البصمة مقفلة من نظام التشغيل', 'Biometrics locked by OS');
  String get cgPermLockedBody => t(
        'افتحي قفل جهازك أولاً عبر إعدادات النظام لإعادة تفعيل التحقق الحيوي.',
        'Unlock your device via system settings to re-enable biometric authentication.',
      );
  String get cgUnavailableTitle => t('التحقق الحيوي غير متاح', 'Biometrics unavailable');
  String get cgUnavailableBody => t(
        'هذا الجهاز لا يدعم التحقق بالبصمة أو أن الميزة غير مهيأة حالياً. لن تُفقد أي من بياناتك.',
        'This device does not support biometrics or it is unavailable. None of your data will be lost.',
      );
  String get cgNotEnrolledTitle => t('لا توجد بصمة مسجلة', 'No biometrics enrolled');
  String get cgNotEnrolledBody => t(
        'أضيفي بصمة إصبع أو وجه في إعدادات جهازك أولاً، أو تابعي مع تعطيل القفل.',
        'Enroll a fingerprint or face in device settings, or continue with lock disabled.',
      );
  String get cgDisableAndContinue => t('المتابعة مع تعطيل القفل', 'Continue with lock disabled');
  String get cgSettingsTitle => t('قفل CYBER GUARDIAN الحيوي', 'CYBER GUARDIAN Biometric Lock');
  String get cgSettingsSubtitle => t(
        'حماية محلية ببصمة الإصبع أو الوجه فقط دون حفظ أي بيانات حيوية',
        'Local biometric-only access gate — no biometric data is ever stored',
      );
  String get cgConsentTitle => t('تفعيل CYBER GUARDIAN؟', 'Enable CYBER GUARDIAN?');
  String get cgConsentBody => t(
        'سيستخدم التطبيق بصمة الإصبع أو الوجه عبر نظام جهازك فقط لقفل الوصول المحلي. لا يجمع التطبيق أو يخزن أي صور أو قوالب للبصمة.',
        'The app will use your device OS biometric prompt only to lock local access. No fingerprint images or templates are ever collected or stored.',
      );
  String get cgConsentConfirm => t('موافقة وتفعيل', 'Agree & enable');
  String get cgEnabledSnack => t('تم تفعيل قفل CYBER GUARDIAN بنجاح', 'CYBER GUARDIAN lock enabled');
  String get cgDisabledSnack => t('تم تعطيل قفل CYBER GUARDIAN', 'CYBER GUARDIAN lock disabled');

  // Digital Security Pulse Card
  String get pulseTitle => t('نبضك الأمني اليوم', 'Your Security Pulse Today');
  String get pulseSubtitle => t('خطوة جديدة نحو وعي رقمي أقوى.', 'A new step toward stronger digital awareness.');
  String get pulseAwarenessIndex => t('مؤشر الوعي الرقمي', 'Awareness index');
  String get pulseAchievements => t('إنجازاتك التعليمية', 'Learning achievements');
  String get pulseDailyChallenge => t('التحدي الأمني اليومي', 'Daily security challenge');
  String pulseLessonsCount(int done, int total) =>
      isAr ? '$done من $total درس مكتمل' : '$done of $total lessons completed';

  // Splash & Onboarding
  String get splashTagline => t(
        'عالمك الرقمي أكثر أماناً، ووعيك هو قوتك.',
        'Her Digital World. Her Power.',
      );
  String get skip => t('تخطي', 'Skip');
  String get next => t('التالي', 'Next');
  String get startJourney => t('ابدئي رحلتك الآن', 'Start your journey');

  List<(String, String)> get onboardingSlides => isAr
      ? const [
          (
            'احمي هويتك الرقمية',
            'عالمك الرقمي يستحق الحماية. تعلّمي كيف تؤمّنين حساباتك وصورك وخصوصيتك بثقة وأناقة.',
          ),
          (
            'اكتشفي التهديدات بذكاء',
            'كوني أذكى من محاولات الاحتيال والتصيّد الإلكتروني وتعرّفي على علامات الخطر قبل وقوعها.',
          ),
          (
            'تعلّمي بخطوات بسيطة',
            'خطوة صغيرة نحو أمان أكبر. أكثر من 250 درسًا وتوصية عملية مقسّمة بوضوح وسهولة.',
          ),
          (
            'كوني واثقة وآمنة',
            'معرفتك هي خط دفاعك الأول. تابعي تقدّمك واحصلي على شارات إنجاز تُحفظ محليًا على هاتفك.',
          ),
        ]
      : const [
          (
            'Protect your digital identity',
            'Your digital world deserves protection. Learn how to secure your accounts, photos, and privacy with confidence.',
          ),
          (
            'Spot threats smartly',
            'Stay smarter than phishing and online scams by recognizing warning signs before they happen.',
          ),
          (
            'Learn in simple steps',
            'A small step toward greater safety. Over 250 clear, practical lessons organized for effortless learning.',
          ),
          (
            'Feel confident & safe',
            'Your knowledge is your first line of defense. Track progress and unlock achievements saved privately on your device.',
          ),
        ];

  // Home Dashboard
  String get eyebrow => t('عالمك الرقمي يستحق الحماية', 'YOUR DIGITAL SAFETY COMPANION');
  String welcomeGreeting(String name) {
    if (name.trim().isNotEmpty) {
      return isAr ? 'أهلًا بكِ، ${name.trim()}' : 'Welcome back, ${name.trim()}';
    }
    return isAr ? 'أهلًا بكِ في مساحتك الآمنة' : 'Welcome to your safe space';
  }

  String get heroTitleLine1 => t('معرفتك هي', 'Your knowledge is');
  String get heroTitleLine2 => t('خط دفاعك الأول.', 'your first defense.');
  String heroSummary(int items, int sections) => isAr
      ? '$items توصية ودرسًا عمليًا في $sections تصنيفًا لحماية خصوصيتك بثقة.'
      : '$items practical lessons across $sections categories to protect your privacy with confidence.';
  String get startNow => t('ابدئي الآن', 'Get started');
  String get fullChecklist => t('استكشفي المكتبة', 'Explore library');
  String get overallProgress => t('تقدّمكِ في الأمان الرقمي', 'Your safety progress');
  String completedOfTotal(int done, int total) =>
      isAr ? 'أنجزتِ $done من $total خطوة' : '$done of $total completed';
  String get progressDetails => t('تفاصيل التقدّم حسب التصنيف', 'Progress by category');
  String get dailyTipTitle => t('نصيحة اليوم لكِ', 'Daily awareness tip');
  String get readLesson => t('اقرئي الدرس', 'Read lesson');
  String get nextStepTitle => t('تحدّي اليوم السريع', 'Daily learning challenge');
  String get allDoneTitle => t('رائعة! أتممتِ كل الخطوات النشطة', 'Amazing! All active steps completed');
  String get allDoneSubtitle => t(
        'يمكنكِ مراجعة الخطوات المتجاهلة أو قراءة الأدلة الإضافية لتعزيز وعيكِ.',
        'Review ignored items or explore the guides for deeper mastery.',
      );
  String get openSection => t('التفاصيل', 'Details');
  String get markDone => t('أنجزتها', 'Done');
  String get recentlyViewedTitle => t('تابعي من حيث توقفتِ', 'Recently viewed');
  String get featuredGuidesTitle => t('أدلة مختارة لكِ', 'Featured guides');
  String get sectionsHeading => t('تصنيفات الأمان', 'Security categories');

  // Priorities
  String priorityLabel(String priority) {
    return switch (priority.toLowerCase()) {
      'essential' => t('أساسي', 'Essential'),
      'optional' => t('اختياري', 'Optional'),
      'advanced' => t('متقدم', 'Advanced'),
      _ => priority,
    };
  }

  // Library & Lesson Details
  String get viewModeLessons => t('كل الدروس', 'All lessons');
  String get viewModeCategories => t('التصنيفات', 'Categories');
  String get searchAllHint => t('ابحثي في أكثر من 250 درسًا وتصنيفًا…', 'Search 250+ lessons & categories…');
  String get matchingSections => t('التصنيفات المطابقة', 'Matching categories');
  String get matchingItems => t('الدروس المطابقة', 'Matching lessons');
  String get noResults => t('لم نجد نتائج مطابقة لبحثكِ.', 'No matching results found.');
  String get clearSearch => t('مسح البحث', 'Clear search');
  String get viewDetails => t('عرض كل الدروس', 'View all lessons');
  String get ignoredTag => t('(متجاهل)', '(Ignored)');
  String doneCountShort(int done, int total) => isAr ? '$done من $total' : '$done of $total';
  String sectionStats(int done, int total, int percent, int ignored) => isAr
      ? 'أنجزتِ $done من $total ($percent٪) · متجاهل $ignored'
      : '$done of $total ($percent%) complete · $ignored ignored';
  String get introTitle => t('نظرة عامة على التصنيف', 'Category overview');
  String get englishIntroRef => t('المقدمة الإنجليزية والمراجع', 'English intro & references');
  String get englishRef => t('النص الإنجليزي والمراجع', 'English text & references');
  String get filterAll => t('الكل', 'All');
  String get filterUnread => t('غير مقروء', 'Unread');
  String get filterRemaining => t('المتبقي', 'Remaining');
  String get filterCompleted => t('المكتمل', 'Completed');
  String get filterIgnored => t('المتجاهل', 'Ignored');
  String get filterSaved => t('المحفوظة', 'Saved');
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
        'لا توجد دروس مطابقة للفلاتر المختارة.',
        'No lessons match the selected filters.',
      );
  String readingTimeMin(int min) => isAr ? '$min دقيقة قراءة' : '$min min read';
  String get safetyRecommendation => t('توصية عملية لحمايتكِ', 'Practical safety action');
  String get viewedLabel => t('مقروء', 'Viewed');
  String get newLessonLabel => t('جديد', 'New');
  String get relatedLessons => t('دروس ذات صلة', 'Related lessons');
  String get markStepCompleted => t('تمّت الخطوة — أحسنتِ', 'Mark step completed');
  String get stepAlreadyCompleted => t('مكتملة بنجاح', 'Completed');

  // Guides & Articles
  String get articlesTitle => t('الأدلة والمقالات', 'Guides & articles');
  String get articlesSubtitle => t(
        'مقالات واضحة وممتعة تساعدكِ على فهم الخصوصية وحماية عالمكِ الرقمي.',
        'Clear, friendly guides to privacy, devices, and digital safety.',
      );
  String get savedOnly => t('المحفوظة', 'Saved');
  String get noSavedArticles => t('لم تحفظي أي دليل بعد.', 'No saved guides yet.');
  String get warningLabel => t('تنبيه مهم', 'Important note');
  String get arabicSummaryNote => t('نسخة عربية مختصرة', 'Concise Arabic summary');
  String get fullEnglishArticle => t('المقال الكامل والمراجع بالإنجليزية', 'Full English article & references');

  // Profile & Settings
  String get settingsTitle => t('حسابي والإعدادات', 'Profile & Settings');
  String get editNameTitle => t('تعديل الاسم الترحيبي', 'Edit display name');
  String get editNameHint => t('اكتبي اسمكِ أو لقبكِ المفضل', 'Enter your preferred name');
  String get defaultProfileName => t('بطلة الأمان الرقمي', 'Digital Safety Hero');
  String get save => t('حفظ', 'Save');
  String get statCompleted => t('منجزة', 'Completed');
  String get statViewed => t('مقروءة', 'Viewed');
  String get statSaved => t('محفوظة', 'Saved');
  String get achievementsTitle => t('شارات الإنجاز', 'Achievements');
  String achievementTitle(String id) => switch (id) {
        'first_step' => t('أول خطوة', 'First Step'),
        'mindful_reader' => t('قارئة واعية', 'Mindful Reader'),
        'password_guardian' => t('حارسة المفاتيح', 'Key Guardian'),
        'rising_star' => t('نجمة صاعدة', 'Rising Star'),
        'cyber_elite' => t('نخبة الأمان', 'Cyber Elite'),
        _ => id,
      };
  String get replayOnboarding => t('إعادة عرض الجولة التعريفية', 'Replay intro tour');
  String get language => t('اللغة', 'Language');
  String get theme => t('المظهر', 'Appearance');
  String get privacyTitle => t('خصوصيتكِ أولًا', 'Your privacy first');
  String get privacyNote => t(
        'يُحفظ تقدّمكِ ومحفوظاتكِ محليًا على هاتفكِ دون حساب أو تتبع أو إرسال بيانات لأي خادم.',
        'Your progress and bookmarks stay on this device with no account, tracking, or cloud upload.',
      );
  String get bookmarksTitle => t('المحفوظات (المفضّلة)', 'Bookmarks');
  String bookmarksCount(int n) => isAr ? '$n عنصر محفوظ' : '$n saved items';
  String get noBookmarks => t('لا توجد دروس أو أدلة محفوظة بعد.', 'No bookmarked lessons or guides yet.');
  String get backupRestoreTitle => t('نسخ احتياطي واستعادة التقدّم', 'Backup & restore progress');
  String get exportProgress => t('تصدير التقدّم (JSON)', 'Export progress (JSON)');
  String get importProgress => t('استعادة من نص (JSON)', 'Restore from JSON');
  String get copyJson => t('نسخ النص', 'Copy JSON');
  String get copied => t('تم النسخ إلى الحافظة', 'Copied to clipboard');
  String get pasteJsonHint => t('الصقي هنا ملف النسخة الاحتياطية JSON', 'Paste backup JSON here');
  String get restoreConfirm => t('استعادة واستبدال', 'Restore & replace');
  String get invalidBackup => t('ملف النسخة الاحتياطية غير صالح.', 'Invalid backup JSON.');
  String get backupRestored => t('تمت استعادة تقدّمكِ بنجاح.', 'Your progress has been restored.');
  String get resetProgress => t('مسح التقدّم', 'Reset progress');
  String get resetConfirmTitle => t('مسح التقدّم بالكامل؟', 'Reset all progress?');
  String get resetConfirmBody => t(
        'سيتم مسح جميع الخطوات المكتملة والمتجاهلة وسجل القراءة.',
        'This clears all completed, ignored, and viewed items.',
      );
  String get cancel => t('إلغاء', 'Cancel');
  String get confirm => t('تأكيد', 'Confirm');
  String get aboutSection => t('عن المنصة', 'About');
  String get aboutPlatform => t('عن CYBERELLE', 'About CYBERELLE');
  String get aboutPlatformBody => t(
        'منصة تفاعلية بالعربية والإنجليزية تضم أكثر من 250 توصية ودرسًا عمليًا لمساعدتكِ على حماية حساباتكِ وخصوصيتكِ وأجهزتكِ بخطوات واضحة ومبسّطة.',
        'An interactive bilingual platform with 250+ practical lessons helping you protect your accounts, privacy, and devices with clarity.',
      );
  String get meetDeveloper => t('عن المطوّر', 'Meet the developer');
  String get developerSubtitle => t(
        'م. عمير العطاب — خبير الأمن السيبراني واختبار الاختراق',
        'Omair Alattab — Cybersecurity & Pentesting Specialist',
      );
  String get creditsLicenses => t('الحقوق والتراخيص', 'Credits & licenses');
  String get versionLabel => t('الإصدار', 'Version');
  String get autoUpdateTitle => t('التحديث التلقائي عند الاتصال', 'Auto-update when online');
  String get autoUpdateSubtitle => t(
        'تحديث الدروس والإصدارات الموقّعة تلقائيًا فور اتصال الهاتف بالإنترنت',
        'Automatically sync lessons and signed APKs when online',
      );
  String get checkUpdates => t('التحقق من التحديثات', 'Check for updates');
  String get checkUpdatesSubtitle => t(
        'فحص آخر إصدار موقّع ومحتوى الدروس الآن',
        'Check latest signed release and lesson content now',
      );
  String get checkingUpdates => t('جارٍ التحقق من التحديثات…', 'Checking for updates…');
  String get upToDate => t('أنتِ على أحدث إصدار', 'You are on the latest version');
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
        'تم تحديث الدروس والأدلة تلقائيًا إلى أحدث نسخة',
        'Lessons & guides updated automatically',
      );
  String get openReleasesPage => t('فتح صفحة الإصدارات على GitHub', 'Open GitHub Releases page');
  String get openLinkFailed => t('تعذّر فتح الرابط على هذا الجهاز.', 'Could not open link on this device.');
  String get githubRepo => t('مستودع المشروع على GitHub', 'Project repository on GitHub');

  // Developer
  String get devEyebrow => t('عن مطوّر المنصة', 'MEET THE DEVELOPER');
  String get devName => t('م. عمير العطاب', 'Omair Alattab');
  String get devRole => t(
        'خبير الأمن السيبراني واختبار الاختراق',
        'Cybersecurity & Penetration Testing Specialist',
      );
  String get devBio => t(
        'متخصص في الأمن السيبراني وتطوير الحلول التقنية، أهتم بحماية الأنظمة الرقمية وتحليل التهديدات الأمنية، إلى جانب تصميم وتطوير التطبيقات والمواقع الإلكترونية وبناء حلول مبتكرة باستخدام تقنيات الذكاء الاصطناعي.',
        'Cybersecurity specialist and technology developer focused on protecting digital systems, analyzing security threats, designing and building web and mobile applications, and crafting innovative AI-powered solutions.',
      );
  String get devGithub => t('حسابي على GitHub', 'My GitHub profile');
  String get devSpecialtyLabel => t('تخصصي وشغفي', 'My specialty and passion');
  String get devSpecialtyTitle => t('اختبار الاختراق', 'Penetration testing');
  String get devSpecialtyBody => t(
        'أكثر ما يشدّني في اختبار الاختراق هو كيف يمكن لتفصيل صغير في تصميم تطبيق أن يؤثر في أمانه. أحبّ أن أفهم سبب المشكلة، وأشرح أثرها بلغة واضحة، ثم أتحقّق من نجاح الإصلاح.',
        'What fascinates me about penetration testing is how one small design decision can affect the security of an entire app. I enjoy understanding why a problem occurs, explaining its impact in plain language and checking that the fix works.',
      );
  String get devExpertiseTitle => t('مجالات عملي', 'My expertise');

  // Theme & Font Studio (Phase 01 — 20 Curated Themes across 5 Collections)
  String get themeStudioTitle => t('الطابع والألوان', 'Theme & palette');
  String get themeStudioFullTitle =>
      t('استوديو الطوابع الفاخرة', 'Premium Theme Studio');
  String get themeStudioSubtitle => t(
        '20 طابعاً مصمماً بعناية (8 فاتحة · 12 داكنة) مع معاينة حيّة معزولة',
        '20 curated themes (8 Light · 12 Dark) with isolated live preview',
      );
  String get themeStudioExploreCta =>
      t('استكشفي جميع الطوابع (20)', 'Explore All 20 Themes');
  String get themePreviewBadge => t('معاينة معزولة', 'Live Preview');
  String get themePreviewActiveBadge => t('الطابع المفعّل', 'Active Theme');
  String get themeApplyBtn => t('تطبيق الطابع', 'Apply Theme');
  String get themeRevertBtn => t('تراجع', 'Revert');
  String get themeAppliedSnack =>
      t('تم تطبيق وحفظ الطابع بنجاح', 'Theme applied and saved');
  String get themePreviewHint => t(
        'اختاري أي طابع للمعاينة الفورية — لا يُحفظ التغيير إلا عند الضغط على «تطبيق الطابع».',
        'Tap any theme to preview live — nothing is saved until you tap Apply Theme.',
      );
  String get themeFilterAll => t('الكل', 'All');
  String get themeFilterLight => t('فاتح', 'Light');
  String get themeFilterDark => t('داكن', 'Dark');
  String get themeCollectionAll => t('الكل (20)', 'All (20)');
  String themeCollectionName(ThemeCollection col) => switch (col) {
        ThemeCollection.originals => t('أصليات CYBERELLE', 'Originals'),
        ThemeCollection.seasonal => t('المواسم', 'Seasonal'),
        ThemeCollection.natureAtmosphere => t('الطبيعة والأجواء', 'Nature'),
        ThemeCollection.culturalOccasion => t('الثقافة والمناسبات', 'Cultural'),
        ThemeCollection.cyberEdition => t('إصدار سايبر', 'Cyber Edition'),
      };
  String get themePreviewSampleTitle =>
      t('نبض الأمان الشخصي', 'Personal Security Pulse');
  String get themePreviewSampleHint =>
      t('ابحثي في 258 درساً أمنياً…', 'Search 258 security lessons…');
  String get themePreviewSampleCta => t('متابعة التعلّم', 'Continue Learning');
  String get themePreviewSafe => t('آمن', 'Safe');
  String get themePreviewWarn => t('تنبيه', 'Medium');
  String get themePreviewRisk => t('خطر', 'High Risk');
  String get themeOriginalLockNote => t(
        'شعار CYBERELLE الرسمي وتدرّج العلامة ثابتان عبر جميع الطوابع.',
        'The official CYBERELLE logo and signature brand gradient remain constant across all themes.',
      );
  String get fontEnglishPairingNote => t(
        'يتم استخدام هذه الخطوط للواجهة العربية مع الحفاظ على Inter للإنجليزية.',
        'In English (LTR) mode the UI pairs with Inter; your Arabic font selection stays saved for Arabic mode.',
      );
  String skinName(String skinId) {
    final id = CyberelleThemeRegistry.resolveId(skinId);
    return CyberelleThemeRegistry.byId(id).name(isAr);
  }
  String skinTagline(String skinId) {
    final id = CyberelleThemeRegistry.resolveId(skinId);
    return CyberelleThemeRegistry.byId(id).tagline(isAr);
  }

  // Security Ranks & Celebration
  String securityRankLabel(int rankIndex) => switch (rankIndex) {
        4 => t('نخبة CYBERELLE', 'CYBERELLE Elite'),
        3 => t('خبيرة أمان', 'Vault Master'),
        2 => t('محترفة حماية', 'Cyber Guardian'),
        1 => t('حارسة ذكية', 'Shield Scout'),
        _ => t('بداية واثقة', 'Confident Start'),
      };
  String get stepSecuredSnack => t('خطوة صغيرة نحو أمان أكبر', 'Small step toward greater safety');

  // Typography Studio
  String get fontStudioTitle => t('خط التطبيق', 'Typography');
  String get fontStudioSubtitle => t(
        'اختر الخط العربي المفضل لديكِ — والإنجليزية بخط Inter',
        'Choose your Arabic font style — English uses Inter',
      );
  String fontStyleName(String id) => switch (id) {
        'alexandria' => t('أليكساندريا + ريدكس', 'Alexandria + Readex'),
        'tajawal' => t('تجوّل', 'Tajawal'),
        'cairo' => t('كايرو', 'Cairo'),
        _ => t('التوقيع الفاخر', 'Editorial Signature'),
      };
  String fontStyleSample(String id) => switch (id) {
        'alexandria' => t('هندسي واضح وحديث', 'Geometric & modern'),
        'tajawal' => t('ناعم ورشيق وأنيق', 'Soft & graceful'),
        'cairo' => t('جريء وعصري جدًا', 'Bold & vibrant'),
        _ => t('أليكساندريا + IBM Plex', 'Alexandria + IBM Plex'),
      };
  String get fontPreviewPhrase => t('عالمك الرقمي', 'Digital safety');

  // BASIRAH AI — Intelligent Cybersecurity Advisor
  String get basirahTitle => t('بصيرة AI', 'BASIRAH AI');
  String get basirahArabicIdentity => t('المستشار السيبراني الذكي', 'Smart Cybersecurity Advisor');
  String get basirahTagline => t(
        'رفيقتك الذكية لفهم العالم الرقمي وحماية نفسك.',
        'Your smart companion to understand the digital world and stay safe.',
      );
  String get basirahCardSubtitle => t(
        'مستشارك الذكي في الأمن السيبراني.',
        'Your smart cybersecurity advisor.',
      );
  String get basirahSettingsTitle => t('إعدادات بصيرة AI', 'BASIRAH AI Settings');
  String get basirahSettingsSubtitle => t(
        'اربطي مفتاح Google Gemini API لتفعيل مستشارك السيبراني الذكي',
        'Connect your Google Gemini API key to activate your advisor',
      );
  String get basirahApiKeyLabel => t('مفتاح Google Gemini API', 'Google Gemini API Key');
  String get basirahApiKeyHint => t('أدخلي مفتاح Gemini API الخاص بكِ', 'Enter your Gemini API key');
  String get basirahSaveKey => t('حفظ المفتاح', 'Save key');
  String get basirahKeySavedSnack => t(
        'تم حفظ المفتاح محلياً. اضغطي "فحص الاتصال" للتحقق وتفعيل بصيرة AI.',
        'Key saved locally. Tap "Test connection" to verify and activate BASIRAH AI.',
      );
  String get basirahTestConnection => t('فحص الاتصال', 'Test connection');
  String get basirahRemoveKey => t('حذف المفتاح', 'Remove key');
  String get basirahRemoveKeyConfirmTitle => t('حذف مفتاح Gemini API؟', 'Remove Gemini API key?');
  String get basirahRemoveKeyConfirmBody => t(
        'سيُحذف المفتاح من التخزين الآمن على جهازك وسيتوقف اتصال بصيرة AI حتى إضافة مفتاح جديد.',
        'This deletes the key from secure device storage and pauses BASIRAH AI until a new key is added.',
      );
  String get basirahKeyRemovedSnack => t('تم حذف مفتاح API بنجاح.', 'API key removed.');
  String get basirahModelSelectionTitle => t('اختيار النموذج', 'Model selection');
  String get basirahModelSelectionHint => t(
        'اضغطي "فحص الاتصال" لاكتشاف النماذج المتاحة لحسابك تلقائياً.',
        'Tap "Test connection" to discover available models for your key.',
      );
  String basirahModelsCountBadge(int count) =>
      isAr ? '$count نموذج يدعم المحادثة' : '$count conversational models';
  String get basirahCardToggleTitle => t(
        'إظهار بطاقة بصيرة AI في الرئيسية',
        'Show BASIRAH AI card on Home',
      );
  String get basirahCardToggleSubtitle => t(
        'عرض بطاقة الوصول السريع للمستشار السيبراني على الشاشة الرئيسية',
        'Display quick access card for the advisor on the home screen',
      );
  String get basirahStartChat => t('بدء المحادثة', 'Start conversation');
  String get basirahOpenChat => t('فتح محادثة بصيرة AI', 'Open BASIRAH AI chat');
  String get basirahSetupCta => t('إعداد بصيرة AI', 'Set up BASIRAH AI');
  String get basirahSetupPromptTitle => t('فعّلي بصيرة AI أولاً', 'Activate BASIRAH AI first');
  String get basirahSetupPromptBody => t(
        'أضيفي مفتاح Google Gemini API وافحصي الاتصال لاكتشاف النماذج المتاحة وبدء المحادثة.',
        'Add your Google Gemini API key and test the connection to discover available models and start chatting.',
      );
  String get basirahOnlineLabel => t('متصل', 'Online');
  String get basirahNotConfiguredLabel => t('غير مفعّل', 'Not configured');
  String get basirahModelVerifiedLabel => t('تم التحقق من النموذج بنجاح', 'Model verified');
  String get basirahModelUnverifiedLabel => t('يحتاج فحص الاتصال', 'Verification required');
  String get basirahSecurityTitle => t('أمان مفتاح API وخصوصيتك', 'API Key Security & Privacy');
  String get basirahSecurityBody => t(
        'يُحفظ مفتاحكِ محلياً داخل التخزين الآمن بالجهاز (flutter_secure_storage) ولا يُخزّن في الإعدادات العادية أو سجلات التطبيق، ويُرسل مباشرة عبر اتصال HTTPS مشفر إلى خدمة Google Gemini عند استخدام بصيرة AI.\n\nتنبيه معماري مهم: لا يمكن لأي تطبيق هاتف أن يضمن استحالة استخراج مفتاح مُخزن على طرف العميل في حال اختراق الجهاز نفسه؛ لذا يُنصح في الخدمات المركزية المستقبلية باستخدام خادم وسيط محمي (Backend Proxy) لإدارة المفاتيح والحد من إساءة الاستخدام.',
        'Your key is stored locally using device secure storage (flutter_secure_storage) — never in regular SharedPreferences or logs — and sent directly over HTTPS to Google Gemini when using BASIRAH AI.\n\nImportant architectural note: no client-side mobile app can guarantee an API key is impossible to extract on a compromised device. For future centralized production services, use a protected backend proxy with server-side credentials and abuse controls.',
      );

  // Exact connection status messages
  String get basirahStateIdle => t('في انتظار إدخال مفتاح API وفحص الاتصال.', 'Waiting for API key and connection test.');
  String get basirahStateConnecting => t('جاري الاتصال...', 'Connecting...');
  String get basirahStateVerifyingKey => t('جاري التحقق من المفتاح...', 'Verifying API key...');
  String get basirahStateConnected => t('تم الاتصال بنجاح.', 'Connected successfully.');
  String get basirahStateModelsDiscovered => t('تم العثور على النماذج المتاحة.', 'Available models discovered.');
  String get basirahStateEmptyKey => t('يرجى إدخال مفتاح Gemini API أولاً.', 'Please enter your Gemini API key first.');
  String get basirahStateInvalidKey => t('مفتاح API غير صالح.', 'Invalid API key.');
  String get basirahStateNetworkError => t('تعذر الاتصال بالخدمة.', 'Unable to reach the service.');
  String get basirahStateModelUnavailable => t('النموذج المحدد غير متاح.', 'The selected model is unavailable.');
  String get basirahStateRateLimited => t(
        'تم تجاوز حد الطلبات المؤقت. انتظري قليلاً ثم حاولي مجدداً.',
        'Rate limit reached. Please wait a moment and try again.',
      );
  String get basirahStateQuotaExceeded => t(
        'تم استنفاد حصة الاستخدام (Quota) لمفتاح API الحالي.',
        'API quota exceeded for the current key.',
      );
  String get basirahStateBlockedResponse => t(
        'لم يُرجع النموذج رداً نصياً أو تم حظر المحتوى. جربي إعادة صياغة سؤالك.',
        'The model returned no text or the response was blocked. Try rephrasing your question.',
      );

  // Chat interface
  String get basirahHistoryTitle => t('المحادثات السابقة', 'Conversation history');
  String get basirahNewChat => t('محادثة جديدة', 'New conversation');
  String get basirahClearChat => t('مسح المحادثة', 'Clear conversation');
  String get basirahClearAllChats => t('مسح كل المحادثات', 'Clear all history');
  String get basirahClearChatConfirm => t(
        'هل تريدين مسح رسائل هذه المحادثة؟',
        'Clear all messages in this conversation?',
      );
  String get basirahNoHistory => t('لا توجد محادثات سابقة بعد.', 'No previous conversations yet.');
  String get basirahCopyResponse => t('نسخ الرد', 'Copy response');
  String get basirahRegenerate => t('إعادة التوليد', 'Regenerate');
  String get basirahRetry => t('إعادة المحاولة', 'Retry');
  String get basirahTyping => t('بصيرة تكتب…', 'BASIRAH is typing…');
  String get basirahInputHint => t('اسألي بصيرة عن أي موضوع في الأمن السيبراني…', 'Ask BASIRAH anything about cybersecurity…');
  String get basirahAboutTitle => t('عن بصيرة AI', 'About BASIRAH AI');
  String get basirahAboutBody => t(
        'بصيرة AI هي مستشارك السيبراني الذكي للتوعية الرقمية والتعلم الدفاعي الآمن. تعتمد على نموذج Google Gemini المختار من قِبل المستخدم عبر مفتاحه الخاص، ولا تفحص جهازك أو تتصفح الروابط الخارجية مباشرة.\n\nتطوير التطبيق وميزة بصيرة AI: م. عمير العطاب — مختص الأمن السيبراني والذكاء الاصطناعي.',
        'BASIRAH AI is your specialized cybersecurity awareness advisor for safe, defensive learning. It runs on the Google Gemini model you select with your own API key and does not scan your device or browse external links directly.\n\nApp & BASIRAH AI developed by: Omair Alattab — Cybersecurity & AI Specialist.',
      );
  String get basirahPromptVersionLabel => t('إصدار التعليمات النظامية', 'System prompt version');
  String get basirahAttributionNote => t(
        'تطوير: م. عمير العطاب — مختص الأمن السيبراني والذكاء الاصطناعي',
        'Developed by: Omair Alattab — Cybersecurity & AI Specialist',
      );
  String get basirahSuggestedTitle => t('أسئلة مقترحة للبدء', 'Suggested questions');
  String basirahPersonalizedGreeting(String displayName) {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      return t(
        'أهلاً بك! كيف أقدر أساعدك اليوم في رحلتك نحو الأمان الرقمي؟',
        'Welcome! How can I help you on your digital safety journey today?',
      );
    }
    return isAr
        ? 'أهلاً $trimmed! كيف أقدر أساعدك اليوم في رحلتك نحو الأمان الرقمي؟'
        : 'Welcome, $trimmed! How can I help you on your digital safety journey today?';
  }

  List<String> get basirahSuggestedQuestions => isAr
      ? const [
          'كيف أحمي حساباتي الشخصية؟',
          'كيف أكتشف رسائل التصيد؟',
          'ما هي الهندسة الاجتماعية؟',
          'كيف أحمي هاتفي من الاختراق؟',
          'ما مخاطر التزييف العميق؟',
          'كيف أتصرف إذا تعرض حسابي للاختراق؟',
        ]
      : const [
          'How do I protect my personal accounts?',
          'How can I spot phishing messages?',
          'What is social engineering?',
          'How do I protect my phone from hacking?',
          'What are the risks of deepfakes?',
          'What should I do if my account is hacked?',
        ];

  // Phase 2 — Advanced Learning Journey & Gamification
  String get tabJourney => t('المسار', 'Journey');
  String get journeyTitle => t('مسار التعلّم', 'Learning Journey');
  String get journeySubtitle => t(
        '6 مسارات منظّمة تجمع الدروس الـ 258 في رحلة عملية متدرجة.',
        '6 structured pathways organizing all 258 lessons step by step.',
      );
  String get journeyOverallLabel => t('تقدّمكِ في مسارات التعلّم', 'Overall pathway progress');
  String journeyPathwaysCompleted(int done, int total) =>
      isAr ? '$done من $total مسارات مكتملة' : '$done of $total pathways completed';
  String get journeyMilestonesTitle => t('المسارات التعليمية', 'Learning pathways');
  String get lessonStatusCompleted => t('مكتمل', 'Completed');
  String get lessonStatusCurrent => t('الحالي', 'Current');
  String get lessonStatusUpcoming => t('قادم', 'Upcoming');
  String get continueFromLastLesson => t('تابعي من آخر نقطة', 'Continue learning');
  String get xpPointsLabel => t('نقاط الخبرة', 'XP Points');
  String xpBadge(int xp) => '+$xp XP';
  String levelLabel(int level) => isAr ? 'المستوى $level' : 'Level $level';
  String xpToNextLevel(int remaining, int nextLevel) => isAr
      ? 'متبقٍ $remaining XP للمستوى $nextLevel'
      : '$remaining XP to Level $nextLevel';
  String get maxLevelReached => t('وصلتِ إلى أعلى مستوى تعلّمي حالياً!', 'You reached the highest learning level!');
  String get levelDisclaimer => t(
        'تنبيه: مستويات التطبيق وشاراته تحفيزية للتعلّم ولا تُعد شهادات مهنية في الأمن السيبراني.',
        'Note: App levels and badges celebrate learning progress and are not professional cybersecurity certifications.',
      );
  String get xpHistoryTitle => t('سجل النقاط والأنشطة', 'XP Activity History');
  String get xpHistoryEmpty => t(
        'أكملي درساً أو تحدي اليوم لبدء جمع نقاط الخبرة.',
        'Complete a lesson or today\'s challenge to start earning XP.',
      );
  String get badgesSectionTitle => t('شارات الإنجاز', 'Achievement Badges');
  String get badgeUnlockedLabel => t('مكتسبة', 'Unlocked');
  String get badgeLockedLabel => t('مقفلة', 'Locked');
  String badgeCategoryLabel(String cat) => switch (cat) {
        'challenge' => t('إنجازات التحديات', 'Challenge Achievements'),
        'journey' => t('إنجازات المسارات', 'Journey Achievements'),
        _ => t('إنجازات التعلّم', 'Learning Achievements'),
      };
  String earnedOnLabel(String date) => isAr ? 'مكتسبة في $date' : 'Earned on $date';
  String get viewAllAchievements => t('عرض الشارات وسجل النقاط', 'View badges & XP log');
  String get dailyChallengeTitle => t('تحدي اليوم السيبراني', 'Daily Cyber Challenge');
  String get dailyChallengeSubtitle => t(
        'سؤال واحد يومياً لاختبار وعيكِ الأمني وكسب +15 XP.',
        'One daily awareness scenario to test your skills and earn +15 XP.',
      );
  String get dailyChallengeCompletedBadge => t('تم إكمال تحدي اليوم', 'Completed today');
  String get dailyChallengeStartBtn => t('ابدئي التحدي', 'Start challenge');
  String get dailyChallengeSubmitBtn => t('تأكيد الإجابة', 'Submit answer');
  String get dailyChallengeCorrectTitle => t('إجابة صحيحة! أحسنتِ', 'Correct! Well done');
  String get dailyChallengeIncorrectTitle => t('محاولة رائعة — لنتعلّم معاً', 'Good try — let\'s learn');
  String get dailyChallengeScenarioLabel => t('السيناريو', 'Scenario');
  String get dailyChallengeCompletedInfo => t(
        'يعود تحدٍ جديد غداً حسب تاريخ جهازكِ.',
        'A new challenge unlocks tomorrow based on your device date.',
      );
  String dailyChallengeTotalCount(int count) =>
      isAr ? 'أكملتِ $count تحدياً يومياً' : '$count daily challenges completed';
  String dailyChallengeTypeLabel(String type) => switch (type) {
        'trueFalse' => t('صح أو خطأ', 'True / False'),
        'scenario' => t('سيناريو واقعي', 'Scenario'),
        'securityAction' => t('أفضل إجراء أمني', 'Best Security Action'),
        _ => t('اختيار من متعدد', 'Multiple Choice'),
      };
  String get celebrationLevelUpTitle => t('ترقية مستوى!', 'Level Up!');
  String get celebrationBadgeTitle => t('شارة إنجاز جديدة!', 'New Badge Unlocked!');
  String get celebrationContinue => t('متابعة التعلّم', 'Keep learning');

  // Phase 3 — Protection Center, Digital Safety Checklist, Security Score & Cyber SOS
  String get p3ScoreTitle => t('درجة أماني الرقمي', 'My Security Score');
  String get p3ScoreSubtitle => t(
        'تقييم ذاتي تعليمي لممارساتكِ اليومية — وليس فحصاً فنياً للجهاز.',
        'Educational self-assessment of daily habits — not a technical device scan.',
      );
  String get p3ScoreDisclaimer => t(
        'ملاحظة مهمة: هذه الدرجة تمثل تقييماً ذاتياً تعليمياً مبنياً على إجاباتكِ في قائمة السلامة الرقمية، ولا تُعد تدقيقاً أمنياً مهنياً أو ضماناً مطلقاً للحماية.',
        'Important: This score is an educational self-assessment based on your checklist responses. It is not a professional security audit or a guarantee of protection.',
      );
  String get p3ScoreFormulaTitle => t('كيف تُحسب الدرجة؟', 'How is this score calculated?');
  String get p3ScoreFormulaBody => t(
        'تُوزّع الدرجة (0–100) بأوزان واضحة: أمان الحسابات 25%، حماية الجهاز 20%، حماية الخصوصية 20%، سلامة التواصل الاجتماعي 15%، النسخ الاحتياطي والاسترداد 10%، وسلامة التواصل 10%. يحصل البند "مكتمل" على 100%، و"يحتاج مراجعة" على 40%، و"غير مكتمل" أو "لم يُقيَّم" على 0%. البنود "غير المنطبقة" لا تدخل في الحساب.',
        'Your 0–100 score uses transparent weights: Account Security 25%, Device Protection 20%, Privacy Protection 20%, Social Media Safety 15%, Backup & Recovery 10%, and Safe Communication 10%. Completed counts 100%, Needs review 40%, Not completed/Unassessed 0%. Not applicable items are excluded.',
      );
  String p3ScoreEncouragement(int score) {
    if (score >= 80) {
      return t(
        'ممارساتكِ الرقمية قوية وواعية! حافظي على المراجعة الدورية.',
        'Strong, mindful digital habits! Keep up periodic reviews.',
      );
    }
    if (score >= 50) {
      return t(
        'تقدّم رائع! خطوات بسيطة إضافية سترفع أمانكِ بشكل ملموس.',
        'Great progress! A few focused steps will meaningfully raise your safety.',
      );
    }
    if (score > 0) {
      return t(
        'بداية ممتازة — كل خطوة تطبّقينها اليوم تمنحكِ حماية وثقة أكبر.',
        'Good start — every habit you apply today builds stronger protection.',
      );
    }
    return t(
      'ابدئي بتقييم البنود بصدق لتحصلي على خطة تحسين واضحة تناسبكِ.',
      'Start assessing items honestly to unlock your personalized improvement plan.',
    );
  }
  String get p3ScorePreviousLabel => t('الدرجة السابقة', 'Previous score');
  String get p3ScoreStrengthsTitle => t('نقاط القوة', 'Strengths');
  String get p3ScoreWeaknessesTitle => t('مجالات تستحق الأولوية', 'Areas to strengthen');
  String get p3ScoreRecommendationsTitle => t('تحسينات مقترحة', 'Recommended improvements');
  String get p3ScoreHistoryTitle => t('تطوّر الدرجة بمرور الوقت', 'Progress over time');
  String get p3ScoreHistoryEmpty => t(
        'سيظهر سجل تطوّر الدرجة تلقائياً عند تحديث إجابات قائمة السلامة.',
        'Score history appears automatically as you update your checklist.',
      );
  String get p3ScoreNoStrengths => t(
        'أكملي 75% أو أكثر في أي فئة لتظهر هنا كنقطة قوة.',
        'Reach 75% or more in any category to highlight it as a strength.',
      );
  String get p3ScoreNoWeaknesses => t(
        'لا توجد فئات منخفضة حالياً — عمل رائع!',
        'No low-scoring categories right now — well done!',
      );
  String p3EstimatedGain(int gain) => isAr ? '+$gain نقطة تقريباً' : '+$gain pts est.';
  String p3WeightBadge(int weight) => isAr ? 'الوزن $weight%' : '$weight% weight';

  // Digital Safety Checklist
  String get p3ChecklistTitle => t('قائمة السلامة الرقمية', 'Digital Safety Checklist');
  String get p3ChecklistSubtitle => t(
        '32 إجراءً عملياً لتأمين حساباتكِ وأجهزتكِ وخصوصيتكِ خطوة بخطوة.',
        '32 practical steps to harden your accounts, device, and privacy.',
      );
  String get p3ChecklistCompletedLabel => t('مكتمل', 'Completed');
  String get p3ChecklistNotCompletedLabel => t('غير مكتمل', 'Not completed');
  String get p3ChecklistNeedsReviewLabel => t('يحتاج مراجعة', 'Needs review');
  String get p3ChecklistUnassessedLabel => t('لم يُقيَّم', 'Not assessed');
  String get p3ChecklistNotApplicableLabel => t('غير منطبق', 'Not applicable');
  String get p3ChecklistNeedsAttentionLabel => t('يحتاج اهتماماً', 'Needs attention');
  String get p3ChecklistAllFilter => t('الكل', 'All');
  String get p3ChecklistWhyImportant => t('لماذا هذا مهم؟', 'Why it matters');
  String get p3ChecklistHowTo => t('خطوات عملية', 'Practical steps');
  String get p3ChecklistOpenLesson => t('اقرئي الدرس المرتبط', 'Open related lesson');
  String get p3ChecklistReassessBtn => t('إعادة التقييم', 'Reassess');
  String get p3ChecklistReassessTitle => t('إعادة تقييم القائمة؟', 'Reassess checklist?');
  String get p3ChecklistReassessBody => t(
        'سيُعاد تعيين حالات البنود إلى "لم يُقيَّم" لمراجعتها من جديد، مع الاحتفاظ بسجل درجاتك السابقة.',
        'This resets checklist statuses to "Not assessed" so you can review fresh while keeping past score history.',
      );
  String get p3ChecklistSelfReportNote => t(
        'التطبيق لا يفحص إعدادات هاتفكِ تقنياً؛ اختاري الحالة يدوياً بعد تنفيذ الخطوة بنفسكِ.',
        'The app does not technically scan your device settings; update each status manually after checking.',
      );
  String get p3ChecklistEmptyFilter => t(
        'لا توجد بنود مطابقة للتصفية الحالية.',
        'No items match the current filter.',
      );

  // Protection Center dashboard headings
  String get p3CategoriesTitle => t('فئات الحماية الشخصية', 'Protection categories');
  String get p3RecommendedTitle => t('إجراءات أمنية موصى بها', 'Recommended security actions');
  String get p3IncidentGuidesTitle => t('أدلة الاستجابة للحوادث (Cyber SOS)', 'Incident response guides');
  String get p3StatusCompleted => t('محقّق ذاتياً', 'Self-verified');
  String get p3StatusAttention => t('يتطلب اهتماماً', 'Needs attention');
  String get p3StatusUnassessed => t('غير مقيّم بعد', 'Not yet assessed');
  String get p3OpenSosBtn => t('فتح الطوارئ (SOS)', 'Open SOS');
  String get p3OpenCenterBtn => t('مركز الحماية', 'Protection Center');
  String get p3OpenChecklistBtn => t('فتح القائمة', 'Open checklist');
  String get p3HomeProtectionTitle => t('درجة الأمان والطوارئ الرقمية', 'Security Score & Cyber SOS');

  // Cyber SOS
  String get p3SosTitle => t('الطوارئ السيبرانية (Cyber SOS)', 'Cyber SOS');
  String get p3SosSubtitle => t(
        'إرشادات هادئة وفورية للتعامل مع الحوادث الرقمية وحماية نفسكِ بأمان وخصوصية.',
        'Calm, immediate guidance for responding to digital incidents safely and privately.',
      );
  String get p3SosNotEmergencyNotice => t(
        'تنبيه مهم: Cyber SOS أداة إرشاد للسلامة الرقمية وليست خدمة طوارئ رسمية. إذا كنتِ في خطر جسدي مباشر، تواصلي فوراً مع خدمات الطوارئ المحلية في بلدكِ وشخص بالغ موثوق.',
        'Important: Cyber SOS is a digital safety guidance tool, not an official emergency dispatch service. If you are in immediate physical danger, contact local emergency services and a trusted person.',
      );
  String get p3SosOfflineBadge => t('متاح دون إنترنت', 'Works offline');
  String get p3SosRequiresInternetBadge => t('يتطلب إنترنت', 'Requires internet');
  String get p3SosContactCardTitle => t('جهة الاتصال الموثوقة والطوارئ المحلية', 'Trusted Contact & Local Emergency');
  String get p3SosContactNotSet => t(
        'لم يتم إعداد جهة اتصال موثوقة أو رقم طوارئ بعد. لا يضع التطبيق أي رقم افتراضي من نفسه.',
        'No trusted contact or emergency number is configured yet. The app never invents default numbers.',
      );
  String get p3SosConfigureContact => t('إعداد جهة الاتصال', 'Configure contact');
  String get p3SosEditContact => t('تعديل البيانات', 'Edit details');
  String get p3SosDeleteContact => t('حذف جهة الاتصال', 'Remove contact');
  String get p3SosCountryLabel => t('الدولة / المنطقة', 'Country / Region');
  String get p3SosLocalEmergencyLabel => t('رقم الطوارئ المحلي (تحققي منه)', 'Local emergency number (verify locally)');
  String get p3SosTrustedNameLabel => t('اسم الشخص الموثوق', 'Trusted contact name');
  String get p3SosTrustedPhoneLabel => t('رقم الشخص الموثوق', 'Trusted contact phone');
  String get p3SosCustomMessageLabel => t('رسالة SOS مخصصة (اختياري)', 'Custom SOS message (optional)');
  String get p3SosSaveContactBtn => t('حفظ بشكل مشفّر محلياً', 'Save encrypted locally');
  String get p3SosCallEmergencyBtn => t('اتصال بالطوارئ المحلية', 'Call local emergency');
  String get p3SosCallTrustedBtn => t('اتصال بالشخص الموثوق', 'Call trusted contact');
  String get p3SosPreviewShareBtn => t('معاينة ومشاركة رسالة SOS', 'Preview & share SOS message');
  String get p3SosConfirmCallTitle => t('تأكيد فتح الاتصال', 'Confirm placing a call');
  String p3SosConfirmCallBody(String target) => isAr
      ? 'سيتم فتح تطبيق الهاتف على جهازكِ للاتصال بـ ($target). لا يُجري التطبيق أي اتصال تلقائي.'
      : 'This opens your device dialer for ($target). The app never places calls automatically.';
  String get p3SosPreviewTitle => t('معاينة رسالة SOS قبل المشاركة', 'Preview SOS message before sharing');
  String get p3SosPreviewNote => t(
        'لن تُرسل أي رسالة تلقائياً. راجعي النص أولاً ثم اختاري فتح تطبيق الرسائل أو النسخ.',
        'No message is sent automatically. Review the text below, then choose to open SMS or copy.',
      );
  String get p3SosOpenSmsBtn => t('فتح تطبيق الرسائل', 'Open SMS app');
  String get p3SosCopyBtn => t('نسخ الرسالة', 'Copy message');
  String get p3SosCopiedSnack => t('تم نسخ رسالة SOS.', 'SOS message copied.');
  String get p3SosWorkflowsTitle => t('ماذا يحدث الآن؟ اختاري نوع الحادث', 'What is happening? Choose incident type');
  String get p3SosActiveSessionBadge => t('جلسة محفوظة', 'Saved progress');
  String get p3SosImmediateSafetyTitle => t('1. تقييم السلامة الفورية', '1. Assess immediate safety');
  String get p3SosImmediateSafetyConfirm => t('أؤكد أنني في مكان آمن الآن أو أتواصل مع شخص موثوق', 'I am safe right now or reaching out to someone I trust');
  String get p3SosDoFirstTitle => t('2. ما يجب فعله أولاً', '2. What to do first');
  String get p3SosAvoidTitle => t('3. ما يجب تجنّبه تماماً', '3. What to avoid');
  String get p3SosEvidenceTitle => t('4. حفظ الأدلة بأمان', '4. Preserve evidence safely');
  String get p3SosRecoveryTitle => t('5. إرشادات الاسترداد', '5. Recovery guidance');
  String get p3SosReportingTitle => t('6. خيارات الإبلاغ', '6. Reporting options');
  String get p3SosPreventionTitle => t('7. قائمة التعافي والوقاية', '7. Recovery & prevention checklist');
  String get p3SosOfficialLinksTitle => t('روابط رسمية مساعدة', 'Official recovery links');
  String get p3SosBlackmailBannerTitle => t('قواعد سلامة حاسمة — لستِ المذنبة', 'Critical safety rules — this is not your fault');
  String get p3SosBlackmailBannerBody => t(
        '• لا تدفعي للمبتز أبداً.\n• لا ترسلي أي صور أو مواد خاصة إضافية.\n• لا تواجهي المبتز أو تجادليه.\n• احفظي معلومات الحساب والرسائل النصية بأمان وتواصلي مع شخص موثوق أو الجهة الرسمية.',
        '• Never pay the blackmailer.\n• Never send additional private material.\n• Do not confront or argue with the offender.\n• Preserve account details/text messages safely and reach out to someone you trust or official authorities.',
      );
  String get p3SosMinorBannerTitle => t('تنبيه حماية القاصرين', 'Child & minor safety notice');
  String get p3SosMinorBannerBody => t(
        'إذا كانت الحادثة تتعلق بصور أو مقاطع جنسية لقاصرين: يُمنع تماماً تنزيلها أو إعادة توجيهها أو رفعها أو مشاركتها بأي شكل. تواصلي فوراً مع شخص بالغ موثوق وجهات حماية الطفل الرسمية.',
        'If sexual imagery of minors is involved: NEVER download, forward, upload, or redistribute the imagery in any way. Contact a trusted adult and official child-protection authorities immediately.',
      );
  String get p3SosNoteTitle => t('ملاحظات خاصة مشفرة (اختياري)', 'Encrypted private note (optional)');
  String get p3SosNoteWarning => t(
        'لا تكتبي هنا كلمات مرور أو رموز تحقق أو روابط صور خاصة. تُحفظ هذه الملاحظة مشفّرة على جهازكِ فقط ولا تُرسل إلى بصيرة AI أو أي خادم.',
        'Do NOT enter passwords, OTP codes, or private image links here. Stored encrypted locally only — never sent to BASIRAH AI or any server.',
      );
  String get p3SosSaveNoteBtn => t('حفظ الملاحظة', 'Save note');
  String get p3SosNoteSavedSnack => t('تم حفظ الملاحظة مشفّرة محلياً.', 'Note saved encrypted locally.');
  String get p3SosDeleteSessionBtn => t('حذف هذه الجلسة', 'Delete this session');
  String get p3SosPrivacyTitle => t('الخصوصية وحذف البيانات المحلية', 'Privacy & Local Data Control');
  String get p3SosPrivacyBody => t(
        'تُحفظ جهة الاتصال وملاحظات الحوادث وتقدّم الجلسات مشفّرة محلياً عبر التخزين الآمن بالجهاز ولا تُرسل إلى Gemini أو أي جهة خارجية. تنبيه: حذف البيانات هنا يمسح بيانات CYBERELLE فقط ولا يمسح سجل المكالمات أو التطبيقات الأخرى على الهاتف.',
        'Trusted contacts, notes, and session progress are encrypted locally on-device and never sent to Gemini or third parties. Note: deleting data here removes CYBERELLE records only — it does not erase device call history or external apps.',
      );
  String get p3SosDeleteAllBtn => t('حذف جميع بيانات الطوارئ المحلية', 'Delete all local SOS data');
  String get p3SosDeleteAllConfirmTitle => t('حذف جميع بيانات الطوارئ؟', 'Delete all local SOS data?');
  String get p3SosDeleteAllConfirmBody => t(
        'سيتم مسح جميع جلسات الحوادث والملاحظات المحفوظة محلياً داخل التطبيق نهائياً. لن تتأثر دروسكِ أو نقاط XP.',
        'This permanently deletes all saved incident sessions and notes inside the app. Your lessons and XP are unaffected.',
      );
  String get p3SosDeletedAllSnack => t('تم حذف جميع بيانات الطوارئ المحلية.', 'All local SOS data deleted.');

  // Phase 4 — BASIRAH AI Intelligence & Advanced Analysis
  String get p4HubTitle => t('مركز ذكاء بصيرة AI', 'BASIRAH Intelligence Center');
  String get p4AnalyzeMessageTitle => t('حللي رسالة', 'Analyze a Message');
  String get p4AnalyzeMessageSubtitle => t(
        'افحصي رسائل SMS أو واتساب أو البريد للكشف عن التصيّد والاحتيال.',
        'Inspect SMS, WhatsApp, or email text for phishing and scam signs.',
      );
  String get p4AnalyzeLinkTitle => t('افحصي رابطاً', 'Check a Link');
  String get p4AnalyzeLinkSubtitle => t(
        'فحص بنيوي محلي دون فتح الرابط مع تحليل سياقي اختياري.',
        'Safe local structural check without opening the URL, plus optional AI context.',
      );
  String get p4AnalyzeSituationTitle => t('ساعديني في فهم موقف', 'Understand a Situation');
  String get p4AnalyzeSituationSubtitle => t(
        'صِفي ما حدث رقمياً واحصلي على تقييم هادئ وخطوات حماية فورية.',
        'Describe what happened online and get calm, prioritized next steps.',
      );
  String get p4ScreenshotTitle => t('تحليل لقطة شاشة', 'Analyze Screenshot');
  String get p4ScreenshotSubtitle => t(
        'اختياري عند دعم النموذج للصور — تُزال بيانات EXIF محلياً قبل الإرسال.',
        'Optional when model supports images — EXIF metadata stripped locally.',
      );
  String get p4ScenariosTitle => t('مكتبة السيناريوهات (20)', 'Scenario Library (20)');
  String get p4ScenariosSubtitle => t(
        'أمثلة تعليمية اصطناعية تعمل دون إنترنت.',
        'Synthetic educational examples that work offline.',
      );
  String get p4HistoryTitle => t('سجل التحليلات', 'Analysis History');
  String get p4HistoryOptInLabel => t(
        'حفظ ملخصات التحليل محلياً (اختياري)',
        'Save analysis summaries locally (opt-in)',
      );
  String get p4HistoryPrivacyNote => t(
        'معطّل افتراضياً لحماية خصوصيتكِ. عند تفعيله تُحفظ ملخصات التقييم فقط دون حفظ نص الرسائل الأصلية أو لقطات الشاشة أو مفتاح API.',
        'Off by default for your privacy. When enabled, only assessment summaries are stored — never raw messages, screenshots, or API keys.',
      );
  String get p4HistoryEmpty => t(
        'لا توجد تحليلات محفوظة حالياً.',
        'No saved analyses yet.',
      );
  String get p4HistoryClearAll => t('مسح السجل بالكامل', 'Clear all history');
  String get p4InputMessageHint => t(
        'الصقي نص الرسالة المشبوهة هنا (لا تُدخلي كلمات مرور أو صور خاصة)…',
        'Paste the suspicious message text here (do not include passwords or private photos)…',
      );
  String get p4InputLinkHint => t(
        'الصقي الرابط للفحص البنيوي الآمن (لن يُفتح الرابط أبداً)…',
        'Paste URL for safe local inspection (the link is never opened)…',
      );
  String get p4InputLinkContextHint => t(
        'سياق اختياري (مثلاً: وصلني من رقم مجهول يدّعي أنه بنك)…',
        'Optional context (e.g., sent by an unknown number claiming to be my bank)…',
      );
  String get p4InputSituationHint => t(
        'صِفي الموقف الذي حدث لكِ بهدوء (تجنّبي ذكر كلمات مرور أو أرقام بطاقات)…',
        'Describe what happened calmly (avoid passwords or card numbers)…',
      );
  String get p4ConsentCheckbox => t(
        'أوافق على إرسال هذا النص (بعد إخفاء البيانات الحساسة الظاهرة) إلى مزوّد Google Gemini عبر مفتاحي الخاص.',
        'I consent to sending this content (after local secret redaction) to Google Gemini using my own API key.',
      );
  String get p4ConsentImageCheckbox => t(
        'أوافق على إرسال لقطة الشاشة (بعد إزالة بيانات EXIF محلياً) إلى مزوّد Google Gemini، وأؤكد أنها لا تحتوي صوراً خاصة أو وثائق هوية.',
        'I consent to sending this screenshot (EXIF stripped locally) to Google Gemini, and confirm it has no intimate images or ID documents.',
      );
  String get p4AiContextToggle => t(
        'إضافة تحليل سياقي عبر بصيرة AI (يتطلب إنترنت وموافقة)',
        'Add AI contextual analysis (requires internet & consent)',
      );
  String get p4RunAnalysisBtn => t('بدء التحليل', 'Start analysis');
  String get p4RunLocalLinkBtn => t('فحص محلي آمن دون إنترنت', 'Safe local check (offline)');
  String get p4CancelAnalysisBtn => t('إلغاء التحليل', 'Cancel analysis');
  String get p4AnalyzingLabel => t('جارٍ التحليل بأمان…', 'Analyzing safely…');
  String get p4PickImageBtn => t('اختيار لقطة شاشة من المعرض', 'Pick screenshot from gallery');
  String get p4ModelNoImagesNotice => t(
        'النموذج المحدد حالياً لا يعلن دعماً لتحليل الصور. يمكنكِ استخدام تحليل الرسائل النصي أو اختيار نموذج يدعم الوسائط المتعددة من الإعدادات.',
        'Your currently selected model does not advertise image support. Use text analysis instead or choose a multimodal model in Settings.',
      );
  String get p4OfflineFallbackNotice => t(
        'تحليل الذكاء الاصطناعي يحتاج اتصالاً وإعداد مفتاح Gemini في بصيرة AI. يمكنكِ الآن استخدام الفحص البنيوي المحلي للروابط أو استعراض مكتبة السيناريوهات الـ 20 دون إنترنت.',
        'AI analysis requires internet and a verified Gemini key. You can still use the local offline URL check or browse the 20 educational scenarios.',
      );
  String p4RedactionBadge(int count) => isAr
      ? 'تم إخفاء $count بيانات حساسة تلقائياً'
      : 'Auto-redacted $count sensitive item(s)';
  String get p4PromptInjectionBadge => t(
        'تم رصد وتجاهل محاولة تلاعب بالتعليمات',
        'Prompt-injection attempt detected & ignored',
      );
  String get p4OfflineExampleBadge => t('مثال تعليمي (دون إنترنت)', 'Educational Example (Offline)');
  String get p4AiEnhancedBadge => t('تحليل بصيرة AI المنظّم', 'BASIRAH AI Structured Report');
  String get p4LocalOnlyBadge => t('فحص بنيوي محلي فقط', 'Local Structural Check Only');
  String get p4ReportTitle => t('تقرير التقييم الأمني', 'Security Assessment Report');
  String get p4SectionEvidence => t('الأدلة والعبارات المثيرة للقلق', 'Evidence');
  String get p4SectionIndicators => t('مؤشرات الخطر (Red Flags)', 'Red Flags');
  String get p4SectionWhy => t('لماذا يُعد مشبوهاً؟', 'Why It Is Suspicious');
  String get p4SectionImmediate => t('إجراءات فورية ذات أولوية', 'Immediate Actions');
  String get p4SectionAvoid => t('ما يجب تجنّبه تماماً', 'What Not To Do');
  String get p4SectionVerify => t('كيف تتحققين بأمان؟', 'Safe Verification');
  String get p4SectionNextStep => t('الخطوة التالية المقترحة', 'Recommended Next Step');
  String get p4SectionResources => t('موارد CYBERELLE المرتبطة', 'Related CYBERELLE Resources');
  String get p4SectionLimitations => t('القيود والشفافية', 'Limitations');
  String get p4SectionUrlInspection => t('تفاصيل الفحص البنيوي للرابط', 'Local URL Inspection Details');
  String get p4OpenCyberSosAction => t('الانتقال إلى الطوارئ (Cyber SOS)', 'Open Cyber SOS Workflow');
  String get p4SearchScenariosHint => t('ابحثي في السيناريوهات التعليمية…', 'Search educational scenarios…');
  String p4VerdictLabel(String verdict) => switch (verdict) {
        'knownMalicious' => t('ضار معروف (تطابق موثّق)', 'Known malicious (verified match)'),
        'highRiskIndicators' => t('مؤشرات خطورة عالية', 'High-risk indicators'),
        'likelySuspicious' => t('مشبوه على الأرجح', 'Likely suspicious'),
        'needsVerification' => t('يحتاج تحققاً إضافياً', 'Needs further verification'),
        'noObviousIndicators' => t('لا توجد مؤشرات واضحة (غير مضمون)', 'No obvious indicators (not guaranteed)'),
        'reputationUnavailable' => t('خدمة السمعة غير متاحة', 'Reputation service unavailable'),
        _ => t('معلومات غير كافية / غير حاسم', 'Insufficient information / inconclusive'),
      };
  String p4RiskLabel(String risk) => switch (risk) {
        'critical' => t('خطر حرج', 'Critical risk'),
        'high' => t('خطر مرتفع', 'High risk'),
        'medium' => t('خطر متوسط', 'Medium risk'),
        'low' => t('خطر منخفض', 'Low risk'),
        _ => t('غير محدد', 'Unknown risk'),
      };
  String p4ThreatCategoryLabel(String cat) => switch (cat) {
        'phishing' => t('تصيّد إلكتروني', 'Phishing'),
        'credentialTheft' => t('سرقة بيانات الدخول', 'Credential Theft'),
        'financialFraud' => t('احتيال مالي', 'Financial Fraud'),
        'socialEngineering' => t('هندسة اجتماعية', 'Social Engineering'),
        'fakeAccountWarning' => t('تحذير حساب مزيف', 'Fake Account Warning'),
        'impersonation' => t('انتحال شخصية', 'Impersonation'),
        'suspiciousPayment' => t('طلب دفع مشبوه', 'Suspicious Payment'),
        'fakeJobOffer' => t('عرض عمل وهمي', 'Fake Job Offer'),
        'prizeScam' => t('احتيال الجوائز', 'Prize Scam'),
        'deliveryScam' => t('احتيال الشحن', 'Delivery Scam'),
        'otpTheft' => t('سرقة رمز التحقق', 'OTP Theft'),
        'romanceScam' => t('احتيال عاطفي', 'Romance Scam'),
        'digitalExtortion' => t('ابتزاز رقمي', 'Digital Extortion'),
        'suspiciousAttachment' => t('مرفق مشبوه', 'Suspicious Attachment'),
        'maliciousLink' => t('رابط مشبوه', 'Suspicious Link'),
        'accountTakeover' => t('اختراق حساب', 'Account Takeover'),
        'digitalHarassment' => t('مضايقة أو تتبع رقمي', 'Digital Harassment'),
        'privacyRisk' => t('خطر خصوصية', 'Privacy Risk'),
        _ => t('غير واضح', 'Unclear'),
      };
  String get p4LinkCheckActiveSubtitle => t(
        'فحص بنيوي محلي آمن للروابط دون فتحها، مع تحليل سياقي اختياري عبر بصيرة AI.',
        'Safe local structural URL inspection without opening links, plus optional AI context.',
      );

  // ==================== Phase 5: Threat Intelligence & Radar ====================
  String get p5RadarTitle => t('رادار التهديدات الرقمية', 'Cyber Threat Radar');
  String get p5RadarSubtitle => t(
        'تنبيهات وتوصيات توعوية منشورة من مصادر رسمية موثقة.',
        'Published awareness advisories from verified official sources.',
      );
  String get p5RadarDisclaimer => t(
        'يعرض تنبيهات توعية منشورة — لا يفحص جهازك أو تطبيقاتك.',
        'Displays published awareness advisories — does not scan your device or apps.',
      );
  String get p5FeaturedAlert => t('أبرز تنبيه منشور', 'Featured Security Alert');
  String get p5LatestAlerts => t('أحدث التنبيهات والتوصيات', 'Latest Alerts & Advisories');
  String get p5ThreatCategories => t('تصنيفات التهديدات', 'Threat Categories');
  String get p5ReadMore => t('اقرئي التفاصيل', 'Read more');
  String get p5Refresh => t('تحديث', 'Refresh');
  String get p5Retry => t('إعادة المحاولة', 'Retry');
  String get p5ClearFilters => t('مسح الفلاتر', 'Clear filters');
  String get p5SearchAlertsHint => t('ابحثي في التنبيهات أو المنصات…', 'Search alerts or platforms…');
  String get p5NoAlertsMatch => t('لا توجد تنبيهات مطابقة لبحثك.', 'No alerts match your filters.');
  String get p5NoRelevantAlerts => t('لا توجد تنبيهات ذات صلة عالية حالياً.', 'No highly relevant alerts right now.');
  String get p5SyncUpToDate => t('المحتوى محدّث', 'Up to date');
  String get p5SyncRefreshing => t('جارٍ التحديث…', 'Refreshing…');
  String get p5SyncOffline => t('وضع عدم الاتصال — يُعرض المحتوى المحفوظ محلياً', 'Offline — showing saved local content');
  String get p5SyncPartial => t('تحديث جزئي — تم تجاهل سجلات غير صالحة', 'Partial update — invalid entries skipped');
  String get p5SyncError => t('تعذّر التحديث — بقي المحتوى السابق محفوظاً', 'Refresh failed — cached content preserved');
  String get p5SyncInvalid => t('استجابة غير صالحة — لم يُستبدل المحتوى المحفوظ', 'Invalid response — cache preserved');
  String get p5CacheStaleBanner => t(
        'مرّ أكثر من 7 أيام على آخر تحديث ناجح. يُنصح بالتحديث عند توفر الإنترنت.',
        'Over 7 days since the last successful refresh. Refresh when online.',
      );
  String p5LastSyncedLabel(String date) => t('آخر تحديث ناجح: $date', 'Last updated: $date');
  String p5PublishedLabel(String date) => t('تاريخ النشر: $date', 'Published: $date');
  String p5VerifiedLabel(String date) => t('آخر تحقق: $date', 'Last verified: $date');
  String get p5ExpiredBadge => t('يحتاج مراجعة', 'Needs review');
  String get p5UnreadBadge => t('غير مقروء', 'Unread');
  String get p5SavedBadge => t('محفوظ', 'Saved');
  String get p5MarkRead => t('تحديد كمقروء', 'Mark as read');
  String get p5MarkUnread => t('تحديد كغير مقروء', 'Mark as unread');
  String get p5MarkAllRead => t('تحديد الكل كمقروء', 'Mark all read');
  String get p5CopySummary => t('نسخ الملخص العام', 'Copy public summary');
  String get p5SummaryCopied => t('تم نسخ الملخص العام والمصدر.', 'Public summary and source copied.');
  String get p5OpenSource => t('فتح المصدر الرسمي', 'Open official source');
  String get p5TechnicalDetails => t('تفاصيل تقنية إضافية', 'Technical details');
  String get p5SourceLabel => t('المصدر الموثّق', 'Verified source');
  String get p5AffectedPlatforms => t('المنصات المتأثرة', 'Affected platforms');
  String get p5WhatHappened => t('ماذا حدث؟', 'What happened?');
  String get p5WhoAffected => t('من قد يتأثر؟', 'Who may be affected?');
  String get p5WhyItMatters => t('لماذا يهمّك؟', 'Why does it matter?');
  String get p5WarningSigns => t('مؤشرات الخطر', 'Warning signs');
  String get p5WhatToDo => t('ماذا تفعلين الآن؟', 'What to do now');
  String get p5WhatToAvoid => t('ما يجب تجنّبه', 'What to avoid');
  String get p5RelatedResources => t('دروس وقوائم الحماية المرتبطة', 'Related lessons & checklist actions');
  String get p5OpenCyberSos => t('فتح مسار الطوارئ (Cyber SOS)', 'Open Cyber SOS workflow');
  String get p5AskBasirahTitle => t('اسألي بصيرة AI عن هذا التنبيه', 'Ask BASIRAH AI about this alert');
  String get p5AskBasirahExplain => t('اشرحي لي هذا التهديد', 'Explain this threat');
  String get p5AskBasirahProtect => t('كيف أحمي نفسي؟', 'How can I protect myself?');
  String get p5AskBasirahAnalyzeMsg => t('حللي رسالة مشابهة', 'Analyze a similar message');
  String get p5AskBasirahWhatNow => t('ماذا أفعل الآن؟', 'What should I do now?');
  String get p5BasirahConsentHint => t(
        'سيُفتح السياق العام فقط داخل بصيرة للمراجعة والموافقة الصريحة قبل أي إرسال خارجي.',
        'Only public context opens in BASIRAH for your review and explicit consent before sending.',
      );

  // Quick hub entries
  String get p5ScamWatchTitle => t('مرصد الاحتيال الرقمي', 'Scam Watch');
  String get p5ScamWatchSubtitle => t(
        '12 أسلوب احتيال شائع — محتوى توعوي دائم مع أمثلة آمنة.',
        '12 common scam patterns — evergreen awareness with safe examples.',
      );
  String get p5ScamHowItBegins => t('كيف يبدأ الاحتيال؟', 'How it typically begins');
  String get p5ScamSafeExample => t('مثال تعليمي آمن', 'Safe educational example');
  String get p5ScamEvergreenBadge => t('توعية دائمة (ليست خبراً عاجلاً)', 'Evergreen guidance');
  String get p5PlatformSafetyTitle => t('مركز أمان منصات التواصل', 'Social Platform Safety Center');
  String get p5PlatformSafetySubtitle => t(
        'إرشادات حماية 10 منصات شائعة وموارد السلامة الرقمية للنساء.',
        'Practical protection guides for 10 platforms and women’s safety resources.',
      );
  String get p5PlatformIconNote => t(
        'تُستخدم شارات أحرف مؤقتة ريثما تتوفر مكتبة أيقونات المنصات المرخّصة نهائياً.',
        'Clean monogram badges are used until a finalized licensed platform icon library is supplied.',
      );
  String get p5WomensSafetyTitle => t('موارد السلامة الرقمية للنساء', 'Women’s Digital Safety Resources');
  String get p5WomensSafetyDisclaimer => t(
        'موارد دولية داعمة لا تحلّ محل الجهات المحلية المختصة أو الدعم البشري الموثوق. سلامتك الجسدية أولاً دائماً.',
        'International support resources supplementing — not replacing — trusted people and local authorities. Physical safety comes first.',
      );
  String get p5NotificationCenterTitle => t('مركز التنبيهات الأمنية', 'Security Notification Center');
  String get p5NotificationSubtitle => t(
        'تنبيهات داخل التطبيق وتخصيص الخصوصية دون تتبّع.',
        'In-app security inbox and privacy-first alert preferences.',
      );
  String get p5NotificationDistinction => t(
        'هذه القائمة توفّر تنبيهات داخل التطبيق ومزامنة عند فتحه أو تحديثه؛ لا توجد إشعارات دفع فورية (Push) في هذا الإصدار.',
        'This inbox provides in-app alerts synced on launch/refresh; remote real-time push notifications are not configured in this release.',
      );
  String get p5InboxTab => t('الوارد', 'Inbox');
  String get p5ControlsTab => t('الإعدادات', 'Controls');
  String get p5PersonalizeTab => t('التخصيص', 'Personalize');
  String get p5InboxEmptyTitle => t('لا توجد تنبيهات في صندوقك حالياً', 'Your security inbox is clear');
  String get p5NotifEnableTitle => t('تفعيل تنبيهات الرادار داخل التطبيق', 'Enable in-app radar alerts');
  String get p5NotifImportantOnly => t('التنبيهات عالية الأهمية فقط', 'High-priority alerts only');
  String get p5NotifQuietHours => t('ساعات الهدوء (22:00 – 07:00)', 'Quiet hours (22:00 – 07:00)');
  String get p5NotifCadenceLabel => t('تكرار الملخّص المقترح', 'Summary cadence');
  String get p5CadenceOff => t('متوقف', 'Off');
  String get p5CadenceDaily => t('يومي', 'Daily');
  String get p5CadenceWeekly => t('أسبوعي', 'Weekly');
  String get p5PersonalizeTitle => t('تخصيص محلي اختياري', 'Optional Local Personalization');
  String get p5PersonalizePrivacyNote => t(
        'تُحفظ اختياراتك محلياً على جهازك فقط ويمكنك مسحها بأي وقت. لا نطلب كلمات مرور ولا نفحص التطبيقات المثبّتة.',
        'Stored locally on your device only and reversible anytime. No passwords, no app scanning.',
      );
  String get p5DeviceOsLabel => t('نظام جهازك (اختياري)', 'Device OS (optional)');
  String get p5InterestsLabel => t('اهتمامات التوعية', 'Awareness interests');
  String get p5ResetPersonalization => t('مسح التخصيص', 'Clear personalization');
  String get p5SourcesTitle => t('المصادر الرسمية المعتمدة', 'Trusted Official Sources');
  String get p5SourcesSubtitle => t(
        'لا يُنشر أي عنصر إلا بعد التحقق التحريري من مصدر رسمي معتمد.',
        'Items are published only after editorial review from allowlisted official sources.',
      );
  String get p5HomeRadarTitle => t('رادار التهديدات الرقمية', 'Cyber Threat Radar');
  String get p5OpenRadarBtn => t('فتح الرادار', 'Open Radar');
  String get p5ProfileRadarTile => t('رادار التهديدات والتنبيهات', 'Threat Radar & Alerts');
  String get p5ProfileRadarSubtitle => t(
        'إدارة تفضيلات التنبيهات داخل التطبيق والتخصيص المحلي.',
        'Manage in-app alert preferences and local personalization.',
      );
  String get p5FilterUnread => t('غير مقروء', 'Unread');
  String get p5FilterSaved => t('المحفوظة', 'Saved');
  String get p5FilterAll => t('الكل', 'All');
  String get p5OfflineEmptyHint => t(
        'يبقى المحتوى المحفوظ ومرصد الاحتيال ومركز أمان المنصات متاحة دون إنترنت.',
        'Cached alerts, Scam Watch, and Platform Safety remain available offline.',
      );

  String p5InterestLabel(String id) => switch (id) {
        'financial' => t('الأمان المالي', 'Financial safety'),
        'jobs' => t('الوظائف الوهمية', 'Job scams'),
        'privacy' => t('الخصوصية الشخصية', 'Personal privacy'),
        'social' => t('أمان منصات التواصل', 'Social media safety'),
        _ => id,
      };

  String p5CategoryLabel(String id) => switch (id) {
        'phishing_social_engineering' => t('التصيّد والهندسة الاجتماعية', 'Phishing & Social Eng.'),
        'account_takeover' => t('الاستيلاء على الحسابات', 'Account Takeover'),
        'financial_fraud' => t('الاحتيال المالي', 'Financial Fraud'),
        'online_blackmail' => t('الابتزاز الإلكتروني', 'Online Blackmail'),
        'digital_harassment' => t('المضايقة الرقمية', 'Digital Harassment'),
        'identity_impersonation' => t('انتحال الهوية', 'Identity Impersonation'),
        'malicious_apps' => t('التطبيقات الضارة', 'Malicious Apps'),
        'privacy_violations' => t('انتهاك الخصوصية', 'Privacy Violations'),
        'device_security' => t('أمان الأجهزة', 'Device Security'),
        'software_vulnerabilities' => t('ثغرات البرامج', 'Software Vulnerabilities'),
        'ai_powered_scams' => t('احتيال الذكاء الاصطناعي', 'AI-Powered Scams'),
        'social_media_threats' => t('تهديدات منصات التواصل', 'Social Media Threats'),
        _ => id,
      };

  String p5SeverityLabel(String id) => switch (id) {
        'critical' => t('حرج', 'Critical'),
        'high' => t('مرتفع', 'High'),
        'moderate' => t('متوسط', 'Moderate'),
        'low' => t('منخفض', 'Low'),
        _ => t('معلوماتي', 'Informational'),
      };

  String p5RelevanceLabel(String id) => switch (id) {
        'highly_relevant' => t('ذو صلة عالية باهتماماتك', 'Highly relevant'),
        'potentially_relevant' => t('قد يهمّك', 'Potentially relevant'),
        _ => t('توعية عامة', 'General awareness'),
      };

  String p5ContentTypeLabel(String id) => switch (id) {
        'verified_advisory' => t('تنبيه رسمي موثّق', 'Verified advisory'),
        'verified_incident' => t('تقرير حادثة موثّق', 'Verified incident'),
        'vulnerability_notice' => t('إشعار ثغرة وتحديث', 'Vulnerability notice'),
        'educational_scenario' => t('سيناريو تعليمي', 'Educational scenario'),
        'corrected_advisory' => t('تنبيه محدّث ومصحّح', 'Corrected advisory'),
        _ => t('إرشاد توعوي', 'Awareness guidance'),
      };

  // Phase 00.1 — Security Remediation & Privacy Controls
  String get cgDisableAuthReason => t(
        'تحقّقي من هويتك لتعطيل قفل CYBER GUARDIAN الحيوي.',
        'Verify your identity to disable CYBER GUARDIAN biometric lock.',
      );
  String get cgRecoveryDisableTitle => t(
        'تعطيل القفل الحيوي للاسترداد؟',
        'Disable biometric lock for recovery?',
      );
  String get cgRecoveryDisableBody => t(
        'البصمة غير متوفرة أو غير مسجلة حالياً على هذا الجهاز. هل تريدين تعطيل القفل الحيوي؟ ستبقى جميع بياناتك وتقدمك محفوظة محلياً بأمان.',
        'Biometrics are currently unavailable or not enrolled on this device. Disable the biometric lock? All local progress and data remain preserved.',
      );
  String get cgPrivacyVeilLabel => t(
        'المحتوى محمي بواسطة CYBER GUARDIAN',
        'Content protected by CYBER GUARDIAN',
      );
  String get basirahSaveConvsTitle => t(
        'حفظ المحادثات محلياً (مشفّر)',
        'Save conversations locally (encrypted)',
      );
  String get basirahSaveConvsSubtitle => t(
        'تُحفظ المحادثات مشفرة بـ AES-256-GCM على جهازك فقط ولا تُرفع لأي سحابة. تعطيل هذا الخيار يمسح المحادثات المحفوظة.',
        'Chats are encrypted with AES-256-GCM on this device only and never synced to the cloud. Turning this off erases saved chats.',
      );
  String get basirahChatDisclosure => t(
        'تُرسل رسالتك عبر HTTPS إلى Google Gemini باستخدام مفتاحك الشخصي.',
        'Messages are sent over HTTPS to Google Gemini using your personal API key.',
      );
  String get basirahRedactDialogTitle => t(
        'تم اكتشاف بيانات حساسة',
        'Sensitive data detected',
      );
  String basirahRedactDialogBody(int count, String kinds) => t(
        'اكتشفنا $count عنصر/عناصر قد تكون حساسة ($kinds) قبل إرسال رسالتك إلى Gemini. يُوصى بإرسال النسخة المنقّحة دون كشف بياناتك الحقيقية:',
        'We detected $count potentially sensitive item(s) ($kinds) before sending to Gemini. We recommend sending the redacted preview instead:',
      );
  String get basirahSendRedactedBtn => t(
        'إرسال النسخة المنقّحة',
        'Send redacted',
      );
  String get basirahExternalLinkTitle => t(
        'فتح رابط خارجي؟',
        'Open external link?',
      );
  String basirahExternalLinkBody(String host) => t(
        'أنتِ على وشك مغادرة CYBERELLE لفتح النطاق التالي:\n$host\nتأكدي من أنه موثوق قبل المتابعة.',
        'You are about to leave CYBERELLE to open:\n$host\nVerify this domain is trustworthy before continuing.',
      );
  String get basirahOpenLinkBtn => t('فتح الرابط', 'Open link');
  String get basirahInvalidImageError => t(
        'تعذّر قبول الصورة: يُسمح فقط بصور JPEG أو PNG سليمة بأبعاد حتى 4096×4096 وحجم لا يتجاوز 2 ميجابايت.',
        'Image rejected: only valid JPEG or PNG images up to 4096×4096 px and 2 MB are allowed.',
      );
  String get playUpdatesManagedNotice => t(
        'يُدار تحديث التطبيق تلقائياً عبر متجر Google Play.',
        'App updates are managed directly through Google Play.',
      );

  // =========================================================================
  // Phase 02 — Privacy-First Authentication, Accounts & Optional Cloud Sync
  // =========================================================================
  String get accountSectionTitle => t('الحساب والمزامنة السحابية', 'Account & Cloud Sync');
  String get accountSectionSubtitle => t(
        'اختياري بالكامل — خصوصيتك أولاً ومحادثات بصيرة تبقى على جهازك فقط.',
        'Fully optional — privacy first; BASIRAH chats stay on your device only.',
      );
  String get accountGuestBadge => t('وضع الضيف (محلي)', 'Guest Mode (Local)');
  String get accountGuestTitle => t('تصفّحين بأمان دون حساب', 'Browsing safely without an account');
  String get accountGuestBody => t(
        'جميع الدروس وأدوات الحماية وCyber SOS متاحة بالكامل دون تسجيل. يمكنكِ إنشاء حساب اختياري لمزامنة تقدّمكِ التعليمي بين أجهزتكِ.',
        'All lessons, protection tools, and Cyber SOS work fully without signing up. Create an optional account to sync learning progress across devices.',
      );
  String get accountSignInCta => t('تسجيل الدخول أو إنشاء حساب', 'Sign In or Create Account');
  String get accountManageCta => t('إدارة الحساب والمزامنة', 'Manage Account & Sync');
  String get accountVerifiedBadge => t('موثّق', 'Verified');
  String get accountUnverifiedBadge => t('بانتظار توثيق البريد', 'Email Unverified');
  String get authContinueGuest => t('المتابعة كضيف دون حساب', 'Continue as Guest');
  String get authTabSignIn => t('تسجيل الدخول', 'Sign In');
  String get authTabSignUp => t('إنشاء حساب', 'Create Account');
  String get authEmailLabel => t('البريد الإلكتروني', 'Email address');
  String get authPasswordLabel => t('كلمة المرور', 'Password');
  String get authConfirmPasswordLabel => t('تأكيد كلمة المرور', 'Confirm password');
  String get authDisplayNameLabel => t('الاسم المستعار (اختياري)', 'Pseudonymous display name (optional)');
  String get authForgotPassword => t('نسيتِ كلمة المرور؟', 'Forgot password?');
  String get authResetTitle => t('استعادة كلمة المرور', 'Reset password');
  String get authResetBody => t(
        'أدخلي بريدكِ الإلكتروني لإرسال رابط إعادة تعيين كلمة المرور.',
        'Enter your email address to receive a password reset link.',
      );
  String get authResetSentMsg => t(
        'إذا كان هناك حساب مرتبط بهذا البريد الإلكتروني، فقد تم إرسال رابط إعادة التعيين.',
        'If an account exists for this email, a password reset link has been sent.',
      );
  String get authSendResetBtn => t('إرسال رابط الاستعادة', 'Send reset link');
  String get authGoogleSignInBtn => t('المتابعة باستخدام Google', 'Continue with Google');
  String get authUnconfiguredNotice => t(
        'الحسابات السحابية غير متاحة في هذه النسخة أو دون اتصال. وضع الضيف يعمل بالكامل.',
        'Cloud accounts are unavailable on this build or offline. Guest Mode remains fully available.',
      );
  String get authPasswordMismatch => t('كلمتا المرور غير متطابقتين.', 'Passwords do not match.');
  String get authAgeGateTitle => t('التحقق المحايد من العمر', 'Neutral Age Check');
  String get authAgeGateBody => t(
        'إنشاء حساب سحابي اختياري متاح لمن بلغن 18 عاماً فأكثر. لا نحفظ سنة أو تاريخ الميلاد أبداً.',
        'Optional cloud account registration is available for adults aged 18+. We never store your birth year or birth date.',
      );
  String get authBirthYearLabel => t('سنة الميلاد (مثال: 1998)', 'Birth year (e.g., 1998)');
  String get authBirthdayPassedLabel => t(
        'أتممتُ عيد ميلادي لهذا العام',
        'My birthday has already passed this year',
      );
  String get authAgeCheckContinue => t('التحقق والمتابعة', 'Verify & Continue');
  String get authAgeIneligibleTitle => t('وضع الضيف مفتوح لكِ بالكامل', 'Full Guest Mode stays open');
  String get authAgeIneligibleBody => t(
        'الحسابات السحابية متاحة حالياً لعمر 18+ لحماية خصوصية القُصّر. يمكنكِ متابعة استخدام جميع الدروس وأدوات الحماية وCyber SOS محلياً دون أي جمع بيانات.',
        'Cloud accounts are currently limited to ages 18+ to protect minors\' privacy. You can keep using all lessons, protection tools, and Cyber SOS locally with zero data collection.',
      );
  String get authPrivacyFootnote => t(
        'لا نطلب أو نخزّن النوع الاجتماعي أو تاريخ الميلاد أو جهات الاتصال الموثوقة في السحابة.',
        'We never ask for or store gender, birth dates, or trusted contacts in the cloud.',
      );

  String authErrorMessage(String code) => switch (code) {
        'unconfigured' => authUnconfiguredNotice,
        'offline' => t('تعذّر الاتصال بالإنترنت. حاولي مجدداً لاحقاً.', 'No internet connection. Please try again later.'),
        'invalidCredentials' => t('البريد الإلكتروني أو كلمة المرور غير صحيحة.', 'Invalid email or password.'),
        'invalidEmail' => t('صيغة البريد الإلكتروني غير صحيحة.', 'Please enter a valid email address.'),
        'weakPassword' => t('استخدمي كلمة مرور من 8 أحرف على الأقل.', 'Use a password with at least 8 characters.'),
        'emailAlreadyInUse' => t(
            'تعذّر إتمام التسجيل بهذا البريد. جرّبي تسجيل الدخول أو استعادة كلمة المرور.',
            'Unable to complete registration with this email. Try signing in or resetting your password.',
          ),
        'tooManyRequests' => t('محاولات كثيرة متتالية. انتظري قليلاً ثم حاولي مجدداً.', 'Too many attempts. Please wait a moment and try again.'),
        'requiresRecentLogin' => t('يتطلب هذا الإجراء إعادة تأكيد هويتكِ أولاً.', 'Please re-verify your identity before continuing.'),
        'userDisabled' => t('تم تعطيل هذا الحساب.', 'This account has been disabled.'),
        'operationNotAllowed' => t('طريقة الدخول هذه غير مفعّلة حالياً.', 'This sign-in method is currently unavailable.'),
        'accountExistsWithDifferentCredential' => t(
            'هذا البريد مسجّل بطريقة دخول مختلفة.',
            'This email is registered with a different sign-in method.',
          ),
        'googleCancelled' => t('تم إلغاء تسجيل الدخول عبر Google.', 'Google Sign-In was cancelled.'),
        'googleUnavailable' => t('تسجيل الدخول عبر Google غير متاح حالياً.', 'Google Sign-In is currently unavailable.'),
        'ageIneligible' => authAgeIneligibleBody,
        _ => t('حدث خطأ غير متوقع. حاولي مرة أخرى.', 'Something went wrong. Please try again.'),
      };

  // Migration Preview
  String get migrationTitle => t('معاينة نقل البيانات الاختيارية', 'Optional Data Migration Preview');
  String get migrationSubtitle => t(
        'اختاري ما يُنقل إلى حسابكِ السحابي قبل رفع أي بيانات.',
        'Choose what transfers to your cloud account before anything is uploaded.',
      );
  String get migrationTier2Heading => t('بيانات تعليمية مؤهلة للنقل (Tier 2)', 'Eligible Learning Data (Tier 2)');
  String get migrationTier1Heading => t('تبقى على جهازكِ فقط ولا تُرفع أبداً (Tier 1)', 'Stays Device-Only — Never Uploaded (Tier 1)');
  String get migrationTier1Items => t(
        'محادثات بصيرة AI · مفتاح Gemini API · سجل التحليلات · ملاحظات Cyber SOS · جهة الاتصال الموثوقة · قفل البصمة ومفاتيح التشفير',
        'BASIRAH AI chats · Gemini API key · Analysis history · Cyber SOS notes · Trusted contact · Biometric lock & encryption keys',
      );
  String get migrationMergeBtn => t('دمج وتفعيل المزامنة السحابية', 'Merge & Enable Cloud Sync');
  String get migrationCloudOnlyBtn => t('استخدام بيانات السحابة فقط', 'Use Cloud Data Only');
  String get migrationNoSyncBtn => t('الدخول دون مزامنة سحابية', 'Sign In Without Cloud Sync');
  String get migrationFailedBanner => t(
        'تعذّر إتمام النقل الآن. جميع بياناتكِ المحلية محفوظة بأمان ويمكنكِ المحاولة مجدداً.',
        'Migration could not complete. All local data remains safely preserved — you can retry.',
      );
  String migrationStatCompleted(int n) => isAr ? '$n درس مكتمل' : '$n completed lessons';
  String migrationStatBookmarks(int n) => isAr ? '$n محفوظات' : '$n bookmarks';
  String migrationStatStories(int n) => isAr ? '$n قصة مقروءة' : '$n read stories';
  String migrationStatXp(int n) => '$n XP';
  String migrationStatAchievements(int n) => isAr ? '$n إنجاز' : '$n achievements';
  String migrationStatThreatSaved(int n) => isAr ? '$n تنبيه محفوظ' : '$n saved alerts';

  // Account Center & Sync
  String get accountSyncToggleTitle => t('المزامنة السحابية الاختيارية', 'Optional Cloud Sync');
  String get accountSyncToggleSubtitle => t(
        'مزامنة الدروس والمحفوظات وXP والطوابع عبر أجهزتكِ فقط.',
        'Sync only lessons, bookmarks, XP, and themes across your devices.',
      );
  String get accountSyncNowBtn => t('مزامنة الآن', 'Sync Now');
  String accountSyncStatusLabel(String status) => switch (status) {
        'idle' => t('متصل ومحدّث', 'Up to date'),
        'syncing' => t('جارٍ المزامنة...', 'Syncing...'),
        'offline' => t('غير متصل — محفوظ محلياً', 'Offline — saved locally'),
        'error' => t('تعذّرت آخر مزامنة', 'Last sync failed'),
        _ => t('متوقفة', 'Off'),
      };
  String get accountVerifyEmailBanner => t(
        'يرجى توثيق بريدكِ الإلكتروني لتعزيز أمان حسابكِ.',
        'Please verify your email address to secure your account.',
      );
  String get accountResendVerification => t('إعادة إرسال رابط التوثيق', 'Resend verification');
  String get accountRefreshStatus => t('تحديث الحالة', 'Refresh status');
  String get accountVerificationSentSnack => t(
        'تم إرسال رابط التوثيق إلى بريدكِ الإلكتروني.',
        'Verification email sent.',
      );
  String get accountChangePasswordTitle => t('تغيير كلمة المرور', 'Change Password');
  String get accountCurrentPasswordLabel => t('كلمة المرور الحالية', 'Current password');
  String get accountNewPasswordLabel => t('كلمة المرور الجديدة', 'New password');
  String get accountPasswordChangedSnack => t('تم تحديث كلمة المرور بنجاح.', 'Password updated successfully.');
  String get accountExportDataTitle => t('تصدير بياناتي (BackupCodec v2)', 'Export My Data (BackupCodec v2)');
  String get accountExportDataSubtitle => t(
        'تصدير البيانات التعليمية والطوابع فقط دون أي أسرار محلية.',
        'Exports learning progress and themes only — excludes all local secrets.',
      );
  String get accountLogoutBtn => t('تسجيل الخروج الآمن', 'Secure Sign Out');
  String get accountLogoutDialogTitle => t('تسجيل الخروج؟', 'Sign out?');
  String get accountLogoutDialogBody => t(
        'سيُمسح التخزين المؤقت لهذا الحساب وتعودين إلى وضع الضيف الآمن.',
        'This account\'s local cache will be cleared and you will return to Guest Mode.',
      );
  String get accountAlsoClearTier1Label => t(
        'مسح بيانات بصيرة AI وCyber SOS المحلية أيضاً (موصى به للأجهزة المشتركة)',
        'Also erase local BASIRAH AI & Cyber SOS data (recommended for shared devices)',
      );
  String get accountDeleteTitle => t('حذف الحساب نهائياً', 'Delete Account Permanently');
  String get accountDeleteSubtitle => t(
        'يحذف بياناتكِ السحابية الأربع وحساب الدخول نهائياً بعد تأكيد هويتكِ.',
        'Permanently deletes your 4 cloud documents and login account after re-authentication.',
      );
  String get accountDeleteConfirmBtn => t('تأكيد الحذف النهائي', 'Confirm Permanent Deletion');
  String get accountDeleteReauthHint => t(
        'أدخلي كلمة المرور الحالية لتأكيد حذف الحساب.',
        'Enter your current password to confirm account deletion.',
      );
  String get accountDeletePartialFailure => t(
        'تم حذف بياناتكِ السحابية، لكن تعذّر حذف حساب الدخول الآن. أعيدي تأكيد هويتكِ لإكمال الحذف.',
        'Your cloud data was removed, but login deletion could not finish yet. Please re-authenticate to complete deletion.',
      );
  String get accountDeletedSnack => t(
        'تم حذف الحساب وبياناته السحابية بنجاح.',
        'Account and cloud data deleted.',
      );

  // ==================== Phase 03: Personalized Onboarding & Adaptive Visuals ====================
  String get obWelcomeTitle => t(
        'مرحباً بك في CYBERELLE',
        'Welcome to CYBERELLE',
      );
  String get obWelcomeBody => t(
        'عالمك الرقمي أكثر أماناً، ووعيك هو قوتك.\nابدأ رحلتك في عالم الأمن السيبراني، وتعلّم كيف تحمي نفسك وخصوصيتك الرقمية.',
        'Your digital safety starts with awareness.\nLearn, recognize digital threats, and protect your privacy with confidence.',
      );
  String get obGetStarted => t('ابدأ رحلتك', 'Get Started');
  String get obLanguageLabel => t('اللغة', 'Language');
  String get obBack => t('رجوع', 'Back');
  String obStepOf(int current, int total) => t(
        'الخطوة $current من $total',
        'Step $current of $total',
      );

  // Personalization step (RAM-only temporary cue)
  String get obPersonalizeTitle => t('اختر تجربتك الخاصة', 'Make CYBERELLE yours');
  String get obPersonalizeSubtitle => t(
        'خصص مظهر التطبيق بما يناسب ذوقك. يمكنك تغييره في أي وقت.',
        'Choose a visual experience that suits your style. You can change it anytime.',
      );
  String get obPersonalizePrivacyNote => t(
        'اختيار مؤقت داخل الذاكرة فقط لاقتراح الثيمات والرسوم — لا يُحفظ كبيانات هوية أو جنس، ولا يُرسل لأي خادم.',
        'Temporary in-memory cue for visual recommendations only — never saved as gender or sent to any server.',
      );
  String get obChoiceYouthTitle => t('شاب', 'Youth');
  String get obChoiceYouthSubtitle => t(
        'طابع بصري تقني داكن مع صور توعوية حديثة',
        'Modern dark-tech visual style & editorial artwork',
      );
  String get obChoiceFeminineTitle => t('شابة', 'Feminine');
  String get obChoiceFeminineSubtitle => t(
        'هوية CYBERELLE الأصلية بألوان متدرجة أنيقة',
        'Classic CYBERELLE art & soft gradients',
      );
  String get obChoiceManualTitle => t('أختار بنفسي', 'Choose Manually');
  String get obChoiceManualSubtitle => t(
        'تخصيص محايد ووصول فوري إلى جميع الثيمات الـ 20',
        'Neutral start with direct access to all 20 themes',
      );
  String get obSameFeaturesNote => t(
        'نفس المحتوى التعليمي وأدوات الحماية للجميع دون أي قيود.',
        'Identical learning content and protection tools for everyone.',
      );

  // Intro & Theme recommendations step
  String get obIntroYouthTitle => t(
        'أمانك الرقمي يبدأ من وعيك',
        'Your digital safety starts with awareness',
      );
  String get obIntroYouthBody => t(
        'تعلّم كيف تكتشف الاحتيال، وتحمي حساباتك، وتتصفح بثقة.',
        'Learn how to spot scams, secure your accounts, and browse with confidence.',
      );
  String get obIntroFeminineTitle => t('وعيك هو قوتك', 'Awareness is your power');
  String get obIntroFeminineBody => t(
        'احمي خصوصيتك، واكتشفي المخاطر الرقمية، وابدئي رحلتك بثقة.',
        'Protect your privacy, spot digital risks, and start your journey with confidence.',
      );
  String get obIntroManualTitle => t(
        'صمّم مساحة الحماية الخاصة بك',
        'Design your own protection space',
      );
  String get obIntroManualBody => t(
        'اختر الثيم المفضل لديك من بين 20 ثيماً احترافياً — يمكنك التبديل في أي وقت.',
        'Pick your favorite look from 20 crafted themes — switch anytime.',
      );
  String get obRecommendedThemesTitle => t(
        'ثيمات مقترحة لك',
        'Recommended for you',
      );
  String get obViewAllThemes => t('عرض جميع الثيمات (20)', 'View All Themes (20)');
  String get obShowRecommended => t(
        'عرض المقترحة فقط',
        'Show Recommended Only',
      );

  // Avatar step
  String get obAvatarTitle => t('اختر رمزك الاختياري', 'Choose an optional avatar');
  String get obAvatarSubtitle => t(
        'رموز توضيحية محايدة للأمن السيبراني — لا نطلب صورك الشخصية ولا إذن الكاميرا.',
        'Illustrated cybersecurity badges — no personal photos or camera permission needed.',
      );
  String get obAvatarSkip => t('استخدام الشعار الافتراضي', 'Use default logo');
  String get obAvatarSelectedLabel => t('مختار', 'Selected');

  // Account & Privacy step
  String get obAccountTitle => t('احفظ تقدمك أو تابع كضيف', 'Save progress or stay guest');
  String get obAccountSubtitle => t(
        'يمكنك استخدام كامل المحتوى المحلي دون حساب، أو تسجيل الدخول لمزامنة التقدم التعليمي اختيارياً.',
        'Use every local feature without an account, or sign in to optionally sync learning progress.',
      );
  String get obCreateAccountBtn => t('إنشاء حساب', 'Create Account');
  String get obSignInBtn => t('تسجيل الدخول', 'Sign In');
  String get obContinueGuestBtn => t('المتابعة كضيف', 'Continue as Guest');
  String get obSignedInReady => t('أنت مسجّل الدخول الآن', 'You are signed in');
  String get obPrivacyCardTitle => t('الخصوصية أولاً دائماً', 'Privacy First, Always');
  String get obPrivacyPointLocal => t(
        'تبقى محادثات بصيرة AI ومفاتيح API وحوادث Cyber SOS على جهازك فقط.',
        'BASIRAH AI chats, API keys, and Cyber SOS incidents stay device-only.',
      );
  String get obPrivacyPointNoGender => t(
        'لا نحفظ بيانات الجنس ولا نجمع صوراً شخصية أو صلاحيات غير لازمة.',
        'No gender stored, no personal photos collected, and zero unnecessary permissions.',
      );
  String get obPrivacyPointOptionalSync => t(
        'المزامنة السحابية اختيارية بالكامل للتقدم التعليمي والإعدادات غير الحساسة فقط.',
        'Cloud sync is strictly opt-in for non-sensitive learning progress and themes.',
      );
  String get obAuthCancelledNote => t(
        'تم إلغاء تسجيل الدخول — يمكنك المتابعة كضيف أو المحاولة لاحقاً.',
        'Sign-in cancelled — you can continue as a guest or try again later.',
      );

  // Completion step
  String get obCompletionTitle => t(
        'أنت الآن جاهز لرحلتك الرقمية',
        'Your digital safety journey begins now',
      );
  String get obCompletionBody => t(
        'تعلّم، اكتشف المخاطر، واجعل وعيك خط دفاعك الأول.',
        'Learn, spot threats, and make awareness your first line of defense.',
      );
  String get obLaunchNow => t('انطلق الآن', 'Launch Now');
  String get obSummaryLanguage => t('اللغة', 'Language');
  String get obSummaryTheme => t('الثيم', 'Theme');
  String get obSummaryAvatar => t('الرمز', 'Avatar');
  String get obSummaryMode => t('الوضع', 'Mode');
  String get obSummaryGuest => t('ضيف محلي', 'Local Guest');
  String get obSummaryAccount => t('حساب مسجّل', 'Signed In');
  String get obSummaryDefaultLogo => t('شعار CYBERELLE', 'CYBERELLE Logo');

  // Adaptive in-app headers
  String get adaptiveHomeEyebrow => t('الوعي خط الدفاع الأول', 'Awareness First');
  String get adaptiveHomeYouthTitle => t(
        'احمِ عالمك الرقمي بثقة',
        'Protect Your Digital World',
      );
  String get adaptiveHomeYouthSubtitle => t(
        'خطوات عملية لاكتشاف الاحتيال وحماية حساباتك اليوم.',
        'Practical steps to spot scams and harden your accounts today.',
      );
  String get adaptiveProtectionIntroTitle => t(
        'مدخل توعوي لحماية هاتفك وحساباتك',
        'Educational Guide to Device & Account Safety',
      );
  String get adaptiveProtectionIntroSubtitle => t(
        'رسوم توضيحية للتوعية فقط — لا تفحص حالة أمان جهازك تلقائياً.',
        'Awareness artwork only — does not automatically scan your device.',
      );
  String get adaptiveLearningCoverEyebrow => t('مسار التعلّم الذكي', 'Guided Learning');
  String get adaptiveLearningCoverTitle => t(
        'طوّر مهاراتك في الأمن السيبراني',
        'Build Real Cybersecurity Skills',
      );
  String get adaptiveLearningCoverSubtitle => t(
        'مسارات تفاعلية متدرجة من الأساسيات حتى الحماية المتقدمة.',
        'Step-by-step pathways from fundamentals to advanced safety.',
      );

  // Settings personalization entry
  String get settingsPersonalizeTitle => t(
        'تخصيص التجربة والمظهر',
        'Personalize Experience',
      );
  String get settingsPersonalizeSubtitle => t(
        'أعد اختيار الأسلوب البصري والرمز الاختياري دون مسح تقدمك.',
        'Revisit visual recommendations and optional avatar without resetting progress.',
      );
  String get settingsAvatarPickerTitle => t('الرمز الشخصي الاختياري', 'Optional Avatar Badge');

  // ==================== Phase 04 M7: Dynamic Publishing ====================
  String get pubFeedTitle => t('مكتبة النشر والتوعية', 'Published Updates');
  String get pubFeedSubtitle => t(
        'مقالات وقصص وتنبيهات منشورة من فريق CYBERELLE.',
        'Articles, stories, and security alerts published by CYBERELLE.',
      );
  String get pubHomeSectionTitle => t('أحدث المنشورات', 'Latest Publications');
  String get pubHomeViewAll => t('عرض الكل', 'View All');
  String get pubSearchHint => t(
        'ابحث في المقالات والقصص والتنبيهات…',
        'Search articles, stories & alerts…',
      );
  String get pubFilterAll => t('الكل', 'All');
  String get pubFilterArticles => t('مقالات', 'Articles');
  String get pubFilterStories => t('قصص', 'Stories');
  String get pubFilterAlerts => t('تنبيهات', 'Alerts');
  String get pubFilterSaved => t('المحفوظة', 'Saved');
  String get pubFilterPublished => t('المنشورة', 'Published');
  String get pubFilterOfflineGuides => t('الأدلة المحلية', 'Offline Guides');
  String get pubFeaturedBadge => t('مميز', 'Featured');
  String get pubPublishedBadge => t('منشور', 'Published');
  String get pubOfflineGuideBadge => t('دليل محلي', 'Offline Guide');
  String get pubSeverityInfo => t('معلومة أمنية', 'Advisory');
  String get pubSeverityWarning => t('تحذير مهم', 'Warning');
  String get pubSeverityCritical => t('تنبيه عاجل', 'Critical Alert');
  String get pubOfflineBanner => t(
        'أنت غير متصل بالإنترنت — تُعرض آخر نسخة محفوظة محلياً.',
        'You are offline — showing your last saved local copy.',
      );
  String get pubOfflineEmptyBanner => t(
        'أنت غير متصل بالإنترنت — اتصل لتحميل التحديثات الجديدة. تبقى الدروس والأدلة المحلية متاحة دائماً.',
        'You are offline — connect to load new updates. Built-in lessons and guides remain available.',
      );
  String get pubVideoBadge => t('فيديو', 'Video');
  String get pubErrorGeneric => t(
        'تعذر تحميل المنشورات الآن. حاول مرة أخرى.',
        'Could not load published content right now. Please retry.',
      );
  String get pubErrorPermission => t(
        'ليست لديك صلاحية للوصول إلى هذا المحتوى.',
        'You do not have permission to view this content.',
      );
  String get pubErrorSessionExpired => t(
        'انتهت صلاحية الجلسة. سجّل الدخول مجدداً أو تابع كضيف.',
        'Your session expired. Sign in again or continue as guest.',
      );
  String get pubEmptyTitle => t('لا توجد منشورات حالياً', 'No published posts yet');
  String get pubEmptySubtitle => t(
        'ستظهر المقالات والتنبيهات الجديدة هنا فور نشرها. تبقى جميع الدروس والأدلة المحلية متاحة دائماً.',
        'New articles and alerts will appear here when published. All offline lessons and guides remain available.',
      );
  String get pubEmptySavedTitle => t('لا توجد منشورات محفوظة بعد', 'No saved posts yet');
  String get pubEmptyFilteredTitle => t('لا توجد نتائج مطابقة', 'No matching posts');
  String get pubDisabledTitle => t('النشر الديناميكي متوقف مؤقتاً', 'Dynamic publishing paused');
  String get pubLoadMore => t('تحميل المزيد', 'Load more');
  String get pubLoadingMore => t('جارٍ تحميل المزيد…', 'Loading more…');
  String get pubRetry => t('إعادة المحاولة', 'Retry');
  String get pubResetFilters => t('إعادة ضبط الفلاتر', 'Reset filters');
  String get pubByAuthorPrefix => t('بقلم', 'By');
  String get pubPublishedOn => t('نُشر في', 'Published');
  String get pubRelatedTitle => t('منشورات ذات صلة', 'Related Posts');
  String get pubGalleryTitle => t('معرض الصور', 'Image Gallery');
  String get pubVideoPlayLabel => t('تشغيل الفيديو', 'Play video');
  String get pubVideoLoading => t('جارٍ تجهيز الفيديو…', 'Preparing video…');
  String get pubVideoError => t(
        'تعذر تشغيل الفيديو داخل التطبيق. يمكنك إعادة المحاولة أو فتحه خارجياً.',
        'Could not play video in-app. Retry or open safely in your browser.',
      );
  String get pubVideoOpenExternal => t('فتح الفيديو خارجياً', 'Open video externally');
  String get pubMediaUnavailable => t('تعذر تحميل الصورة', 'Image unavailable');
  String get pubPrivateMediaLocked => t(
        'وسائط محمية — سجّل الدخول بحساب مصرح له للعرض.',
        'Protected media — sign in with an authorized account to view.',
      );
  String get pubPrivateMediaDenied => t(
        'ليس لديك إذن للوصول إلى هذا الملف الخاص.',
        'You are not authorized to access this private asset.',
      );
  String get pubShareTitle => t('مشاركة المنشور', 'Share Post');
  String get pubCopyText => t('نسخ الملخص والرابط', 'Copy summary & link');
  String get pubCopyLink => t('نسخ الرابط فقط', 'Copy link only');
  String get pubCopiedSnack => t('تم النسخ إلى الحافظة.', 'Copied to clipboard.');
  String get pubOpenLink => t('فتح الرابط', 'Open link');
  String get pubNewStoriesSection => t('قصص منشورة جديدة', 'Newly Published Stories');
  String get pubCuratedStoriesSection => t('قصص واقعية مختارة', 'Curated Real-World Stories');
  String get pubDynamicArticlesSection => t('مقالات منشورة حديثاً', 'Latest Published Articles');
  String get pubOfflineGuidesSection => t('الأدلة المحلية الكاملة', 'Built-in Offline Guides');
  String get pubExploreFullFeed => t('تصفّح كل المنشورات', 'Explore full feed');
  String get pubWarningLabel => t('تنبيه أمني', 'Security Warning');
  String get pubCategoriesLabel => t('التصنيفات', 'Categories');
  String get pubTagsLabel => t('الوسوم', 'Tags');

  // =========================================================================
  // Phase 04 M8 — Smart Notifications, Language Topics & Public Inbox
  // =========================================================================
  String get m8NotifTitle => t('الإشعارات الذكية والتنبيهات', 'Smart Notifications & Alerts');
  String get m8NotifSubtitle => t(
        'إشعارات اختيارية حسب لغتك وفئاتك دون أي تتبع أو بيانات خاصة.',
        'Optional alerts tailored to your language and topics with zero tracking or PII.',
      );
  String get m8NotifSettingsTitle => t('إعدادات الإشعارات', 'Notification Preferences');
  String get m8NotifInboxTitle => t('صندوق الإشعارات العامة', 'Public Notification Inbox');
  String get m8NotifOpenInbox => t('فتح صندوق الإشعارات', 'Open Notification Inbox');
  String get m8OptInHeroTitle => t(
        'ابقي مطلعة على التنبيهات الأمنية المهمة',
        'Stay Informed About Important Security Alerts',
      );
  String get m8OptInHeroBody => t(
        'نرسل فقط تنبيهات التوعية والمقالات الجديدة والتحذيرات الأمنية العامة بلغة التطبيق. يمكنك إيقافها أو تعديل الفئات في أي وقت.',
        'We only send public awareness posts, advisories, and announcements in your app language. Disable or customize categories anytime.',
      );
  String get m8EnableBtn => t('تفعيل الإشعارات', 'Enable Notifications');
  String get m8StatusAuthorized => t('مفعّلة', 'Enabled');
  String get m8StatusDenied => t('الإذن مرفوض', 'Permission Denied');
  String get m8StatusUnavailable => t('غير متاحة محلياً', 'Unavailable Offline');
  String get m8StatusNotDetermined => t('لم يُطلب الإذن بعد', 'Not Enabled Yet');
  String get m8MasterSwitchTitle => t('استقبال إشعارات الدفع', 'Receive Push Notifications');
  String get m8MasterSwitchSubtitle => t(
        'اختياري بالكامل — يعمل التطبيق بشكل طبيعي دون تفعيل الإشعارات.',
        'Fully optional — every feature works normally without push notifications.',
      );
  String get m8CatNewPosts => t('المقالات والمواد التوعوية الجديدة', 'New Awareness Posts');
  String get m8CatNewPostsSub => t(
        'أدلة حماية ومقالات وقصص منشورة حديثاً.',
        'Newly published protection guides, articles, and stories.',
      );
  String get m8CatSecurityAlerts => t('التنبيهات والتحذيرات الأمنية', 'Security Alerts & Advisories');
  String get m8CatSecurityAlertsSub => t(
        'تحذيرات عاجلة عن التصيد والاحتيال والثغرات المؤثرة.',
        'Urgent advisories about phishing, scams, and critical updates.',
      );
  String get m8CatAnnouncements => t('إعلانات المنصة العامة', 'Platform Announcements');
  String get m8CatAnnouncementsSub => t(
        'أخبار عامة وتحديثات مهمة لمنصة CYBERELLE.',
        'General updates and announcements for CYBERELLE.',
      );
  String get m8TopicsHeading => t('مواضيع الاشتراك النشطة', 'Active Language Topics');
  String get m8TopicsEmpty => t(
        'لا توجد مواضيع نشطة حالياً.',
        'No active topic subscriptions right now.',
      );
  String get m8PrivacyFootnote => t(
        'مواضيع الإشعارات عامة وتعتمد فقط على اللغة والفئات المختارة — لا تتضمن أبداً محادثات بصيرة أو جهات الاتصال أو النوع الاجتماعي أو البريد الإلكتروني.',
        'Notification topics are strictly public and based only on language and chosen categories — never BASIRAH chats, contacts, gender, or email.',
      );
  String get m8DeniedHint => t(
        'تم رفض إذن الإشعارات من النظام. يمكنك إعادة تفعيله من إعدادات الجهاز متى أردت، كما يمكنك تصفح صندوق الإشعارات العامة داخل التطبيق.',
        'System notification permission is denied. Re-enable it anytime in device settings, or browse the public inbox right inside the app.',
      );
  String get m8InboxEmptyTitle => t('صندوق الإشعارات فارغ حالياً', 'No Notifications Yet');
  String get m8InboxEmptySub => t(
        'ستظهر التنبيهات الأمنية والإعلانات المنشورة هنا فور وصولها.',
        'Published security advisories and announcements will appear here.',
      );
  String get m8InboxOfflineBanner => t(
        'أنت غير متصل — تُعرض آخر الإشعارات المحفوظة محلياً.',
        'You are offline — showing the last locally saved announcements.',
      );
  String get m8InboxErrorBanner => t(
        'تعذر تحديث صندوق الإشعارات حالياً.',
        'Could not refresh the notification inbox right now.',
      );
  String get m8InboxMarkAllRead => t('تحديد الكل كمقروء', 'Mark all read');
  String m8InboxUnreadCount(int count) => isAr
      ? '$count غير مقروء'
      : '$count unread';
  String get m8PostUnavailableSnack => t(
        'المنشور المرتبط غير متاح حالياً أو تمت أرشفته.',
        'The linked post is currently unavailable or archived.',
      );
  String get m8BannerDismiss => t('إغلاق', 'Dismiss');
  String get m8BannerOpen => t('عرض', 'Open');

  // Phase 04 M10-A — Centralized Service Capability Status Labels
  String get m10StatusAvailable => t('متاح', 'Available');
  String get m10StatusTempUnavailable =>
      t('غير متاح مؤقتاً', 'Temporarily unavailable');
  String get m10StatusAwaitingConfig =>
      t('بانتظار الإعداد', 'Awaiting configuration');
  String get m10StatusOffline => t('غير متصل بالإنترنت', 'Offline');
  String get m10StatusFailed => t('تعذر الاتصال', 'Unavailable');
}
