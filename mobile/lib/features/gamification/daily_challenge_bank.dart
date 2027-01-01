import 'gamification_models.dart';

/// Reviewed, offline bilingual question bank for the Daily Cyber Challenge.
///
/// Works 100% locally with zero dependency on Gemini API.
class DailyChallengeBank {
  const DailyChallengeBank._();

  static const List<DailyChallenge> challenges = [
    DailyChallenge(
      id: 'dc_01',
      type: DailyChallengeType.scenario,
      categoryAr: 'التصيد الإلكتروني',
      categoryEn: 'Phishing',
      scenarioAr: 'وصلتكِ رسالة SMS تخبركِ أن حسابكِ البنكي سيُغلق خلال ساعة وتطلب الضغط على رابط مختصر لإدخال رمز التحقق.',
      scenarioEn: 'You receive an SMS claiming your bank account will close in 1 hour and asking you to tap a short link to enter a verification code.',
      questionAr: 'ما التصرف الأكثر أماناً؟',
      questionEn: 'What is the safest action?',
      optionsAr: [
        'الضغط على الرابط للتحقق سريعاً',
        'تجاهل الرابط والتواصل مع البنك عبر التطبيق الرسمي أو الرقم المعتمد',
        'إعادة إرسال رمز التحقق للرد على الرسالة',
        'الرد بكلمة "إلغاء"',
      ],
      optionsEn: [
        'Tap the link to check quickly',
        'Ignore the link and contact the bank via its official app or number',
        'Reply with the verification code',
        'Reply with "CANCEL"',
      ],
      correctIndex: 1,
      explanationAr: 'البنوك لا تطلب أبداً رموز التحقق عبر روابط SMS. الشعور بالاستعجال ووجود رابط مختصر من أبرز مؤشرات التصيد (Smishing).',
      explanationEn: 'Banks never ask for verification codes through SMS links. Urgency and shortened links are classic smishing red flags.',
    ),
    DailyChallenge(
      id: 'dc_02',
      type: DailyChallengeType.trueFalse,
      categoryAr: 'كلمات المرور',
      categoryEn: 'Passwords',
      questionAr: 'استخدام نفس كلمة المرور القوية في جميع حساباتكِ يُعد ممارسة آمنة ما دامت طويلة ومعقدة.',
      questionEn: 'Reusing one strong password across all accounts is safe as long as it is long and complex.',
      optionsAr: ['صحيح', 'خطأ'],
      optionsEn: ['True', 'False'],
      correctIndex: 1,
      explanationAr: 'إذا تسرّبت كلمة المرور من خدمة واحدة، سيتمكن المهاجمون من تجربتها على بقية حساباتكِ (Credential Stuffing). استخدمي مدير كلمات مرور لإنشاء كلمة فريدة لكل حساب.',
      explanationEn: 'If one service suffers a breach, attackers reuse that password everywhere (credential stuffing). Use a password manager for unique passwords.',
    ),
    DailyChallenge(
      id: 'dc_03',
      type: DailyChallengeType.multipleChoice,
      categoryAr: 'المصادقة متعددة العوامل',
      categoryEn: 'MFA',
      questionAr: 'ما أقوى خيار شائع لتأمين المصادقة الثنائية في حساباتكِ المهمة؟',
      questionEn: 'Which common option provides stronger two-factor protection for important accounts?',
      optionsAr: [
        'رموز SMS النصية فقط',
        'تطبيق مصادقة (Authenticator) أو مفتاح أمان (Passkey/Security Key)',
        'سؤال أمان عن اسم الحيوان الأليف',
        'إرسال الكود عبر البريد الإلكتروني نفسه',
      ],
      optionsEn: [
        'SMS text codes only',
        'An authenticator app or hardware/Passkey security key',
        'A security question about a pet name',
        'Sending the code to the same email account',
      ],
      correctIndex: 1,
      explanationAr: 'رموز SMS قد تتعرض لهجمات تبديل الشريحة (SIM Swapping) أو التصيد. تطبيقات المصادقة ومفاتيح الأمان توفر حماية أعلى بكثير.',
      explanationEn: 'SMS codes are vulnerable to SIM swapping and interception. Authenticator apps and security keys/passkeys offer much stronger resistance.',
    ),
    DailyChallenge(
      id: 'dc_04',
      type: DailyChallengeType.securityAction,
      categoryAr: 'تعب المصادقة',
      categoryEn: 'MFA Fatigue',
      scenarioAr: 'فجأة بدأت تصلكِ إشعارات موافقة دخول متكررة على هاتفكِ رغم أنكِ لم تحاولي تسجيل الدخول.',
      scenarioEn: 'You suddenly receive repeated login approval push notifications even though you are not signing in.',
      questionAr: 'ما الإجراء الصحيح فوراً؟',
      questionEn: 'What should you do immediately?',
      optionsAr: [
        'الموافقة على إشعار واحد لإيقاف الإزعاج',
        'رفض الإشعارات، تغيير كلمة المرور فوراً، ومراجعة الأجهزة المتصلة',
        'كتم صوت الهاتف والانتظار',
        'مشاركة لقطة شاشة للإشعار على الشبكات الاجتماعية',
      ],
      optionsEn: [
        'Approve one prompt to make them stop',
        'Deny the prompts, change your password immediately, and review active sessions',
        'Mute your phone and wait',
        'Post a screenshot publicly on social media',
      ],
      correctIndex: 1,
      explanationAr: 'تكرار إشعارات الدخول يُعرف بهجوم إرهاق المصادقة (MFA Fatigue) ويعني غالباً أن كلمة مروركِ مكشوفة بالفعل.',
      explanationEn: 'Repeated approval prompts indicate an MFA fatigue attack, which usually means your password is already compromised.',
    ),
    DailyChallenge(
      id: 'dc_05',
      type: DailyChallengeType.scenario,
      categoryAr: 'التزييف العميق',
      categoryEn: 'Deepfakes',
      scenarioAr: 'تلقيتِ رسالة صوتية بصوت شخص تعرفينه يطلب تحويل مبلغ مالي بشكل عاجل ويشدّد على السرية التامة.',
      scenarioEn: 'You get a voice message sounding like someone you know urgently asking for a money transfer and insisting on secrecy.',
      questionAr: 'ما أفضل طريقة للتحقق؟',
      questionEn: 'What is the best verification step?',
      optionsAr: [
        'تنفيذ التحويل فوراً لأن الصوت مألوف',
        'الاتصال بالشخص مباشرة عبر رقمه المحفوظ أو قناة مستقلة أخرى',
        'الرد برسالة صوتية لسؤاله إن كان جاداً',
        'طلب صورة لهوية المرسل داخل نفس المحادثة',
      ],
      optionsEn: [
        'Transfer immediately because the voice sounds familiar',
        'Call the person back on their saved number or an independent channel',
        'Send a voice note asking if they are serious',
        'Ask for an ID photo inside the same chat',
      ],
      correctIndex: 1,
      explanationAr: 'أدوات استنساخ الصوت بالذكاء الاصطناعي أصبحت قادرة على تقليد الأصوات من مقاطع قصيرة. التحقق عبر قناة مستقلة يكشف الانتحال.',
      explanationEn: 'AI voice cloning can imitate familiar voices from short clips. Verifying over an independent channel stops impersonation scams.',
    ),
    DailyChallenge(
      id: 'dc_06',
      type: DailyChallengeType.multipleChoice,
      categoryAr: 'الروابط المشبوهة',
      categoryEn: 'Suspicious Links',
      questionAr: 'أي جزء في عنوان الرابط التالي يحدد الموقع الحقيقي الذي ستفتحينه؟ https://bank-login.secure.example-verify.net/account',
      questionEn: 'Which part of this URL tells you the real website domain? https://bank-login.secure.example-verify.net/account',
      optionsAr: [
        'bank-login',
        'secure',
        'example-verify.net',
        '/account',
      ],
      optionsEn: [
        'bank-login',
        'secure',
        'example-verify.net',
        '/account',
      ],
      correctIndex: 2,
      explanationAr: 'النطاق الحقيقي هو الجزء الذي يسبق مباشرة أول شرطة مائلة `/` مع اللاحقة (`.net` هنا). المهاجمون يضعون كلمات مألوفة كنطاقات فرعية للخداع.',
      explanationEn: 'The real domain sits immediately before the first `/` (here `example-verify.net`). Attackers put trusted words in subdomains to deceive.',
    ),
    DailyChallenge(
      id: 'dc_07',
      type: DailyChallengeType.trueFalse,
      categoryAr: 'التصفح الآمن',
      categoryEn: 'Safe Browsing',
      questionAr: 'وجود علامة القفل أو HTTPS بجانب الرابط يضمن تلقائياً أن الموقع موثوق وليس موقع احتيال.',
      questionEn: 'Seeing a padlock icon or HTTPS guarantees a website is trustworthy and not a phishing site.',
      optionsAr: ['صحيح', 'خطأ'],
      optionsEn: ['True', 'False'],
      correctIndex: 1,
      explanationAr: 'HTTPS يعني فقط أن الاتصال بينكِ وبين الموقع مشفر؛ وحتى مواقع التصيد تستخدم شهادات HTTPS مجانية اليوم.',
      explanationEn: 'HTTPS only encrypts traffic in transit — phishing websites also routinely obtain free HTTPS certificates.',
    ),
    DailyChallenge(
      id: 'dc_08',
      type: DailyChallengeType.securityAction,
      categoryAr: 'التواصل الاجتماعي',
      categoryEn: 'Social Media',
      questionAr: 'أي خطوة تقلّل فوراً من خطر انتحال حسابكِ أو جمع معلومات شخصية عنكِ؟',
      questionEn: 'Which action immediately reduces the risk of impersonation or oversharing on social media?',
      optionsAr: [
        'مشاركة موقعكِ المباشر ومواعيد سفركِ للعامة',
        'مراجعة إعدادات الخصوصية وإخفاء رقم الهاتف والبريد وتاريخ الميلاد',
        'قبول جميع طلبات الإضافة لتكبير الحساب',
        'ترك الحسابات القديمة دون تحديث كلمة مرورها',
      ],
      optionsEn: [
        'Sharing live location and travel plans publicly',
        'Reviewing privacy settings and hiding phone, email, and birthdate',
        'Accepting every follow request',
        'Leaving old accounts with outdated passwords',
      ],
      correctIndex: 1,
      explanationAr: 'تقليل البيانات العامة يمنع المهاجمين من بناء ملف عنكِ لاستخدامه في الهندسة الاجتماعية أو تخمين أسئلة الأمان.',
      explanationEn: 'Minimizing public personal data limits what attackers can use for social engineering or guessing recovery answers.',
    ),
    DailyChallenge(
      id: 'dc_09',
      type: DailyChallengeType.scenario,
      categoryAr: 'الشبكات العامة',
      categoryEn: 'Public Wi-Fi',
      scenarioAr: 'أنتِ في مقهى وتحتاجين لإنجاز تحويل بنكي عبر شبكة Wi-Fi عامة مفتوحة دون كلمة مرور.',
      scenarioEn: 'You are in a cafe and need to make a bank transfer over an open, passwordless public Wi-Fi network.',
      questionAr: 'ما الخيار الأكثر أماناً؟',
      questionEn: 'What is the safest choice?',
      optionsAr: [
        'استخدام الشبكة المفتوحة لأن المقهى معروف',
        'التحويل باستخدام بيانات الهاتف الخلوي (4G/5G) بدلاً من الشبكة العامة',
        'إيقاف تحديثات الهاتف لتسريع التحويل',
        'استخدام أي تطبيق VPN مجاني غير موثوق',
      ],
      optionsEn: [
        'Use the open Wi-Fi because the cafe is well known',
        'Switch to mobile cellular data (4G/5G) instead of public Wi-Fi',
        'Turn off phone updates for speed',
        'Use any random free unknown VPN app',
      ],
      correctIndex: 1,
      explanationAr: 'الشبكات العامة المفتوحة قد تكون مراقبة أو مزيفة (Evil Twin). بيانات الهاتف أكثر أماناً بكثير للمعاملات الحساسة.',
      explanationEn: 'Open public Wi-Fi can be monitored or spoofed (Evil Twin). Cellular data is far safer for sensitive transactions.',
    ),
    DailyChallenge(
      id: 'dc_10',
      type: DailyChallengeType.multipleChoice,
      categoryAr: 'أمان الهواتف',
      categoryEn: 'Smartphone Security',
      questionAr: 'لماذا يُعد تحديث نظام التشغيل والتطبيقات أولوية أمنية؟',
      questionEn: 'Why is keeping your OS and apps updated a top security priority?',
      optionsAr: [
        'لتغيير الأيقونات فقط',
        'لسد الثغرات الأمنية المعروفة قبل استغلالها',
        'لزيادة استهلاك مساحة التخزين',
        'لإيقاف المصادقة الثنائية',
      ],
      optionsEn: [
        'Only to refresh icons',
        'To patch known security vulnerabilities before they are exploited',
        'To increase storage usage',
        'To disable two-factor authentication',
      ],
      correctIndex: 1,
      explanationAr: 'التحديثات الأمنية تغلق نقاط ضعف مكتشفة قد تسمح باختراق الجهاز أو تسريب البيانات دون تفاعل منكِ.',
      explanationEn: 'Security updates close discovered vulnerabilities that attackers could exploit to compromise devices or steal data.',
    ),
    DailyChallenge(
      id: 'dc_11',
      type: DailyChallengeType.trueFalse,
      categoryAr: 'انتحال الشخصية',
      categoryEn: 'Impersonation',
      questionAr: 'إذا ادّعى متصل أنه من الدعم الفني وطلب رمز OTP الذي وصلكِ على هاتفكِ، فيجب إعطاؤه الرمز لإثبات ملكيتكِ للحساب.',
      questionEn: 'If a caller claims to be IT support and asks for your OTP code, you should share it to verify ownership.',
      optionsAr: ['صحيح', 'خطأ'],
      optionsEn: ['True', 'False'],
      correctIndex: 1,
      explanationAr: 'رمز OTP مخصّص لكِ وحدكِ. الدعم الفني الحقيقي لا يطلب رمز التحقق أو كلمة المرور عبر الهاتف أبداً.',
      explanationEn: 'One-time codes are strictly for you. Genuine support teams never ask for your OTP or password over the phone.',
    ),
    DailyChallenge(
      id: 'dc_12',
      type: DailyChallengeType.securityAction,
      categoryAr: 'الهندسة الاجتماعية',
      categoryEn: 'Social Engineering',
      questionAr: 'لاحظتِ حساباً جديداً ينتحل اسمكِ وصورتكِ ويراسل صديقاتكِ. ما الخطوة الأولى الصحيحة؟',
      questionEn: 'You discover a new account impersonating you and messaging your friends. What is the right first response?',
      optionsAr: [
        'تحذير صديقاتكِ عبر حسابكِ الأصلي وتقديم بلاغ رسمي للمنصة',
        'مراسلة المنتحل بكلمة مروركِ لإثبات الملكية',
        'حذف حسابكِ الحقيقي فوراً دون توثيق',
        'نشر معلوماتكِ الشخصية للتمييز بين الحسابين',
      ],
      optionsEn: [
        'Warn friends from your real account and report the fake profile to the platform',
        'Send your password to prove ownership',
        'Delete your real account immediately without documentation',
        'Publish private details to prove who you are',
      ],
      correctIndex: 0,
      explanationAr: 'تنبيه الدائرة المحيطة سريعاً يمنع الاحتيال على الآخرين، وحفظ لقطات شاشة مع البلاغ الرسمي يساعد المنصة على إزالة الحساب المنتحل.',
      explanationEn: 'Warning contacts quickly prevents secondary scams, and documenting + reporting helps the platform remove the fake account.',
    ),
    DailyChallenge(
      id: 'dc_13',
      type: DailyChallengeType.multipleChoice,
      categoryAr: 'صلاحيات التطبيقات',
      categoryEn: 'App Permissions',
      questionAr: 'حمّلتِ تطبيقاً بسيطاً للملاحظات فطلب صلاحية الوصول لجهات الاتصال والميكروفون والموقع. ما القرار الصحيح؟',
      questionEn: 'A simple notes app requests Contacts, Microphone, and Location permissions. What should you do?',
      optionsAr: [
        'الموافقة على الكل لتفادي الإشعارات',
        'رفض الصلاحيات غير الضرورية ومراجعة بديل موثوق',
        'إعطاؤه صلاحية الصور أيضاً',
        'تعطيل قفل الشاشة مؤقتاً',
      ],
      optionsEn: [
        'Grant all permissions to dismiss prompts',
        'Deny unnecessary permissions and consider a trustworthy alternative',
        'Grant Photos access as well',
        'Temporarily disable screen lock',
      ],
      correctIndex: 1,
      explanationAr: 'مبدأ أقل الصلاحيات (Least Privilege) يعني ألا يحصل أي تطبيق إلا على الصلاحيات اللازمة فعلياً لوظيفته.',
      explanationEn: 'Least privilege means apps should only receive permissions genuinely required for their core function.',
    ),
    DailyChallenge(
      id: 'dc_14',
      type: DailyChallengeType.scenario,
      categoryAr: 'البريد الإلكتروني',
      categoryEn: 'Email Security',
      scenarioAr: 'وصلتكِ رسالة بريدية بعنوان "فاتورة غير مدفوعة" ومعها مرفق مضغوط بصيغة .zip رغم أنكِ لم تطلبي شيئاً.',
      scenarioEn: 'You receive an unexpected email titled "Unpaid Invoice" with a `.zip` attachment.',
      questionAr: 'ما الإجراء الأسلم؟',
      questionEn: 'What is the safest step?',
      optionsAr: [
        'فتح المرفق سريعاً لمعرفة المبلغ',
        'عدم فتح المرفق والتحقق من عنوان المرسل الكامل أو حذف الرسالة',
        'تحويل الرسالة إلى صديقاتكِ لفحصها',
        'الرد لطلب توضيح إضافي',
      ],
      optionsEn: [
        'Open the attachment quickly to check the amount',
        'Do not open it; inspect the full sender address or discard the email',
        'Forward the email to friends to test it',
        'Reply asking for more details',
      ],
      correctIndex: 1,
      explanationAr: 'المرفقات غير المتوقعة (خاصة المضغوطة أو التنفيذية) وسيلة شائعة لنشر البرمجيات الخبيثة. لا تفتحي مرفقاً من جهة غير موثوقة.',
      explanationEn: 'Unexpected attachments (especially archives or executables) are a common malware delivery vector.',
    ),
    DailyChallenge(
      id: 'dc_15',
      type: DailyChallengeType.trueFalse,
      categoryAr: 'النسخ الاحتياطي',
      categoryEn: 'Backups',
      questionAr: 'الاحتفاظ بنسخة احتياطية مشفّرة ومنفصلة عن جهازكِ يساعدكِ على استعادة بياناتكِ في حال تلف الهاتف أو برامج الفدية.',
      questionEn: 'Keeping an encrypted backup separate from your device helps you recover from device loss or ransomware.',
      optionsAr: ['صحيح', 'خطأ'],
      optionsEn: ['True', 'False'],
      correctIndex: 0,
      explanationAr: 'النسخ الاحتياطي المنتظم والآمن هو خط النجاة الأهم ضد فقدان البيانات أو هجمات الفدية (Ransomware).',
      explanationEn: 'Regular, encrypted, offline/separate backups are your best safeguard against data loss and ransomware.',
    ),
    DailyChallenge(
      id: 'dc_16',
      type: DailyChallengeType.securityAction,
      categoryAr: 'أمان الأجهزة',
      categoryEn: 'Device Security',
      questionAr: 'ما الخطوة الأفضل قبل بيع هاتفكِ القديم أو التبرع به؟',
      questionEn: 'What is the best step before selling or donating your old phone?',
      optionsAr: [
        'حذف الصور فقط من المعرض',
        'أخذ نسخة احتياطية، تسجيل الخروج من الحسابات، ثم إعادة ضبط المصنع بالكامل',
        'تغيير خلفية الشاشة',
        'ترك شريحة الذاكرة داخل الهاتف',
      ],
      optionsEn: [
        'Delete photos from the gallery only',
        'Back up data, sign out of accounts, and perform a full factory reset',
        'Change the wallpaper',
        'Leave the memory card inside',
      ],
      correctIndex: 1,
      explanationAr: 'الحذف اليدوي قد يترك بيانات ورموز جلسات مسجلة. تسجيل الخروج ثم إعادة ضبط المصنع يضمن مسح البيانات الشخصية وإزالة ربط الحسابات.',
      explanationEn: 'Manual deletion leaves cached data and active sessions. Signing out and factory resetting wipes personal data cleanly.',
    ),
  ];

  /// Formats a local calendar date consistently as `YYYY-MM-DD`.
  static String dateKeyFor(DateTime localDate) {
    final y = localDate.year.toString().padLeft(4, '0');
    final m = localDate.month.toString().padLeft(2, '0');
    final d = localDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Deterministically picks one challenge per local calendar day.
  static DailyChallenge challengeForDate(DateTime localDate) {
    final dayNumber = DateTime.utc(localDate.year, localDate.month, localDate.day)
        .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final idx = dayNumber.abs() % challenges.length;
    return challenges[idx];
  }

  static DailyChallenge? byId(String id) {
    for (final c in challenges) {
      if (c.id == id) return c;
    }
    return null;
  }
}
