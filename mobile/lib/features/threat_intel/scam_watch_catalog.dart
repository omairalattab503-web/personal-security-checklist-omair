import '../../core/assets/cyberelle_assets.dart';
import 'threat_intel_models.dart';

/// Complete 12-entry bilingual **Scam Watch (مرصد الاحتيال الرقمي)** library.
///
/// NOTE: These are evergreen awareness entries (NOT claims of newly detected
/// incidents). Synthetic examples strictly use reserved domains (`example.com`,
/// `example.org`) and non-clickable plain text.
class ScamWatchCatalog {
  const ScamWatchCatalog._();

  static const String defaultReviewDate = '2026-12-31';

  static const List<ScamWatchEntry> all = [
    ScamWatchEntry(
      id: 'otp_theft',
      category: ThreatCategory.accountTakeover,
      titleAr: 'سرقة رمز التحقق (OTP)',
      titleEn: 'Verification Code Theft',
      summaryAr:
          'قد ينتحل المحتال شخصية موظف دعم أو شخص تعرفينه، ثم يطلب رمز التحقق الذي وصل إلى هاتفك بهدف الوصول إلى حسابك.',
      summaryEn:
          'A scammer may impersonate support staff or someone you know and request a verification code to gain access to your account.',
      howItBeginsAr:
          'تصلك رسالة نصية أو مكالمة أو رسالة من حساب صديقة مخترَق تخبرك أن رمزاً وصل بالخطأ وتطلب منك إرساله فوراً.',
      howItBeginsEn:
          'You receive a text, call, or message from a compromised friend account claiming a code was sent by mistake and asking for it urgently.',
      warningSignsAr: [
        'وصول رمز تحقق غير متوقع دون أن تحاولي تسجيل الدخول.',
        'شخص يطلب رمز OTP عبر الهاتف أو الدردشة.',
        'ضغط للاستجابة الفورية أو التهديد بإغلاق الحساب.',
        'ادّعاء أن الرمز مطلوب من فريق الدعم الفني.',
      ],
      warningSignsEn: [
        'Unexpected verification code when you did not log in.',
        'Someone requesting an OTP by phone or chat.',
        'Pressure to respond immediately or threat of account closure.',
        'A claim that the code is required for technical support.',
      ],
      exampleAr:
          'مثال تعليمي: «مرحباً، أنا من الدعم الفني، وصلتك رسالة برمز مكوّن من 6 أرقام لتأكيد هويتك؛ أرسليه لي خلال دقيقة لتجنّب إيقاف الحساب.»',
      exampleEn:
          'Educational example: "Hello, this is support. Send us the 6-digit code you just received within one minute to avoid account suspension."',
      protectiveActionsAr: [
        'لا تشاركي رموز التحقق مع أي شخص إطلاقاً.',
        'افتحي التطبيق الرسمي بنفسك وتحققّي من الإشعارات.',
        'راجعي الجلسات والأجهزة المرتبطة إن اشتبهتِ بمحاولات دخول.',
        'استخدمي خطوات استعادة الحساب الرسمية فقط.',
      ],
      protectiveActionsEn: [
        'Never share verification codes with anyone.',
        'Open the official application independently.',
        'Review active sessions if compromise is suspected.',
        'Use the official account recovery process.',
      ],
      whatToAvoidAr: [
        'إعادة توجيه رسائل التحقق أو قراءتها أثناء المكالمة.',
        'النقر على روابط التحقق المرسلة من غرباء.',
      ],
      whatToAvoidEn: [
        'Forwarding or reading verification codes aloud during a call.',
        'Tapping verification links sent by unknown contacts.',
      ],
      relatedLessonSlug: 'authentication',
      relatedCyberSosId: 'hacked_accounts',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'NCSC UK',
      sourceUrl: 'https://www.ncsc.gov.uk/',
      imageAsset: CyberelleAssets.sosHackedAccounts,
    ),
    ScamWatchEntry(
      id: 'fake_delivery',
      category: ThreatCategory.phishingSocialEngineering,
      titleAr: 'رسائل التوصيل المزيفة',
      titleEn: 'Fake Delivery Messages',
      summaryAr:
          'رسالة تدّعي وجود طرد متوقف أو رسوم توصيل غير مدفوعة، وتحاول دفعك إلى فتح رابط أو إدخال بيانات الدفع.',
      summaryEn:
          'An unexpected message claims that a parcel is delayed or requires an additional payment, directing the recipient to a suspicious link.',
      howItBeginsAr:
          'تصلك رسالة SMS أو واتساب تحمل رابطاً يبدو شبيهاً بشركة شحن وتطلب دفع مبلغ بسيط لإعادة الجدولة.',
      howItBeginsEn:
          'An SMS or messaging alert includes a lookalike delivery link asking for a small fee to reschedule a parcel.',
      warningSignsAr: [
        'إشعار توصيل غير متوقع دون طلب شراء.',
        'طلب دفع رسوم غير معتادة أو عاجلة.',
        'نطاق رابط مشبوه أو غير مطابق للشركة الرسمية.',
        'لغة استعجال مصطنعة مثل «سيُعاد الطرد اليوم».',
      ],
      warningSignsEn: [
        'Unexpected delivery notification with no pending order.',
        'Unusual fee or payment request.',
        'Suspicious or misspelled domain name.',
        'Artificial urgency such as "parcel returns today".',
      ],
      exampleAr:
          'مثال تعليمي: «تعذّر تسليم طردك رقم 4820. سددي الرسوم عبر الرابط: track-example.example.com لتجنّب الإلغاء.»',
      exampleEn:
          'Educational example: "Parcel #4820 could not be delivered. Pay the fee at track-example.example.com to prevent cancellation."',
      protectiveActionsAr: [
        'تحققي من أي طلب عبر التطبيق الرسمي لشركة الشحن أو المتجر.',
        'لا تستخدمي الرابط الموجود داخل الرسالة.',
        'لا تُدخلي بيانات بطاقتك في أي موقع غير موثوق.',
      ],
      protectiveActionsEn: [
        'Verify through the official delivery application.',
        'Do not use the link in the message.',
        'Do not enter payment details on an unverified website.',
      ],
      whatToAvoidAr: [
        'الرد على الرقم المرسِل أو إدخال بيانات البطاقة لحساب «رسوم رمزية».',
      ],
      whatToAvoidEn: [
        'Replying to the sender or submitting card details for a "tiny fee".',
      ],
      relatedLessonSlug: 'email',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/',
      imageAsset: CyberelleAssets.sosPhishingFraud,
    ),
    ScamWatchEntry(
      id: 'fake_job_offers',
      category: ThreatCategory.financialFraud,
      titleAr: 'عروض العمل الوهمية',
      titleEn: 'Fake Job Offers',
      summaryAr:
          'يستغل المحتالون الرغبة في الحصول على وظيفة أو دخل إضافي، وقد يطلبون رسوماً للتوظيف أو التدريب أو بيانات شخصية قبل التحقق من جهة العمل.',
      summaryEn:
          'Scammers advertise attractive jobs to obtain money or personal information, often requesting advance payments for recruitment or training.',
      howItBeginsAr:
          'تظهر إعلانات عمل عن بُعد براتب مرتفع ومهام بسيطة عبر منصات التواصل أو رسائل مباشرة، يليها طلب تحويل رسوم تفعيل أو صورة هوية.',
      howItBeginsEn:
          'Remote job ads with high pay and minimal tasks arrive via social media or DMs, followed by upfront fee requests or sensitive ID collection.',
      warningSignsAr: [
        'طلب رسوم مسبقة للتوظيف أو التدريب أو فتح «حساب عمل».',
        'راتب مرتفع بشكل غير واقعي مقابل مهام بسيطة.',
        'جهة توظيف غير موثقة أو بريد إلكتروني مجاني.',
        'ضغط لتقديم بيانات شخصية أو بنكية قبل المقابلة الرسمية.',
      ],
      warningSignsEn: [
        'Upfront recruitment, training, or activation fees.',
        'Unrealistically attractive salary for minimal duties.',
        'Unverified employer or generic free email address.',
        'Pressure to send sensitive ID or banking details early.',
      ],
      exampleAr:
          'مثال تعليمي: «وظيفة عن بُعد بدخل يومي مضمون! أدِعي رسوم التسجيل البالغة 25 دولاراً عبر الموقع jobs-example.example.org للبدء.»',
      exampleEn:
          'Educational example: "Guaranteed daily remote pay! Deposit a registration fee via jobs-example.example.org to unlock tasks."',
      protectiveActionsAr: [
        'تحققي من الشركة وموقعها الرسمي بشكل مستقل.',
        'لا تدفعي أي مبلغ مقابل وعد بوظيفة.',
        'تجنّبي إرسال وثائق حساسة قبل التأكد الكامل من عملية التوظيف.',
      ],
      protectiveActionsEn: [
        'Verify the employer independently.',
        'Do not pay for the promise of employment.',
        'Avoid sending sensitive documents before verifying the recruitment process.',
      ],
      whatToAvoidAr: [
        'استلام أموال وتحويلها بالنيابة عن جهة غير معروفة.',
      ],
      whatToAvoidEn: [
        'Receiving or forwarding money on behalf of an unverified employer.',
      ],
      relatedLessonSlug: 'personal-finance',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/articles/job-scams',
      imageAsset: CyberelleAssets.learningPhishingScams,
    ),
    ScamWatchEntry(
      id: 'romance_scams',
      category: ThreatCategory.financialFraud,
      titleAr: 'الاحتيال العاطفي',
      titleEn: 'Romance Scams',
      summaryAr:
          'يبني المحتال علاقة عاطفية أو علاقة ثقة عبر الإنترنت، ثم يستغلها لطلب المال أو تقديم فرص استثمار مشبوهة.',
      summaryEn:
          'A scammer builds an emotional relationship online before requesting money or promoting fraudulent investment opportunities.',
      howItBeginsAr:
          'يبدأ التواصل بودّ وسرعة غير معتادين عبر حساب جذّاب، ثم تتطور المحادثة إلى ظروف مالية طارئة أو «فرصة استثمار مضمونة».',
      howItBeginsEn:
          'Contact starts warmly and escalates unusually fast, eventually turning into sudden emergencies or "guaranteed investment tips".',
      warningSignsAr: [
        'أعذار متكررة لتجنّب اللقاء أو مكالمات الفيديو الحية.',
        'أزمات مالية مفاجئة أو طلب مساعدات عاجلة.',
        'طلب تحويل أموال أو بطاقات هدايا أو عملات رقمية.',
        'الضغط للاستثمار في منصة غير معروفة.',
      ],
      warningSignsEn: [
        'Repeated excuses for avoiding in-person or live video meetings.',
        'Sudden financial emergencies.',
        'Requests for money, gift cards, or crypto transfers.',
        'Pressure to invest in unfamiliar platforms.',
      ],
      exampleAr:
          'مثال تعليمي: «أنا مسافر وعلقت حساباتي البنكية مؤقتاً، هل يمكنكِ تحويل مبلغ مؤقت أو الاستثمار معي في منصة invest-example.example.com؟»',
      exampleEn:
          'Educational example: "My bank froze while traveling — could you send a temporary transfer or invest via invest-example.example.com?"',
      protectiveActionsAr: [
        'لا تُرسلي أموالاً لشخص تعرّفتِ عليه عبر الإنترنت دون تحقق مستقل.',
        'ناقشي الموقف مع شخص تثقين به للحصول على رأي محايد.',
        'تحققي من الهوية بطرق مستقلة وموثوقة.',
        'أبلغي عن الحسابات المشبوهة عبر أدوات المنصة الرسمية.',
      ],
      protectiveActionsEn: [
        'Do not send money to an unverified online contact.',
        'Discuss the situation with someone you trust.',
        'Verify identity independently.',
        'Report suspicious accounts through official platform tools.',
      ],
      whatToAvoidAr: [
        'إرسال صور خاصة أو مستندات شخصية لشخص لم تتحققي من هويته.',
      ],
      whatToAvoidEn: [
        'Sending private photos or identity documents to an unverified contact.',
      ],
      relatedLessonSlug: 'human-aspect',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/articles/what-know-about-romance-scams',
      imageAsset: CyberelleAssets.learningSafeCommunication,
    ),
    ScamWatchEntry(
      id: 'fake_support',
      category: ThreatCategory.identityImpersonation,
      titleAr: 'انتحال حسابات الدعم الفني',
      titleEn: 'Fake Support Accounts',
      summaryAr:
          'قد يدّعي حساب مزيف أنه يمثل فريق دعم إحدى المنصات ويطلب كلمة المرور أو رمز التحقق أو رسوماً لاستعادة الحساب.',
      summaryEn:
          'An impersonator claims to represent platform support and requests credentials, verification codes, or recovery payments.',
      howItBeginsAr:
          'بعد تعليق مشكلة تقنية أو فقدان الوصول لحساب، يراسلك حساب باسم مشابه لشعار المنصة ويعرض «استرجاع الحساب مقابل رسوم أو بيانات الدخول».',
      howItBeginsEn:
          'After posting about an account issue, a lookalike support handle messages offering recovery in exchange for credentials or fees.',
      warningSignsAr: [
        'تواصل الدعم الرسمي معك فجأة عبر رسائل خاصة.',
        'طلب كلمة المرور أو رمز التحقق.',
        'طلب رسوم مالية لاسترجاع حساب مجاني.',
      ],
      warningSignsEn: [
        'Unsolicited DM from an account claiming to be support.',
        'Asking for your password or OTP.',
        'Charging fees to recover a free account.',
      ],
      exampleAr:
          'مثال تعليمي: «تم استلام طلب استعادة حسابك؛ تواصلي عبر support-example.example.org وأرسلي كلمة المرور الحالية لإتمام التحقق.»',
      exampleEn:
          'Educational example: "We received your recovery request — visit support-example.example.org and share your current password."',
      protectiveActionsAr: [
        'تواصلي مع الدعم من داخل التطبيق أو الموقع الرسمي فقط.',
        'لا تشاركي كلمة المرور أو رمز التحقق أبداً.',
        'تجنّبي دفع أي مبالغ لخدمات استعادة حسابات غير موثقة.',
      ],
      protectiveActionsEn: [
        'Access support through the official application.',
        'Never share passwords or verification codes.',
        'Avoid paying unverified account recovery services.',
      ],
      whatToAvoidAr: [
        'تثبيت تطبيقات تحكّم عن بُعد بناءً على طلب حساب مجهول.',
      ],
      whatToAvoidEn: [
        'Installing remote-access tools requested by an unknown support account.',
      ],
      relatedLessonSlug: 'social-media',
      relatedCyberSosId: 'impersonation_identity',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/',
      imageAsset: CyberelleAssets.sosImpersonationIdentity,
    ),
    ScamWatchEntry(
      id: 'digital_blackmail',
      category: ThreatCategory.onlineBlackmail,
      titleAr: 'الابتزاز الإلكتروني',
      titleEn: 'Digital Blackmail',
      summaryAr:
          'قد يهدد شخص بنشر معلومات أو صور خاصة بهدف إجبار الضحية على دفع المال أو تنفيذ طلبات أخرى. الذنب ليس ذنبك أبداً.',
      summaryEn:
          'An individual threatens to disclose private information or images to pressure a victim into payment or other demands. It is never the victim’s fault.',
      howItBeginsAr:
          'غالباً يبدأ برسالة تهديد مفاجئة أو بعد استدراج عبر محادثة طويلة، يتبعها ضغط نفسي ومهلة قصيرة للدفع.',
      howItBeginsEn:
          'Often begins with a sudden threat or after prolonged manipulation, followed by intense pressure and short payment deadlines.',
      warningSignsAr: [
        'تهديد بنشر صور أو محادثات خاصة.',
        'فرض مهلة زمنية قصيرة وإشاعة الخوف.',
        'مطالبة بمبالغ مالية أو مواد إضافية مقابل الصمت.',
      ],
      warningSignsEn: [
        'Threatening to expose private photos or messages.',
        'Imposing tight deadlines to cause panic.',
        'Demanding money or additional material for silence.',
      ],
      exampleAr:
          'مثال تعليمي (وصف غير حساس): «رسالة تهديد تطالب بمبلغ مالي أو تنفيذ طلب خلال ساعات مع التلويح بنشر بيانات شخصية.»',
      exampleEn:
          'Educational example (non-explicit): "A threatening message demanding payment within hours under threat of leaking personal information."',
      protectiveActionsAr: [
        'لا تُرسلي أي صور أو مواد خاصة إضافية.',
        'لا تدفعي للمبتز؛ فالدفع لا يوقف التهديد غالباً.',
        'تجنّبي الدخول في مواجهة أو جدال معه.',
        'احتفظي بالأدلة ذات الصلة بأمان متى لم يزد ذلك الخطر.',
        'تواصلي مع شخص تثقين به طلباً للدعم.',
        'افتحي مسار الاستجابة في Cyber SOS داخل التطبيق.',
      ],
      protectiveActionsEn: [
        'Do not send additional private material.',
        'Do not pay the blackmailer.',
        'Avoid confronting the perpetrator.',
        'Preserve relevant evidence safely when doing so does not increase danger.',
        'Seek support from a trusted person.',
        'Open the existing Cyber SOS workflow.',
      ],
      whatToAvoidAr: [
        'لوم نفسك أو التزام الصمت بدافع الخوف.',
        'رفع أي صور حساسة إلى تطبيقات أو منصات غير موثوقة.',
      ],
      whatToAvoidEn: [
        'Blaming yourself or staying isolated out of fear.',
        'Uploading sensitive images to untrusted apps or services.',
      ],
      relatedLessonSlug: 'human-aspect',
      relatedCyberSosId: 'blackmail_extortion',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'StopNCII.org',
      sourceUrl: 'https://stopncii.org/how-it-works/',
      imageAsset: CyberelleAssets.sosBlackmailExtortion,
      isSensitiveSafetyEntry: true,
    ),
    ScamWatchEntry(
      id: 'account_impersonation',
      category: ThreatCategory.identityImpersonation,
      titleAr: 'انتحال الهوية الرقمية',
      titleEn: 'Account Impersonation',
      summaryAr:
          'قد ينشئ المحتال حساباً مزيفاً باستخدام اسم شخص آخر أو صوره لخداع معارفه أو الإضرار بسمعته.',
      summaryEn:
          'An impersonator creates a fraudulent profile using another person’s name or photographs to deceive others.',
      howItBeginsAr:
          'يُلاحظ من قِبَل الأهل أو الصديقات وجود حساب ثانٍ ينسخ الصورة والاسم والوصف ويضيف المتابِعات.',
      howItBeginsEn:
          'Friends or family spot a duplicate account copying your name, photo, and bio and adding followers.',
      warningSignsAr: [
        'حساب جديد يستخدم اسمك أو صورك دون علمك.',
        'تواصل ذلك الحساب مع متابعيك لطلب أموال أو روابط.',
        'استخدام رابط قريب من اسم المستخدم الأصلي مع رمز أو شرطة إضافية.',
      ],
      warningSignsEn: [
        'A new account using your name or photos without permission.',
        'That profile messaging your contacts for money or links.',
        'Lookalike handle with extra dots, underscores, or numbers.',
      ],
      exampleAr:
          'مثال تعليمي: حساب ينتحل اسمك ويرسل لصديقاتك: «هذا حسابي الجديد، أضفيني هنا ولا تتواصلي مع الحساب القديم.»',
      exampleEn:
          'Educational example: A fake profile messaging your friends: "This is my new account, add me here and ignore my old one."',
      protectiveActionsAr: [
        'احتفظي برابط الحساب المزيف ولقطات شاشة غير حساسة كأدلة.',
        'أبلغي عن انتحال الشخصية عبر أدوات المنصة الرسمية.',
        'نبّهي الأشخاص الموثوقين عندما يكون ذلك آمناً ومناسباً.',
        'راجعي إعدادات الخصوصية وقائمة المتابعين.',
      ],
      protectiveActionsEn: [
        'Preserve the profile URL and relevant non-sensitive evidence.',
        'Report impersonation through the official platform.',
        'Inform trusted contacts when appropriate and safe.',
        'Review privacy settings.',
      ],
      whatToAvoidAr: [
        'مهاجمة الحساب علناً بما يزيد التفاعل معه أو نشر بياناتك الشخصية.',
      ],
      whatToAvoidEn: [
        'Publicly confronting the fake account or sharing private evidence.',
      ],
      relatedLessonSlug: 'social-media',
      relatedCyberSosId: 'impersonation_identity',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'Instagram Help Center',
      sourceUrl: 'https://help.instagram.com/',
      imageAsset: CyberelleAssets.sosImpersonationIdentity,
    ),
    ScamWatchEntry(
      id: 'ai_voice_impersonation',
      category: ThreatCategory.aiPoweredScams,
      titleAr: 'انتحال الصوت بالذكاء الاصطناعي',
      titleEn: 'AI Voice Impersonation',
      summaryAr:
          'يمكن استخدام تقنيات توليد الصوت لتقليد صوت شخص معروف، مما يجعل طلبات المال أو المساعدة العاجلة أكثر إقناعاً.',
      summaryEn:
          'Synthetic voice technology can imitate familiar voices, making fraudulent emergency or payment requests more convincing.',
      howItBeginsAr:
          'تصلك مكالمة أو رسالة صوتية قصيرة بصوت قريب أو مدير تطلب مساعدة مالية عاجلة مع نبرة قلق وضغط.',
      howItBeginsEn:
          'A short call or voice note resembling a relative or manager urges an immediate financial transfer.',
      warningSignsAr: [
        'طلب مال أو بيانات عاجلة عبر رسالة صوتية أو مكالمة قصيرة.',
        'نبرة خوف أو ضغط لمنعك من التحقق.',
        'إصرار على عدم التواصل عبر الرقم المعروف سابقاً.',
      ],
      warningSignsEn: [
        'Urgent money or data request via voice note or brief call.',
        'Emotional urgency discouraging verification.',
        'Refusal to speak via a previously known number.',
      ],
      exampleAr:
          'مثال تعليمي: «أنا في موقف طارئ ولا أستطيع التحدث طويلاً، حوّلي المبلغ الآن ولا تتصلي برقمي المعتاد.» (دون الجزم بتقنية التوليد إلا بدليل موثوق.)',
      exampleEn:
          'Educational example: "It is an emergency, transfer now and do not call my regular number." (Do not claim audio is AI-generated without reliable evidence.)',
      protectiveActionsAr: [
        'تحققي من الطلب عبر قناة تواصل مستقلة ومختلفة.',
        'اتصلي بالشخص باستخدام رقمه المعروف سابقاً.',
        'لا تحوّلي أي مال اعتماداً على رسالة صوتية وحدها.',
      ],
      protectiveActionsEn: [
        'Verify the request through an independent communication channel.',
        'Contact the person using a previously known number.',
        'Do not transfer money based solely on a voice message.',
      ],
      whatToAvoidAr: [
        'التصرف بدافع الذعر أو الجزم بأن تسجيلاً ما مولّد بالذكاء الاصطناعي بلا دليل.',
      ],
      whatToAvoidEn: [
        'Acting out of panic or claiming a recording is AI-generated without evidence.',
      ],
      relatedLessonSlug: 'human-aspect',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/',
      imageAsset: CyberelleAssets.learningAdvancedAwareness,
    ),
    ScamWatchEntry(
      id: 'fake_giveaways',
      category: ThreatCategory.phishingSocialEngineering,
      titleAr: 'المسابقات والجوائز الوهمية',
      titleEn: 'Fake Giveaways',
      summaryAr:
          'عروض تدّعي فوزك بهاتف أو جائزة نقدية، وتطلب دفع «رسوم شحن/تخليص» أو تسجيل الدخول بحسابك لاستلامها.',
      summaryEn:
          'Promotions claiming you won a prize or cash giveaway, demanding claim fees or account logins to release it.',
      howItBeginsAr:
          'تظهر تعليقات أو رسائل من حسابات تشبه علامات تجارية شهيرة تدعوك إلى رابط خارجي لتأكيد الفوز.',
      howItBeginsEn:
          'Comments or DMs from lookalike brand accounts direct you to an external page to claim a supposed win.',
      warningSignsAr: [
        'الفوز بمسابقة لم تشاركي فيها.',
        'طلب رسوم لاستلام الجائزة.',
        'طلب كلمة المرور أو رمز التحقق.',
      ],
      warningSignsEn: [
        'Winning a contest you never entered.',
        'Unexpected prize-claim fees.',
        'Requesting passwords or verification codes.',
      ],
      exampleAr:
          'مثال تعليمي: «مبروك فزتِ بقسيمة تسوق! أدِعي رسوم التسليم عبر prize-example.example.com خلال ساعتين.»',
      exampleEn:
          'Educational example: "Congrats! Pay delivery fees at prize-example.example.com within two hours to claim your voucher."',
      protectiveActionsAr: [
        'تحققي من الجهة المنظّمة عبر حسابها الرسمي الموثق.',
        'لا تدفعي أي رسوم غير متوقعة لاستلام جائزة.',
        'لا تفصحي عن كلمات المرور أو رموز التحقق.',
      ],
      protectiveActionsEn: [
        'Verify the organizer independently.',
        'Do not pay unexpected prize-claim fees.',
        'Do not disclose passwords or verification codes.',
      ],
      whatToAvoidAr: [
        'مشاركة المنشور مع صديقاتك كشرط لاستلام الجائزة.',
      ],
      whatToAvoidEn: [
        'Sharing suspicious giveaway links with friends.',
      ],
      relatedLessonSlug: 'social-media',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/',
      imageAsset: CyberelleAssets.learningSocialMedia,
    ),
    ScamWatchEntry(
      id: 'suspicious_qr',
      category: ThreatCategory.phishingSocialEngineering,
      titleAr: 'رموز QR المشبوهة',
      titleEn: 'Suspicious QR Codes',
      summaryAr:
          'قد تُستخدم رموز QR مزيفة أو ملصَقة فوق رموز رسمية لتوجيهك إلى صفحات تصيّد أو طلبات دفع غير موثوقة.',
      summaryEn:
          'Tampered or fraudulent QR codes can direct users to phishing login pages or unauthorized payment requests.',
      howItBeginsAr:
          'ملصق QR على موقف أو طاولة أو رسالة بريدية يدعوك لمسحه بسرعة لتسجيل الدخول أو دفع فاتورة.',
      howItBeginsEn:
          'A sticker placed over an official sign or an emailed QR image prompts quick scanning to pay or sign in.',
      warningSignsAr: [
        'ملصق موضوع فوق رمز آخر في الأماكن العامة.',
        'رابط معاينة غريب أو مختصر لا يطابق الجهة.',
        'طلب إدخال بيانات الدخول أو البطاقة فور المسح.',
      ],
      warningSignsEn: [
        'Sticker placed over an existing code in public.',
        'Unfamiliar or shortened preview URL.',
        'Unexpected prompt to enter credentials or card info.',
      ],
      exampleAr:
          'مثال تعليمي: رسالة تحتوي رمز QR مكتوب عليها: «امسحي الرمز لتجديد المصادقة على qr-example.example.org.»',
      exampleEn:
          'Educational example: A notice featuring a QR code saying "Scan to renew MFA at qr-example.example.org."',
      protectiveActionsAr: [
        'افحصي الرابط الذي يظهر في المعاينة قبل المتابعة.',
        'تحققي من طلبات الدفع عبر القنوات والتطبيقات الرسمية.',
        'تجنّبي إدخال بيانات الدخول في صفحات غير متوقعة.',
      ],
      protectiveActionsEn: [
        'Inspect the destination before proceeding.',
        'Verify payment requests through official channels.',
        'Avoid entering credentials on unexpected pages.',
      ],
      whatToAvoidAr: [
        'تفعيل خيار الفتح التلقائي للروابط عند مسح رموز QR.',
      ],
      whatToAvoidEn: [
        'Allowing cameras to auto-open scanned URLs without previewing.',
      ],
      relatedLessonSlug: 'web-browsing',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/',
      imageAsset: CyberelleAssets.learningPhishingScams,
    ),
    ScamWatchEntry(
      id: 'online_shopping_fraud',
      category: ThreatCategory.financialFraud,
      titleAr: 'احتيال التسوق الإلكتروني',
      titleEn: 'Online Shopping Fraud',
      summaryAr:
          'متاجر وهمية تعرض منتجات بأسعار مغرية للغاية وتختفي بعد الدفع أو ترسل سلعاً غير مطابقة.',
      summaryEn:
          'Fraudulent online shops advertise heavily discounted goods and vanish after payment or deliver counterfeit items.',
      howItBeginsAr:
          'إعلان مموّل على منصات التواصل يقود إلى متجر حديث بدون بيانات واضحة أو طرق دفع محمية.',
      howItBeginsEn:
          'A social media ad links to a newly created shop lacking verified contact info or buyer-protected payment options.',
      warningSignsAr: [
        'أسعار أقل بكثير من المعتاد مع عدّاد وقت تنازلي.',
        'الدفع محصور بتحويل مباشر أو طرق غير قابلة للاسترداد.',
        'غياب سياسة إرجاع واضحة أو تقييمات مستقلة.',
      ],
      warningSignsEn: [
        'Prices far below market value with urgent countdown timers.',
        'Unusual non-reversible payment methods only.',
        'Missing return policy or verifiable independent reviews.',
      ],
      exampleAr:
          'مثال تعليمي: متجر shop-example.example.com يعرض خصم 90% ويقبل التحويل البنكي المباشر فقط.',
      exampleEn:
          'Educational example: A storefront at shop-example.example.com offering 90% off via direct transfer only.',
      protectiveActionsAr: [
        'تحققي من هوية البائع وبيانات تواصله الفعلية.',
        'ابحثي عن سمعة المتجر من مصادر مستقلة.',
        'تجنّبي طرق الدفع غير المعتادة.',
        'فضّلي وسائل الدفع التي توفّر حماية للمشتري.',
      ],
      protectiveActionsEn: [
        'Verify the seller.',
        'Review independent reputation information.',
        'Avoid unusual payment methods.',
        'Prefer payment methods with appropriate buyer protections.',
      ],
      whatToAvoidAr: [
        'إدخال بيانات بطاقتك على صفحة لا تستخدم HTTPS أو لا تعرفين مالكها.',
      ],
      whatToAvoidEn: [
        'Entering card details on unfamiliar pages or unencrypted sites.',
      ],
      relatedLessonSlug: 'personal-finance',
      relatedCyberSosId: 'phishing_fraud',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'FTC Consumer Advice',
      sourceUrl: 'https://consumer.ftc.gov/',
      imageAsset: CyberelleAssets.learningFundamentals,
    ),
    ScamWatchEntry(
      id: 'unwanted_location_tracking',
      category: ThreatCategory.digitalHarassment,
      titleAr: 'التتبع غير المرغوب للموقع',
      titleEn: 'Unwanted Location Tracking',
      summaryAr:
          'قد تُستخدم إعدادات مشاركة الموقع أو صلاحيات التطبيقات أو وصول غير مصرح به للحسابات لمعرفة تحركات شخص دون رضاه.',
      summaryEn:
          'Shared location settings, app permissions, or unauthorized account access may be misused to track someone without consent.',
      howItBeginsAr:
          'مشاركة موقع سابقة نُسيت مفعّلة، أو جهاز مشترك/وصول شخص سابق إلى الحساب، أو تطبيق غير معروف يطلب صلاحية الموقع الدائم.',
      howItBeginsEn:
          'A forgotten location share, prior access to an account or device, or an unfamiliar app requesting continuous location access.',
      warningSignsAr: [
        'ظهور أيقونة الموقع باستمرار دون استخدام خرائط.',
        'معرفة شخص آخر بأماكنك دون أن تخبريه.',
        'أجهزة غير معروفة مرتبطة بحسابك.',
      ],
      warningSignsEn: [
        'Location indicator stays active unexpectedly.',
        'Someone knows your whereabouts without you sharing them.',
        'Unrecognized devices signed into your account.',
      ],
      exampleAr:
          'مثال تعليمي: اكتشاف تفعيل مشاركة الموقع المباشر في تطبيق مراسلة أو خريطة لجهة اتصال قديمة.',
      exampleEn:
          'Educational example: Discovering live location sharing remained active for an old contact inside a maps or messaging app.',
      protectiveActionsAr: [
        'راجعي إعدادات مشاركة الموقع في النظام والتطبيقات.',
        'راجعي الأجهزة المرتبطة بحسابك وصلاحيات التطبيقات.',
        'استخدمي جهازاً موثوقاً عند الاشتباه بوجود اختراق.',
        'راعي سلامتك الشخصية قبل تغيير أي إعداد قد ينبّه شخصاً مؤذياً.',
        'اطلبي الدعم من شخص موثوق عند الحاجة.',
      ],
      protectiveActionsEn: [
        'Review location-sharing settings.',
        'Review account access and application permissions.',
        'Use a trusted device when compromise is suspected.',
        'Consider personal safety before changing settings that could alert an abusive person.',
        'Seek trusted human support when necessary.',
      ],
      whatToAvoidAr: [
        'تغيير الإعدادات فوراً دون خطة أمان إن كان هناك احتمال خطر جسدي.',
      ],
      whatToAvoidEn: [
        'Disabling sharing abruptly without a safety plan if physical harm is a risk.',
      ],
      relatedLessonSlug: 'mobile-devices',
      relatedCyberSosId: 'harassment_stalking',
      lastReviewedDate: defaultReviewDate,
      sourceName: 'Apple Security Releases',
      sourceUrl: 'https://support.apple.com/en-us/100100',
      imageAsset: CyberelleAssets.sosHarassmentStalking,
      isSensitiveSafetyEntry: true,
    ),
  ];

  static ScamWatchEntry? byId(String id) {
    for (final e in all) {
      if (e.id == id) return e;
    }
    return null;
  }
}
