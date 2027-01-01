import 'package:flutter/material.dart';

import 'protection_models.dart';

/// The 6 Protection Categories and their transparent default score weights.
class ProtectionCategoriesCatalog {
  const ProtectionCategoriesCatalog._();

  static const List<ProtectionCategory> all = [
    ProtectionCategory(
      id: ProtectionCategoryId.accountSecurity,
      order: 1,
      defaultWeight: 25,
      icon: Icons.key_rounded,
      titleAr: 'أمان الحسابات',
      titleEn: 'Account Security',
      descriptionAr: 'كلمات المرور، المصادقة الثنائية، الجلسات النشطة وتأمين البريد.',
      descriptionEn: 'Passwords, 2FA, active sessions, and primary email security.',
      linkedSectionSlugs: ['authentication', 'email'],
    ),
    ProtectionCategory(
      id: ProtectionCategoryId.deviceProtection,
      order: 2,
      defaultWeight: 20,
      icon: Icons.smartphone_rounded,
      titleAr: 'حماية الجهاز',
      titleEn: 'Device Protection',
      descriptionAr: 'قفل الشاشة، تحديثات النظام، التطبيقات، الصلاحيات، واستعادة الجهاز.',
      descriptionEn: 'Screen lock, OS updates, apps, permissions, and device recovery.',
      linkedSectionSlugs: ['mobile-devices', 'physical-security'],
    ),
    ProtectionCategory(
      id: ProtectionCategoryId.privacyProtection,
      order: 3,
      defaultWeight: 20,
      icon: Icons.visibility_off_outlined,
      titleAr: 'حماية الخصوصية',
      titleEn: 'Privacy Protection',
      descriptionAr: 'الموقع، الكاميرا والميكروفون، جهات الاتصال، التتبع، وخصوصية المتصفح.',
      descriptionEn: 'Location, camera/mic, contacts, tracking, and browser privacy.',
      linkedSectionSlugs: ['web-browsing', 'smart-home'],
    ),
    ProtectionCategory(
      id: ProtectionCategoryId.socialMediaSafety,
      order: 4,
      defaultWeight: 15,
      icon: Icons.public_rounded,
      titleAr: 'سلامة التواصل الاجتماعي',
      titleEn: 'Social Media Safety',
      descriptionAr: 'خصوصية الحسابات، المتابعون، الظهور العام، الإشارات والمنشورات.',
      descriptionEn: 'Account privacy, followers, visibility, tagging, and public info.',
      linkedSectionSlugs: ['social-media'],
    ),
    ProtectionCategory(
      id: ProtectionCategoryId.backupRecovery,
      order: 5,
      defaultWeight: 10,
      icon: Icons.cloud_done_outlined,
      titleAr: 'النسخ الاحتياطي والاسترداد',
      titleEn: 'Backup and Recovery',
      descriptionAr: 'النسخ المشفرة، طرق الاسترداد، حفظ الرموز، وفهم خطوات الاستعادة.',
      descriptionEn: 'Secure backups, recovery options, backup codes, and procedures.',
      linkedSectionSlugs: ['personal-computers', 'personal-finance'],
    ),
    ProtectionCategory(
      id: ProtectionCategoryId.safeCommunication,
      order: 6,
      defaultWeight: 10,
      icon: Icons.forum_outlined,
      titleAr: 'سلامة التواصل',
      titleEn: 'Safe Communication',
      descriptionAr: 'كشف الروابط المشبوهة، التحقق من المرسلين، وحماية رموز التحقق.',
      descriptionEn: 'Suspicious links, sender verification, and protecting OTP codes.',
      linkedSectionSlugs: ['messaging', 'human-aspect', 'networks'],
    ),
  ];

  static ProtectionCategory byId(ProtectionCategoryId id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return all.first;
  }
}

/// Complete 32-item personal digital safety checklist mapped to real educational
/// sections in `nexaryx_bundle.json`. Zero automated device scanning is claimed.
class DigitalSafetyChecklistCatalog {
  const DigitalSafetyChecklistCatalog._();

  static const List<SecurityChecklistItem> all = [
    // 1. Account Security (6)
    SecurityChecklistItem(
      id: 'acc_unique_passwords',
      categoryId: ProtectionCategoryId.accountSecurity,
      titleAr: 'استخدام كلمات مرور قوية وفريدة',
      titleEn: 'Use strong, unique passwords',
      explanationAr: 'لكل حساب مهم كلمة مرور مختلفة وطويلة يصعب تخمينها أو تسريبها عبر حساب آخر.',
      explanationEn: 'Each important account uses a distinct, long password that cannot cascade from another breach.',
      importanceAr: 'تكرار كلمة المرور يجعل تسريب موقع واحد يفتح باب الاختراق لكل حساباتك.',
      importanceEn: 'Reusing passwords lets a single breach unlock your other accounts.',
      instructionsAr: [
        'استبدلي أي كلمة مرور مكررة في البريد والتواصل الاجتماعي والبنك.',
        'اختاري عبارة مرور طويلة (12 حرفاً فأكثر) أو استخدمي مدير كلمات مرور موثوق.',
      ],
      instructionsEn: [
        'Replace reused passwords on email, social media, and financial accounts.',
        'Use a long passphrase (12+ characters) or a trusted password manager.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'acc_enable_2fa',
      categoryId: ProtectionCategoryId.accountSecurity,
      titleAr: 'تفعيل المصادقة الثنائية (2FA)',
      titleEn: 'Enable two-factor authentication',
      explanationAr: 'إضافة طبقة تحقق ثانية (تطبيق مصادقة أو مفتاح أمان) عند تسجيل الدخول.',
      explanationEn: 'Adding a second verification factor such as an authenticator app or security key.',
      importanceAr: 'حتى لو تسربت كلمة المرور، تمنع المصادقة الثنائية معظم محاولات الدخول غير المصرح.',
      importanceEn: 'Even if a password leaks, 2FA blocks most unauthorized sign-in attempts.',
      instructionsAr: [
        'فعّلي تطبيق مصادقة (Authenticator) بدلاً من الاكتفاء بالرسائل القصيرة متى أمكن.',
        'ابدئي بالبريد الرئيسي وحسابات التواصل الاجتماعي والخدمات المالية.',
      ],
      instructionsEn: [
        'Prefer an authenticator app over SMS whenever supported.',
        'Start with primary email, social accounts, and banking services.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'acc_review_sessions',
      categoryId: ProtectionCategoryId.accountSecurity,
      titleAr: 'مراجعة الجلسات النشطة',
      titleEn: 'Review active sessions',
      explanationAr: 'فحص قائمة الأجهزة والمتصفحات المسجّل دخولها حالياً على حساباتك.',
      explanationEn: 'Checking the list of devices and browsers currently signed in to your accounts.',
      importanceAr: 'يكشف مبكراً أي دخول غير معروف قبل تغيير بيانات الحساب.',
      importanceEn: 'Helps catch unauthorized logins before attackers alter account settings.',
      instructionsAr: [
        'افتحي إعدادات الأمان في بريدك وتطبيقات التواصل وابحثي عن "الجلسات النشطة".',
        'سجّلي الخروج من أي جلسة قديمة أو غير مألوفة ثم غيّري كلمة المرور.',
      ],
      instructionsEn: [
        'Open security settings in your email and social apps and check Active Sessions.',
        'Sign out of any old or unfamiliar session and update your password.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'acc_remove_unknown_devices',
      categoryId: ProtectionCategoryId.accountSecurity,
      titleAr: 'إزالة الأجهزة غير المعروفة',
      titleEn: 'Remove unknown devices',
      explanationAr: 'حذف الأجهزة القديمة أو التي لم تعد في حوزتك من قائمة الأجهزة الموثوقة.',
      explanationEn: 'Removing old, shared, or unrecognized hardware from your trusted devices list.',
      importanceAr: 'يقلّص فرصة بقاء صلاحية وصول دائمة لحساباتك على جهاز لا تتحكمين فيه.',
      importanceEn: 'Prevents persistent account access from devices you no longer control.',
      instructionsAr: [
        'راجعي قائمة "أجهزتي" في Google وApple وMicrosoft وحسابات التواصل.',
        'أزيلي أي جهاز لم يعد بحوزتك أو لا تتعرفين على اسمه أو موقعه.',
      ],
      instructionsEn: [
        'Review "Your Devices" in Google, Apple, Microsoft, and social accounts.',
        'Remove devices you no longer own or do not recognize.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'acc_review_recovery',
      categoryId: ProtectionCategoryId.accountSecurity,
      titleAr: 'مراجعة خيارات استرداد الحساب',
      titleEn: 'Review account recovery options',
      explanationAr: 'التأكد من أن رقم الهاتف وبريد الاسترداد المسجلين يخصّانك فعلاً وما زالا نشطين.',
      explanationEn: 'Confirming your recovery phone number and recovery email are accurate and controlled by you.',
      importanceAr: 'خيارات الاسترداد القديمة أو غير الآمنة هي أسرع طريق لاستعادة حساب من قِبل مهاجم.',
      importanceEn: 'Outdated recovery options make account takeover and lockouts far easier.',
      instructionsAr: [
        'تأكدي من صحة رقم الهاتف وبريد الاسترداد وعدم وجود بريد مجهول.',
        'فعّلي تنبيهات الأمان عند تغيير بيانات الاسترداد.',
      ],
      instructionsEn: [
        'Verify your recovery phone and email and remove anything unfamiliar.',
        'Keep security notifications enabled for recovery changes.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'acc_secure_primary_email',
      categoryId: ProtectionCategoryId.accountSecurity,
      titleAr: 'تأمين البريد الإلكتروني الرئيسي',
      titleEn: 'Secure the primary email account',
      explanationAr: 'جعل البريد الأساسي الأكثر تحصيناً لأنه مفتاح إعادة تعيين معظم الحسابات.',
      explanationEn: 'Giving your main email the strongest protection since it resets most other accounts.',
      importanceAr: 'السيطرة على بريدك الرئيسي تعني السيطرة على عشرات الحسابات المرتبطة به.',
      importanceEn: 'Compromising primary email exposes linked social, shopping, and financial accounts.',
      instructionsAr: [
        'ضعي له كلمة مرور فريدة طويلة وفعّلي المصادقة الثنائية.',
        'تحققي من عدم وجود قواعد إعادة توجيه رسائل تلقائية لم تضبطيها.',
      ],
      instructionsEn: [
        'Assign a unique strong password and enable 2FA on your primary email.',
        'Check mail filters and forwarding rules for anything unauthorized.',
      ],
      linkedSectionSlug: 'email',
    ),

    // 2. Smartphone Security (6)
    SecurityChecklistItem(
      id: 'dev_screen_lock',
      categoryId: ProtectionCategoryId.deviceProtection,
      titleAr: 'تفعيل قفل الشاشة القوي',
      titleEn: 'Enable device screen lock',
      explanationAr: 'استخدام رمز مرور قوي مع البصمة أو الوجه وقفل تلقائي سريع للشاشة.',
      explanationEn: 'Using a strong passcode alongside biometrics and a short auto-lock timeout.',
      importanceAr: 'يحمي صورك ورسائلك وتطبيقاتك البنكية عند ضياع الهاتف أو تركه لثوانٍ.',
      importanceEn: 'Protects photos, chats, and banking apps if your phone is lost or left unattended.',
      instructionsAr: [
        'فعّلي رمز قفل من 6 أرقام على الأقل أو عبارة مرور.',
        'اضبطي القفل التلقائي على 30 ثانية إلى دقيقتين.',
      ],
      instructionsEn: [
        'Use at least a 6-digit passcode or alphanumeric password.',
        'Set auto-lock between 30 seconds and 2 minutes.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'dev_os_updates',
      categoryId: ProtectionCategoryId.deviceProtection,
      titleAr: 'تحديث نظام التشغيل باستمرار',
      titleEn: 'Update the operating system',
      explanationAr: 'تثبيت التحديثات الأمنية الرسمية لنظام Android أو iOS فور صدورها.',
      explanationEn: 'Installing official Android or iOS security updates promptly when released.',
      importanceAr: 'تغلق التحديثات ثغرات أمنية معروفة تُستغل للوصول إلى الأجهزة.',
      importanceEn: 'Updates patch known vulnerabilities actively exploited against devices.',
      instructionsAr: [
        'فعّلي التحديثات التلقائية في إعدادات النظام.',
        'تحققي يدوياً من وجود تحديث أمني معلّق.',
      ],
      instructionsEn: [
        'Enable automatic security updates in system settings.',
        'Check manually for any pending OS or security patch.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'dev_review_apps',
      categoryId: ProtectionCategoryId.deviceProtection,
      titleAr: 'مراجعة التطبيقات المثبتة',
      titleEn: 'Review installed applications',
      explanationAr: 'حذف التطبيقات غير المستخدمة أو غير الموثوقة أو المثبتة خارج المتاجر الرسمية.',
      explanationEn: 'Removing unused, untrusted, or sideloaded apps that expand risk.',
      importanceAr: 'كل تطبيق إضافي يمثل سطح هجوم محتملاً وصلاحيات قد تُساء إدارتها.',
      importanceEn: 'Unused or untrusted apps increase privacy exposure and attack surface.',
      instructionsAr: [
        'راجعي قائمة التطبيقات واحذفي ما لا تحتاجينه أو لا تثقين بمصدره.',
        'اعتمدي على المتاجر الرسمية فقط وراجعي تقييمات المطوّر.',
      ],
      instructionsEn: [
        'Uninstall apps you no longer use or do not trust.',
        'Install apps only from official app stores.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'dev_review_permissions',
      categoryId: ProtectionCategoryId.deviceProtection,
      titleAr: 'مراجعة صلاحيات التطبيقات',
      titleEn: 'Review application permissions',
      explanationAr: 'سحب الصلاحيات غير الضرورية مثل التخزين والرسائل وسجل المكالمات.',
      explanationEn: 'Revoking unnecessary app permissions like SMS, storage, or call logs.',
      importanceAr: 'يمنع التطبيقات من جمع بيانات تتجاوز وظيفتها الحقيقية.',
      importanceEn: 'Stops apps from accessing data beyond what their core feature needs.',
      instructionsAr: [
        'افتحي مدير الصلاحيات في إعدادات الهاتف.',
        'أوقفي أي إذن لا يتناسب مع طبيعة التطبيق (مثل تطبيق آلة حاسبة يطلب الموقع).',
      ],
      instructionsEn: [
        'Open Permission Manager in device settings.',
        'Revoke permissions that do not match the app purpose.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'dev_recovery_features',
      categoryId: ProtectionCategoryId.deviceProtection,
      titleAr: 'تفعيل ميزات العثور والاستعادة',
      titleEn: 'Enable device recovery features',
      explanationAr: 'تشغيل "العثور على جهازي" لتحديد موقعه أو قفله أو مسحه عن بُعد عند الفقدان.',
      explanationEn: 'Enabling Find My Device / Find My iPhone to locate, lock, or remotely erase if lost.',
      importanceAr: 'يمنحك فرصة عملية لحماية بياناتك خلال الدقائق الأولى بعد ضياع الهاتف.',
      importanceEn: 'Gives you immediate options to protect data if your phone goes missing.',
      instructionsAr: [
        'فعّلي ميزة العثور على الجهاز في إعدادات Google أو Apple.',
        'اختبري ظهور جهازك في صفحة الحساب الرسمية (من متصفح آمن).',
      ],
      instructionsEn: [
        'Enable Find My in Google or Apple account settings.',
        'Confirm your device appears in your official account portal.',
      ],
      linkedSectionSlug: 'physical-security',
    ),
    SecurityChecklistItem(
      id: 'dev_configure_backup',
      categoryId: ProtectionCategoryId.deviceProtection,
      titleAr: 'تهيئة النسخ الاحتياطي للجهاز',
      titleEn: 'Configure device backup',
      explanationAr: 'تفعيل نسخة احتياطية دورية مشفرة لبيانات الهاتف وصوره وجهات اتصاله.',
      explanationEn: 'Scheduling regular encrypted backups for essential phone data and contacts.',
      importanceAr: 'يحمي ذكرياتك وملفاتك من الضياع عند سرقة الجهاز أو تعطله.',
      importanceEn: 'Preserves your data if the device is stolen, damaged, or wiped.',
      instructionsAr: [
        'اختاري خدمة النسخ الاحتياطي الرسمية وفعّلي التشفير إن كان متاحاً.',
        'تأكدي من تاريخ آخر نسخة احتياطية ناجحة.',
      ],
      instructionsEn: [
        'Turn on official encrypted device backups.',
        'Check the timestamp of your latest successful backup.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),

    // 3. Social Media Protection (6)
    SecurityChecklistItem(
      id: 'soc_account_privacy',
      categoryId: ProtectionCategoryId.socialMediaSafety,
      titleAr: 'مراجعة خصوصية الحسابات',
      titleEn: 'Review account privacy',
      explanationAr: 'ضبط الحسابات الشخصية كـ "خاصة" (Private) عندما لا تكون مخصصة للعمل العام.',
      explanationEn: 'Setting personal profiles to Private when not intended for public broadcasting.',
      importanceAr: 'يحد من قدرة الغرباء على جمع صورك ومعلوماتك لاستخدامها في الانتحال أو الابتزاز.',
      importanceEn: 'Limits strangers from harvesting photos and details for impersonation or abuse.',
      instructionsAr: [
        'راجعي إعدادات الخصوصية في Instagram وTikTok وSnapchat وX وغيرها.',
        'عطّلي ظهور رقم الهاتف والبريد الإلكتروني للعامة.',
      ],
      instructionsEn: [
        'Check privacy controls on Instagram, TikTok, Snapchat, X, and similar platforms.',
        'Hide phone number and email address from public profiles.',
      ],
      linkedSectionSlug: 'social-media',
    ),
    SecurityChecklistItem(
      id: 'soc_restrict_unknown',
      categoryId: ProtectionCategoryId.socialMediaSafety,
      titleAr: 'تقييد تواصل المستخدمين المجهولين',
      titleEn: 'Restrict unknown users',
      explanationAr: 'إرسال طلبات الرسائل والتعليقات من غير المتابعين للمراجعة أو إيقافها.',
      explanationEn: 'Filtering or disabling direct messages and comments from non-contacts.',
      importanceAr: 'يقلل فرص المضايقة ورسائل التصيد والابتزاز من حسابات وهمية.',
      importanceEn: 'Reduces exposure to harassment, phishing DMs, and fake accounts.',
      instructionsAr: [
        'فعّلي تصفية طلبات الرسائل من الحسابات غير المعروفة.',
        'استخدمي أدوات الحظر والتقييد عند أي سلوك مريب.',
      ],
      instructionsEn: [
        'Restrict message requests from unknown accounts.',
        'Use block and restrict controls quickly on suspicious accounts.',
      ],
      linkedSectionSlug: 'social-media',
    ),
    SecurityChecklistItem(
      id: 'soc_review_followers',
      categoryId: ProtectionCategoryId.socialMediaSafety,
      titleAr: 'مراجعة المتابعين والأصدقاء',
      titleEn: 'Review followers',
      explanationAr: 'إزالة الحسابات الوهمية أو المريبة أو التي لا تتذكرين هويتها.',
      explanationEn: 'Removing fake, suspicious, or unrecognized accounts from your audience.',
      importanceAr: 'بعض المهاجمين يتابعونك لجمع تفاصيل حياتك اليومية قبل بدء الاستهداف.',
      importanceEn: 'Fake followers are often used to gather personal details quietly.',
      instructionsAr: [
        'راجعي قائمة المتابعين الجدد من وقت لآخر.',
        'أزيلي الحسابات المجهولة أو الفارغة من أي هوية موثوقة.',
      ],
      instructionsEn: [
        'Periodically audit new followers and friend requests.',
        'Remove anonymous or suspicious accounts.',
      ],
      linkedSectionSlug: 'social-media',
    ),
    SecurityChecklistItem(
      id: 'soc_profile_visibility',
      categoryId: ProtectionCategoryId.socialMediaSafety,
      titleAr: 'ضبط ظهور الملف الشخصي',
      titleEn: 'Review profile visibility',
      explanationAr: 'التحكم في ظهور حالتك "متصل الآن" وإمكانية العثور عليك بالبحث أو الهاتف.',
      explanationEn: 'Controlling active-now indicators and discoverability by phone or email.',
      importanceAr: 'يمنع تعقب روتينك اليومي وربط حساباتك المختلفة معاً بسهولة.',
      importanceEn: 'Prevents tracking your routine and linking separate accounts easily.',
      instructionsAr: [
        'أوقفي مؤشر "آخر ظهور" إن لم تكوني بحاجة له.',
        'عطّلي البحث عن حسابك عبر رقم الهاتف أو البريد الإلكتروني.',
      ],
      instructionsEn: [
        'Disable activity status if not needed.',
        'Limit discoverability via phone number or email address.',
      ],
      linkedSectionSlug: 'social-media',
    ),
    SecurityChecklistItem(
      id: 'soc_limit_public_info',
      categoryId: ProtectionCategoryId.socialMediaSafety,
      titleAr: 'تقليل المعلومات الشخصية المنشورة',
      titleEn: 'Limit public personal information',
      explanationAr: 'تجنب نشر العنوان، موقع العمل أو الدراسة المباشر، الوثائق، وتفاصيل السفر المباشر.',
      explanationEn: 'Avoiding public posting of addresses, IDs, live travel plans, or workplace details.',
      importanceAr: 'تُستخدم التفاصيل البسيطة في الهندسة الاجتماعية وانتحال الشخصية والابتزاز.',
      importanceEn: 'Small public details fuel social engineering, impersonation, and stalking.',
      instructionsAr: [
        'أخري نشر صور المواقع أو السفر حتى بعد المغادرة.',
        'راجعي السيرة الذاتية (Bio) والمنشورات القديمة وأخفي البيانات الحساسة.',
      ],
      instructionsEn: [
        'Share location or travel photos only after leaving.',
        'Audit your bio and older posts for sensitive details.',
      ],
      linkedSectionSlug: 'social-media',
    ),
    SecurityChecklistItem(
      id: 'soc_review_tagging',
      categoryId: ProtectionCategoryId.socialMediaSafety,
      titleAr: 'مراجعة إعدادات الإشارة والذكر',
      titleEn: 'Review tagging and mention settings',
      explanationAr: 'تفعيل الموافقة اليدوية قبل ظهور أي صورة أو منشور يُشار إليك فيه.',
      explanationEn: 'Requiring manual approval before tagged posts or mentions appear on your profile.',
      importanceAr: 'يحمي سمعتك وخصوصيتك من نشر صور دون علمك أو إشارات مزعجة.',
      importanceEn: 'Protects privacy against unwanted tags, spam mentions, and leaked photos.',
      instructionsAr: [
        'فعّلي "مراجعة الإشارات يدوياً" في إعدادات كل منصة.',
        'حدّدي من يحق له الإشارة إليك (الأصدقاء فقط إن أمكن).',
      ],
      instructionsEn: [
        'Enable manual tag review across your platforms.',
        'Restrict mentions to followers or contacts you trust.',
      ],
      linkedSectionSlug: 'social-media',
    ),

    // 4. Privacy Protection (5)
    SecurityChecklistItem(
      id: 'priv_location_sharing',
      categoryId: ProtectionCategoryId.privacyProtection,
      titleAr: 'مراجعة مشاركة الموقع الجغرافي',
      titleEn: 'Review location-sharing permissions',
      explanationAr: 'قصر صلاحية الموقع على "أثناء الاستخدام فقط" وإلغاء الموقع الدقيق غير الضروري.',
      explanationEn: 'Setting location access to While Using and disabling unnecessary precise location.',
      importanceAr: 'الموقع الدقيق المستمر يكشف المنزل والعمل وأماكن تواجدك اليومية.',
      importanceEn: 'Always-on precise location exposes home, work, and daily movements.',
      instructionsAr: [
        'راجعي التطبيقات التي تملك إذن الموقع "دائماً".',
        'ألغي مشاركة الموقع المباشر في تطبيقات الدردشة مع غير الموثوقين.',
      ],
      instructionsEn: [
        'Audit apps with "Always" location access.',
        'Stop live location sharing with anyone you do not fully trust.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'priv_cam_mic',
      categoryId: ProtectionCategoryId.privacyProtection,
      titleAr: 'مراجعة أذونات الكاميرا والميكروفون',
      titleEn: 'Review camera and microphone access',
      explanationAr: 'منح الكاميرا والميكروفون للتطبيقات التي تحتاجها فعلاً فقط.',
      explanationEn: 'Granting camera and microphone access exclusively to apps that truly require them.',
      importanceAr: 'يقلل مخاطر التسجيل أو التصوير غير المقصود أو التتبع الصوتي.',
      importanceEn: 'Minimizes the risk of unintended recording or intrusive access.',
      instructionsAr: [
        'راجعي قائمة التطبيقات التي وصلت للكاميرا أو الميكروفون مؤخراً.',
        'انتبهي لمؤشر النقطة الخضراء/البرتقالية في أعلى الشاشة.',
      ],
      instructionsEn: [
        'Check which apps recently used your camera or microphone.',
        'Pay attention to system camera/mic indicator dots.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'priv_contacts_access',
      categoryId: ProtectionCategoryId.privacyProtection,
      titleAr: 'مراجعة إذن جهات الاتصال',
      titleEn: 'Review contact access',
      explanationAr: 'حماية أرقام عائلتك وأصدقائك من التطبيقات التي ترفع سجل الهاتف.',
      explanationEn: 'Preventing unnecessary apps from uploading your family and friends contact lists.',
      importanceAr: 'يحمي خصوصية الآخرين ويقلل من محاولات الابتزاز أو التشهير عبر المعارف.',
      importanceEn: 'Protects your circle and reduces exposure if an app mishandles contacts.',
      instructionsAr: [
        'اسحبي إذن جهات الاتصال من التطبيقات التي لا تحتاجه للعمل.',
        'اختاري "مشاركة محددة" متى دعم نظام التشغيل ذلك.',
      ],
      instructionsEn: [
        'Revoke contacts access from apps that do not require it.',
        'Use limited contact selection when supported by your OS.',
      ],
      linkedSectionSlug: 'mobile-devices',
    ),
    SecurityChecklistItem(
      id: 'priv_app_tracking',
      categoryId: ProtectionCategoryId.privacyProtection,
      titleAr: 'مراجعة أذونات تتبع التطبيقات',
      titleEn: 'Review application tracking permissions',
      explanationAr: 'إيقاف التتبع الإعلاني عبر التطبيقات وإعادة تعيين معرّف الإعلانات.',
      explanationEn: 'Limiting cross-app ad tracking and resetting the advertising identifier.',
      importanceAr: 'يحد من بناء ملف تفصيلي عن اهتماماتك وسلوكك عبر الإنترنت.',
      importanceEn: 'Limits building detailed behavioral profiles across apps and sites.',
      instructionsAr: [
        'أوقفي السماح للتطبيقات بطلب التتبع في إعدادات الخصوصية.',
        'احذفي أو أعيدي تعيين معرّف الإعلانات على الجهاز.',
      ],
      instructionsEn: [
        'Turn off "Allow Apps to Request to Track" in privacy settings.',
        'Delete or reset your device advertising ID.',
      ],
      linkedSectionSlug: 'web-browsing',
    ),
    SecurityChecklistItem(
      id: 'priv_browser_privacy',
      categoryId: ProtectionCategoryId.privacyProtection,
      titleAr: 'مراجعة إعدادات خصوصية المتصفح',
      titleEn: 'Review browser privacy settings',
      explanationAr: 'تفعيل التصفح الآمن ومنع ملفات تعريف الارتباط للجهات الخارجية وتحديث المتصفح.',
      explanationEn: 'Enabling safe browsing, blocking third-party cookies, and updating your browser.',
      importanceAr: 'المتصفح هو أكثر بوابة تتعرض للمواقع المزيفة والتتبع والإعلانات الضارة.',
      importanceEn: 'Your browser is the main gateway to deceptive sites, trackers, and malicious ads.',
      instructionsAr: [
        'فعّلي "الحماية المحسّنة" أو "منع التتبع" في المتصفح.',
        'تجنبي حفظ كلمات المرور الحساسة على أجهزة مشتركة.',
      ],
      instructionsEn: [
        'Enable enhanced safe browsing and tracker blocking.',
        'Never save sensitive passwords on shared devices.',
      ],
      linkedSectionSlug: 'web-browsing',
    ),

    // 5. Communication Safety (5)
    SecurityChecklistItem(
      id: 'comm_suspicious_links',
      categoryId: ProtectionCategoryId.safeCommunication,
      titleAr: 'تمييز الروابط المشبوهة قبل فتحها',
      titleEn: 'Recognize suspicious links',
      explanationAr: 'التدقيق في اسم النطاق (Domain) وعدم الضغط على الروابط المختصرة أو المستعجلة.',
      explanationEn: 'Inspecting the actual domain name and pausing before tapping urgent or shortened links.',
      importanceAr: 'معظم هجمات سرقة الحسابات والاحتيال تبدأ بنقرة واحدة على رابط مزيف.',
      importanceEn: 'Most account takeovers and scams start with one tap on a spoofed link.',
      instructionsAr: [
        'قارني الرابط حرفياً بالموقع الرسمي وتأكدي من الامتداد الصحيح.',
        'افتحي الموقع الرسمي يدوياً بدلاً من الضغط على رابط وصل في رسالة.',
      ],
      instructionsEn: [
        'Compare the exact domain spelling against the official site.',
        'Navigate to official services manually instead of tapping message links.',
      ],
      linkedSectionSlug: 'human-aspect',
    ),
    SecurityChecklistItem(
      id: 'comm_verify_senders',
      categoryId: ProtectionCategoryId.safeCommunication,
      titleAr: 'التحقق من المرسلين غير المعروفين',
      titleEn: 'Verify unknown senders',
      explanationAr: 'عدم الوثوق بطلبات الدعم أو البنوك أو الأصدقاء المستعجلة قبل التحقق من قناة أخرى.',
      explanationEn: 'Verifying urgent requests from banks, IT, or friends through an independent channel.',
      importanceAr: 'الهندسة الاجتماعية وتقليد الصوت يعتمدان على الاستعجال والضغط النفسي.',
      importanceEn: 'Social engineering and voice impersonation rely on artificial urgency.',
      instructionsAr: [
        'اتصلي بالشخص أو الجهة عبر الرقم الرسمي المعروف لديكِ مسبقاً.',
        'لا تعتمدي على الرقم المرفق داخل الرسالة المشبوهة.',
      ],
      instructionsEn: [
        'Call the person or organization using an already trusted official number.',
        'Do not rely on phone numbers sent inside a suspicious message.',
      ],
      linkedSectionSlug: 'human-aspect',
    ),
    SecurityChecklistItem(
      id: 'comm_protect_otp',
      categoryId: ProtectionCategoryId.safeCommunication,
      titleAr: 'عدم مشاركة رموز التحقق أبداً',
      titleEn: 'Avoid sharing verification codes',
      explanationAr: 'رموز OTP ورموز التحقق لكِ وحدكِ ولا تطلبها أي جهة رسمية.',
      explanationEn: 'One-time verification codes are strictly private; legitimate support never asks for them.',
      importanceAr: 'إرسال رمز التحقق يمنح المهاجم دخولاً فورياً لحسابك أو تطبيق المراسلة.',
      importanceEn: 'Sharing an OTP hands attackers immediate access to your account.',
      instructionsAr: [
        'ارفضي مشاركة أي رمز يصلك برسالة نصية أو بريد حتى لو بدا الطلب من صديق.',
        'فعّلي قفل التحقق بخطوتين داخل تطبيقات المراسلة مثل WhatsApp.',
      ],
      instructionsEn: [
        'Never forward OTP codes even if the request seems to come from a friend.',
        'Turn on two-step verification PIN inside messaging apps.',
      ],
      linkedSectionSlug: 'messaging',
    ),
    SecurityChecklistItem(
      id: 'comm_impersonation_signs',
      categoryId: ProtectionCategoryId.safeCommunication,
      titleAr: 'التعرف على محاولات انتحال الشخصية',
      titleEn: 'Recognize impersonation attempts',
      explanationAr: 'الانتباه للحسابات المكررة أو الأرقام الغريبة أو نبرة الطلب غير المعتادة.',
      explanationEn: 'Spotting cloned profiles, unfamiliar numbers, and unusual requests for money or photos.',
      importanceAr: 'يساعدك على إيقاف الخداع مبكراً وحماية صديقاتك وعائلتك أيضاً.',
      importanceEn: 'Helps stop fraud early and protect friends and family from cloned accounts.',
      instructionsAr: [
        'تحققي من تاريخ الحساب وعدد المتابعين وطريقة الكلام.',
        'أبلغي عن أي حساب ينتحل اسمك أو اسم أحد معارفك.',
      ],
      instructionsEn: [
        'Check account age, follower authenticity, and writing tone.',
        'Report impersonating profiles directly to the platform.',
      ],
      linkedSectionSlug: 'human-aspect',
    ),
    SecurityChecklistItem(
      id: 'comm_messaging_privacy',
      categoryId: ProtectionCategoryId.safeCommunication,
      titleAr: 'مراجعة إعدادات خصوصية المراسلات',
      titleEn: 'Review messaging privacy settings',
      explanationAr: 'ضبط صورة الملف الشخصي وآخر ظهور وإضافة المجموعات وقفل التطبيق.',
      explanationEn: 'Configuring profile photo visibility, group additions, read receipts, and app lock.',
      importanceAr: 'يقلل فرص إضافتك لمجموعات احتيالية أو استخدام صورتك دون إذن.',
      importanceEn: 'Prevents being added to scam groups or having your photo scraped.',
      instructionsAr: [
        'اضبطي "من يمكنه إضافتي للمجموعات" على جهات الاتصال فقط.',
        'اجعلي صورة الملف الشخصي ظاهرة لجهات الاتصال فقط إن أمكن.',
      ],
      instructionsEn: [
        'Set "Who can add me to groups" to My Contacts.',
        'Restrict profile photo visibility to contacts where preferred.',
      ],
      linkedSectionSlug: 'messaging',
    ),

    // 6. Backup and Recovery (4)
    SecurityChecklistItem(
      id: 'bak_secure_backups',
      categoryId: ProtectionCategoryId.backupRecovery,
      titleAr: 'ضبط نسخ احتياطي آمن ومنتظم',
      titleEn: 'Configure secure backups',
      explanationAr: 'الاحتفاظ بنسخة مشفرة ومستقلة لملفاتك وصورك المهمة (سحابية أو خارجية).',
      explanationEn: 'Maintaining an encrypted independent backup of essential photos and files.',
      importanceAr: 'يحمي ملفاتك من الفقدان أو هجمات الفدية أو تلف الجهاز.',
      importanceEn: 'Protects essential data from loss, ransomware, or hardware failure.',
      instructionsAr: [
        'فعّلي التشفير التام للنسخ الاحتياطي إن توفر.',
        'احتفظي بنسخة ثانية لملفاتك الأهم بعيداً عن الاتصال الدائم.',
      ],
      instructionsEn: [
        'Enable end-to-end encrypted backups where available.',
        'Keep a second offline copy for your most critical documents.',
      ],
      linkedSectionSlug: 'personal-computers',
    ),
    SecurityChecklistItem(
      id: 'bak_verify_recovery_methods',
      categoryId: ProtectionCategoryId.backupRecovery,
      titleAr: 'التحقق من فعالية طرق الاسترداد',
      titleEn: 'Verify account recovery methods',
      explanationAr: 'التأكد أنك ما زلت تستطيعين الوصول لبريد الاسترداد ورقم الهاتف المرتبط.',
      explanationEn: 'Ensuring you still hold active access to your recovery email and phone number.',
      importanceAr: 'طريقة الاسترداد المعطّلة قد تحرمك من حسابك نهائياً عند الطوارئ.',
      importanceEn: 'A dead recovery channel can permanently lock you out during an incident.',
      instructionsAr: [
        'راجعي أن أرقام الهواتف القديمة قد استُبدلت برقمك الحالي.',
        'تحققي من قدرتك على فتح بريد الاسترداد.',
      ],
      instructionsEn: [
        'Confirm old phone numbers have been replaced with your current number.',
        'Verify you can still sign in to your recovery email.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'bak_recovery_codes',
      categoryId: ProtectionCategoryId.backupRecovery,
      titleAr: 'حفظ رموز الاسترداد الاحتياطية بأمان',
      titleEn: 'Keep recovery codes secure',
      explanationAr: 'تخزين رموز النسخ الاحتياطي للمصادقة الثنائية في مكان آمن وغير مكشوف.',
      explanationEn: 'Storing 2FA backup recovery codes securely offline or in an encrypted vault.',
      importanceAr: 'تُنقذك إذا ضاع هاتفك أو حُذف تطبيق المصادقة فجأة.',
      importanceEn: 'Saves your accounts if you lose your phone or authenticator app.',
      instructionsAr: [
        'اطبعي الرموز أو احفظيها في مدير كلمات مرور مشفر.',
        'لا تحتفظي بها كلقطة شاشة مكشوفة في معرض الصور.',
      ],
      instructionsEn: [
        'Print recovery codes or save them inside an encrypted password manager.',
        'Avoid leaving unencrypted screenshots in your camera roll.',
      ],
      linkedSectionSlug: 'authentication',
    ),
    SecurityChecklistItem(
      id: 'bak_recovery_procedures',
      categoryId: ProtectionCategoryId.backupRecovery,
      titleAr: 'معرفة إجراءات استرداد الحسابات',
      titleEn: 'Understand account recovery procedures',
      explanationAr: 'الإلمام بصفحات الاستعادة الرسمية للحسابات الأساسية قبل وقوع أي طارئ.',
      explanationEn: 'Knowing official account recovery flows for key services before an emergency.',
      importanceAr: 'يقلل التوتر ويمنع الوقوع في فخ وسطاء "استرجاع الحسابات" الوهميين.',
      importanceEn: 'Reduces panic and prevents falling for fake "account recovery" scams.',
      instructionsAr: [
        'تعرّفي على صفحات الاسترداد الرسمية لـ Google وApple وMeta.',
        'تذكري: لا تدفعي لأي شخص يدعي قدرته على استعادة حسابك مقابل مال.',
      ],
      instructionsEn: [
        'Bookmark official recovery portals for Google, Apple, and Meta.',
        'Never pay strangers claiming they can "hack back" your account.',
      ],
      linkedSectionSlug: 'personal-finance',
    ),
  ];

  static SecurityChecklistItem? byId(String id) {
    for (final i in all) {
      if (i.id == id) return i;
    }
    return null;
  }

  static List<SecurityChecklistItem> byCategory(ProtectionCategoryId id) =>
      all.where((i) => i.categoryId == id).toList();
}
