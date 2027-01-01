import 'package:flutter/material.dart';

import 'threat_intel_models.dart';

/// Curated **Social Platform Safety Center (مركز أمان منصات التواصل)** and
/// **Women's Digital Safety Resources** repository.
///
/// Asset honesty note:
/// - No finalized licensed social-media icon library package was present at
///   build time (only raw scratch files outside the repo). Therefore every
///   platform uses a clean monogram badge with an optional `iconAsset` slot
///   ready for future licensed brand-mark delivery.
class PlatformSafetyRepository {
  const PlatformSafetyRepository._();

  static const String reviewedDate = '2026-12-31';

  static const List<WomensSafetyResource> womensSafetyResources = [
    WomensSafetyResource(
      id: 'stopncii',
      name: 'StopNCII.org',
      eligibilityAr: 'للبالغات والبالغين (18 عاماً فأكثر) وقت إنشاء المحتوى.',
      eligibilityEn: 'For adults (18 years or older) depicted in the imagery.',
      descriptionAr:
          'أداة مجانية تساعدك على إنشاء بصمة رقمية (تجزئة/Hash) محلياً للصور أو المقاطع الخاصة على جهازك لمنع انتشارها على المنصات المشاركة.',
      descriptionEn:
          'A free service that helps eligible adults generate digital fingerprints (hashes) of intimate images or videos locally on their own device.',
      privacyNoteAr:
          'لا تُرفع الصورة الأصلية إلى الخدمة أثناء إنشاء البصمة الرقمية — يُرسل الرمز الرقمي فقط. لا ترفعي أبداً صوراً خاصة إلى CYBERELLE.',
      privacyNoteEn:
          'The original image is not uploaded to StopNCII during its hashing process — only the hash is shared. Never upload intimate images into CYBERELLE.',
      limitationAr:
          'تعمل الخدمة مع المنصات المشاركة فقط؛ ولا يمكن ضمان إزالة المحتوى من الإنترنت بالكامل أو استبدال الدعم القانوني والمحلي.',
      limitationEn:
          'Participating platforms may use the hashes to detect matching content, but no tool can guarantee complete removal from the entire internet.',
      officialUrl: 'https://stopncii.org/how-it-works/',
    ),
    WomensSafetyResource(
      id: 'takeitdown',
      name: 'Take It Down (NCMEC)',
      eligibilityAr:
          'مخصّصة للمحتوى الخاص المصوّر عندما كان الشخص الظاهر فيه دون سن 18 عاماً (حتى لو أصبح بالغاً الآن).',
      eligibilityEn:
          'Intended for intimate imagery created when the depicted person was under 18 (even if currently an adult).',
      descriptionAr:
          'تساعد في إنشاء بصمة رقمية محلياً على جهازك وإرسالها فقط إلى المنصات المشاركة للمساعدة في منع نشر المحتوى أو إزالته.',
      descriptionEn:
          'Generates a local cryptographic hash on your device so participating platforms can detect and help remove or block matching imagery.',
      privacyNoteAr:
          'تبقى الصورة على جهازك ولا يطّلع عليها أي موظف أثناء إنشاء البصمة. لا تحمّلي أو تعيدي إرسال أي صور خاصة لقُصّر إلى أي جهة غير رسمية.',
      privacyNoteEn:
          'The media file remains on your device and is never uploaded. Never download, forward, or upload intimate imagery of minors into CYBERELLE.',
      limitationAr:
          'هذا مورد دولي يكمّل ولا يحل محل الجهات المختصة أو شخص بالغ موثوق. في حالات الخطر الجسدي الفوري، أعطي الأولوية لسلامتك الشخصية.',
      limitationEn:
          'International resource supplementing — not replacing — trusted adults and appropriate local authorities. Prioritize immediate physical safety.',
      officialUrl: 'https://takeitdown.ncmec.org/',
    ),
  ];

  static const List<SocialPlatformGuide> platforms = [
    SocialPlatformGuide(
      id: 'instagram',
      name: 'Instagram',
      monogram: 'IG',
      accentColor: Color(0xFFD62976),
      taglineAr: 'تأمين الحساب والرسائل والتحكم بالخصوصية والبلاغات.',
      taglineEn: 'Account security, messaging controls, privacy, and reporting.',
      officialHelpUrl: 'https://help.instagram.com/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['social-media', 'authentication'],
      importantNoteAr:
          'قد تختلف مسمّيات ومواضع بعض القوائم قليلاً بين Android وiOS وتحديثات التطبيق.',
      importantNoteEn:
          'Menu labels may vary slightly across Android, iOS, and app updates.',
      sections: [
        PlatformGuidanceSection(
          titleAr: 'المصادقة الثنائية وجلسات الدخول',
          titleEn: '2FA & Active Login Sessions',
          icon: Icons.verified_user_outlined,
          bulletsAr: [
            'افتحي مركز الحسابات (Accounts Center) وفعّلي المصادقة الثنائية عبر تطبيق مصادقة بدلاً من SMS متى أتيح.',
            'راجعي «نشاط تسجيل الدخول» وأخرجي أي جهاز أو موقع غير مألوف.',
            'استخدمي كلمة مرور فريدة واحفظي رموز الاسترداد في مكان آمن.',
          ],
          bulletsEn: [
            'Open Accounts Center and enable two-factor authentication using an authenticator app when available.',
            'Review Login Activity and sign out any unrecognized device or location.',
            'Use a unique password and store backup codes safely offline.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الخصوصية والرسائل والإشارات',
          titleEn: 'Privacy, DMs & Mentions',
          icon: Icons.lock_outline_rounded,
          bulletsAr: [
            'اضبطي الحساب إلى «خاص» (Private) إذا كنتِ ترغبين بالتحكم الكامل بمن يرى منشوراتك.',
            'راجعي صلاحيات الرسائل لمنع الغرباء من مراسلتك مباشرة.',
            'قيّدي الإشارات (Tags) والمنشن (Mentions) لتفادي الحسابات المزعجة.',
          ],
          bulletsEn: [
            'Switch to a Private account if you want to approve followers.',
            'Adjust message delivery controls to restrict unknown senders.',
            'Limit who can tag or mention your account.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الحظر والإبلاغ وانتحال الهوية والاسترداد',
          titleEn: 'Blocking, Reporting & Recovery',
          icon: Icons.flag_outlined,
          bulletsAr: [
            'استخدمي الحظر (Block) والتقييد (Restrict) والإبلاغ الرسمي عند المضايقة أو الانتحال.',
            'تحققي من بريد الأمان الرسمي داخل إعدادات الحساب نفسه قبل النقر على أي رسالة بريد إلكتروني.',
            'احتفظي ببريد واسترداد هاتف محدثَين لتسهيل استعادة الحساب.',
          ],
          bulletsEn: [
            'Use Block, Restrict, and official reporting tools for harassment or impersonation.',
            'Verify supposed Instagram emails inside the in-app security email log.',
            'Keep recovery email and phone updated.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'whatsapp',
      name: 'WhatsApp',
      monogram: 'WA',
      accentColor: Color(0xFF16A34A),
      taglineAr: 'التحقق بخطوتين والأجهزة المرتبطة وخصوصية المجموعات.',
      taglineEn: 'Two-step verification, linked devices, and group privacy.',
      officialHelpUrl: 'https://faq.whatsapp.com/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['messaging', 'authentication'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'التحقق بخطوتين وحماية رمز التفعيل',
          titleEn: 'Two-Step Verification & OTP Safety',
          icon: Icons.pin_outlined,
          bulletsAr: [
            'فعّلي التحقق بخطوتين (Two-Step Verification) برمز PIN خاص وبريد استرداد.',
            'لا تشاركي رمز التفعيل المكوّن من 6 أرقام مع أي شخص حتى لو كان معروفاً.',
          ],
          bulletsEn: [
            'Enable Two-Step Verification with a unique PIN and recovery email.',
            'Never share the 6-digit registration code with anyone.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الأجهزة المرتبطة وخصوصية الملف والمجموعات',
          titleEn: 'Linked Devices & Privacy Controls',
          icon: Icons.devices_outlined,
          bulletsAr: [
            'راجعي «الأجهزة المرتبطة» بانتظام وأزيلي أي جلسة ويب أو جهاز غير معروف.',
            'تحكّمي بمن يرى صورتك الشخصية وآخر ظهور ومعلوماتك، ومن يستطيع إضافتك للمجموعات.',
            'فعّلي خيار «إسكات المتصلين غير المعروفين» عند الحاجة.',
          ],
          bulletsEn: [
            'Regularly review Linked Devices and log out unrecognized sessions.',
            'Restrict profile photo, Last Seen, and who can add you to groups.',
            'Enable Silence Unknown Callers when appropriate.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الحظر والإبلاغ عن الرسائل المشبوهة',
          titleEn: 'Blocking & Reporting Suspicious Messages',
          icon: Icons.block_rounded,
          bulletsAr: [
            'استخدمي الإبلاغ والحظر فوراً للرسائل التي تطلب رموزاً أو تحويلات مالية.',
            'تجنّبي فتح الروابط المختصرة أو الملفات غير المتوقعة داخل المحادثات.',
          ],
          bulletsEn: [
            'Block and report messages requesting codes or transfers immediately.',
            'Avoid opening unexpected links or attachments in chats.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'facebook',
      name: 'Facebook',
      monogram: 'FB',
      accentColor: Color(0xFF2563EB),
      taglineAr: 'أمان الحساب ومراجعة الجلسات وخصوصية الملف الشخصي.',
      taglineEn: 'Account security, session review, and profile privacy.',
      officialHelpUrl: 'https://www.facebook.com/help/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['social-media', 'authentication'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'الحماية والمصادقة والجلسات',
          titleEn: 'Security, 2FA & Active Sessions',
          icon: Icons.security_rounded,
          bulletsAr: [
            'فعّلي المصادقة الثنائية عبر تطبيق مصادقة أو مفتاح أمان.',
            'راجعي قائمة «الأماكن التي سجّلتِ الدخول منها» وسجّلي الخروج من الجلسات القديمة.',
            'فعّلي تنبيهات تسجيل الدخول غير المعروف.',
          ],
          bulletsEn: [
            'Enable 2FA via an authenticator app or security key.',
            'Inspect active sessions and log out unfamiliar devices.',
            'Turn on unrecognized login alerts.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الخصوصية والانتحال والاسترداد',
          titleEn: 'Privacy, Impersonation & Recovery',
          icon: Icons.privacy_tip_outlined,
          bulletsAr: [
            'أجري فحص الخصوصية (Privacy Checkup) لتحديد جمهور المنشورات وقائمة الأصدقاء.',
            'أبلغي عن الحسابات المنتحلة أو الرسائل المشبوهة عبر أدوات المساعدة الرسمية.',
          ],
          bulletsEn: [
            'Run Privacy Checkup to limit post and friend-list visibility.',
            'Report impersonation profiles and scam messages through official tools.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'telegram',
      name: 'Telegram',
      monogram: 'TG',
      accentColor: Color(0xFF0284C7),
      taglineAr: 'التحقق بخطوتين وإدارة الجلسات والفرق بين المحادثات السحابية والسرية.',
      taglineEn: '2-Step verification, sessions, and Cloud vs Secret Chats.',
      officialHelpUrl: 'https://telegram.org/faq',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['messaging', 'authentication'],
      importantNoteAr:
          'تنويه تقني دقيق: المحادثات السحابية العادية في Telegram ليست مشفّرة من طرف إلى طرف (E2EE) تلقائياً — بل تُشفَّر بين الجهاز والخادم. فقط «المحادثات السرية» (Secret Chats) توفر تشفيراً من طرف إلى طرف.',
      importantNoteEn:
          'Accuracy note: Regular Telegram cloud chats are NOT end-to-end encrypted by default — only Secret Chats provide end-to-end encryption.',
      sections: [
        PlatformGuidanceSection(
          titleAr: 'التحقق بخطوتين وقفل التطبيق والجلسات',
          titleEn: '2-Step Verification & Active Sessions',
          icon: Icons.vpn_key_outlined,
          bulletsAr: [
            'فعّلي كلمة مرور التحقق بخطوتين (Two-Step Verification) مع بريد استرداد.',
            'راجعي «الأجهزة» (Active Sessions) بانتظام وأنهي أي جلسة غير معروفة.',
            'يمكنكِ تفعيل رمز قفل للتطبيق (Passcode Lock) على جهازك.',
          ],
          bulletsEn: [
            'Enable a Two-Step Verification cloud password with recovery email.',
            'Regularly audit Active Sessions and terminate unknown devices.',
            'Optionally configure an in-app Passcode Lock.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'إخفاء الرقم وإعدادات المجموعات والمحادثات السرية',
          titleEn: 'Phone Privacy, Groups & Secret Chats',
          icon: Icons.visibility_off_outlined,
          bulletsAr: [
            'اضبطي ظهور رقم الهاتف إلى «لا أحد» أو «جهات الاتصال فقط».',
            'قيّدي من يستطيع إضافتك للمجموعات والقنوات.',
            'استخدمي «المحادثة السرية» (Secret Chat) فقط عند الحاجة لتشفير من طرف إلى طرف.',
          ],
          bulletsEn: [
            'Set phone number visibility to Nobody or My Contacts.',
            'Restrict who can invite you to groups and channels.',
            'Use Secret Chats specifically when end-to-end encryption is needed.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'tiktok',
      name: 'TikTok',
      monogram: 'TT',
      accentColor: Color(0xFF0F172A),
      taglineAr: 'أمان الحساب والتحكم بالرسائل والخصوصية والإبلاغ.',
      taglineEn: 'Account security, DM controls, privacy, and reporting.',
      officialHelpUrl: 'https://support.tiktok.com/en/safety-hc',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['social-media', 'web-browsing'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'الحماية والمصادقة',
          titleEn: 'Security & 2-Step Verification',
          icon: Icons.shield_outlined,
          bulletsAr: [
            'فعّلي التحقق بخطوتين داخل إعدادات الأمان.',
            'راجعي قائمة الأجهزة الموثوقة وسجّل نشاط تسجيل الدخول.',
          ],
          bulletsEn: [
            'Enable 2-step verification in Security settings.',
            'Review trusted devices and login activity.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الخصوصية والتواصل الآمن',
          titleEn: 'Privacy & Contact Controls',
          icon: Icons.chat_bubble_outline_rounded,
          bulletsAr: [
            'راجعي من يستطيع مراسلتك أو التعليق أو عمل Duet/Stitch.',
            'تحكّمي بإظهار الحساب في الاقتراحات والإبلاغ عن الحسابات المزيفة أو المسيئة.',
          ],
          bulletsEn: [
            'Limit who can message, comment, Duet, or Stitch.',
            'Adjust account suggestion privacy and report abusive or fake accounts.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'snapchat',
      name: 'Snapchat',
      monogram: 'SC',
      accentColor: Color(0xFFEAB308),
      taglineAr: 'خصوصية الموقع ووضع الشبح والتحكم بمن يتواصل معك.',
      taglineEn: 'Location sharing, Ghost Mode, and contact privacy.',
      officialHelpUrl: 'https://help.snapchat.com/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['social-media', 'mobile-devices'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'مشاركة الموقع (Snap Map) والخصوصية',
          titleEn: 'Snap Map & Location Privacy',
          icon: Icons.location_off_outlined,
          bulletsAr: [
            'راجعي إعدادات خريطة Snap Map وفعّلي «وضع الشبح» (Ghost Mode) إذا لم ترغبي بمشاركة موقعك.',
            'حدّدي من يستطيع التواصل معك أو مشاهدة القصص إلى «أصدقائي فقط».',
          ],
          bulletsEn: [
            'Review Snap Map settings and enable Ghost Mode if you do not want to share location.',
            'Restrict Contact Me and Story visibility to My Friends.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'التحقق بخطوتين والحظر والإبلاغ',
          titleEn: '2FA, Blocking & Reporting',
          icon: Icons.verified_user_outlined,
          bulletsAr: [
            'فعّلي تسجيل الدخول بخطوتين واحفظي رمز الاسترداد بأمان.',
            'استخدمي الحظر والإبلاغ الرسمي عند المضايقة أو التهديد.',
          ],
          bulletsEn: [
            'Enable two-factor login verification and keep recovery codes safe.',
            'Use official blocking and reporting tools for harassment or threats.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'x',
      name: 'X',
      monogram: 'X',
      accentColor: Color(0xFF334155),
      taglineAr: 'حماية الدخول والروابط المشبوهة وإعدادات الخصوصية.',
      taglineEn: 'Login protection, suspicious links, and privacy.',
      officialHelpUrl: 'https://help.x.com/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['social-media', 'authentication'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'المصادقة وحماية استرداد الحساب',
          titleEn: '2FA & Account Recovery Protection',
          icon: Icons.lock_person_outlined,
          bulletsAr: [
            'فعّلي المصادقة الثنائية عبر تطبيق مصادقة أو مفتاح أمان.',
            'فعّلي «حماية إعادة تعيين كلمة المرور» لمنع إعادة التعيين دون تحقق إضافي.',
            'راجعي التطبيقات المرتبطة بحسابك وألغي صلاحية التطبيقات غير الضرورية.',
          ],
          bulletsEn: [
            'Enable 2FA via authenticator app or security key.',
            'Enable password reset protection when offered.',
            'Revoke unnecessary connected third-party apps.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'الرسائل المشبوهة والحظر والإبلاغ',
          titleEn: 'DMs, Suspicious Links & Reporting',
          icon: Icons.link_off_rounded,
          bulletsAr: [
            'قيّدي الرسائل المباشرة من غير المتابعين.',
            'احذري من روابط العملات والمسابقات وحسابات الدعم المزيفة.',
          ],
          bulletsEn: [
            'Restrict direct messages from non-followers.',
            'Watch out for crypto, giveaway, and fake support links.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'youtube',
      name: 'YouTube',
      monogram: 'YT',
      accentColor: Color(0xFFDC2626),
      taglineAr: 'تأمين حساب Google المرتبط ومكافحة الانتحال والتعليقات الاحتيالية.',
      taglineEn: 'Securing the linked Google account and reporting scams.',
      officialHelpUrl: 'https://support.google.com/accounts/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['authentication', 'web-browsing'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'حماية حساب Google الأساسي',
          titleEn: 'Primary Google Account Security',
          icon: Icons.shield_rounded,
          bulletsAr: [
            'لأن YouTube مرتبط بحساب Google، فعّلي التحقق بخطوتين أو Passkey في حساب Google.',
            'راجعي الأجهزة المتصلة والتطبيقات ذات الصلاحية عبر فحص الأمان (Security Checkup).',
          ],
          bulletsEn: [
            'Because YouTube relies on Google, enable 2-Step Verification or Passkeys in your Google account.',
            'Run Google Security Checkup to audit connected devices and app permissions.',
          ],
        ),
        PlatformGuidanceSection(
          titleAr: 'التعليقات الاحتيالية والانتحال',
          titleEn: 'Scam Comments & Impersonation',
          icon: Icons.report_outlined,
          bulletsAr: [
            'تجاهلي التعليقات التي تزعم فوزك بجائزة أو تطلب التواصل عبر رقم واتساب/تليجرام.',
            'أبلغي عن القنوات المنتحلة لاسمك أو صورك عبر نموذج الإبلاغ الرسمي.',
          ],
          bulletsEn: [
            'Ignore comments claiming you won prizes or urging off-platform chat.',
            'Report impersonating channels through official reporting tools.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'messenger',
      name: 'Messenger',
      monogram: 'MS',
      accentColor: Color(0xFF7C3AED),
      taglineAr: 'التحكم بطلبات المراسلة وتأمين حساب Meta المرتبط.',
      taglineEn: 'Message request controls and linked Meta security.',
      officialHelpUrl: 'https://www.facebook.com/help/messenger-app',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['messaging', 'social-media'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'تأمين الحساب والرسائل المشبوهة',
          titleEn: 'Security & Message Requests',
          icon: Icons.mark_chat_read_outlined,
          bulletsAr: [
            'تتحكم إعدادات مركز حسابات Meta بأمان الدخول والمصادقة الثنائية في Messenger.',
            'راجعي إعدادات «تسليم الرسائل» لتوجيه الغرباء إلى طلبات المراسلة أو حجبها.',
            'لا تفتحي روابط «هل أنتِ في هذا الفيديو؟» حتى لو أُرسلت من صديقة.',
          ],
          bulletsEn: [
            'Meta Accounts Center governs login security and 2FA for Messenger.',
            'Route unknown senders to Message Requests or disable delivery.',
            'Never open "Is this you in this video?" links, even from friends.',
          ],
        ),
      ],
    ),
    SocialPlatformGuide(
      id: 'discord',
      name: 'Discord',
      monogram: 'DC',
      accentColor: Color(0xFF4F46E5),
      taglineAr: 'حماية الحساب وفلترة الرسائل الخاصة وتجنّب الروابط والملفات الضارة.',
      taglineEn: '2FA, DM filtering, and avoiding malicious links/files.',
      officialHelpUrl: 'https://support.discord.com/',
      lastReviewedDate: reviewedDate,
      relatedLessonSlugs: ['authentication', 'messaging'],
      sections: [
        PlatformGuidanceSection(
          titleAr: 'المصادقة والرسائل المباشرة',
          titleEn: '2FA & Direct Message Privacy',
          icon: Icons.verified_user_outlined,
          bulletsAr: [
            'فعّلي المصادقة الثنائية (2FA) واحفظي رموز النسخ الاحتياطي خارج الجهاز.',
            'عطّلي الرسائل المباشرة من أعضاء الخوادم غير المعروفين.',
            'لا تمسحي رمز QR لتسجيل الدخول ولا تنفّذي ملفات يرسلها غرباء.',
          ],
          bulletsEn: [
            'Enable 2FA and store backup codes safely offline.',
            'Disable DMs from unknown server members.',
            'Never scan unsolicited login QR codes or run attachments from strangers.',
          ],
        ),
      ],
    ),
  ];

  static SocialPlatformGuide? byId(String id) {
    for (final p in platforms) {
      if (p.id == id.toLowerCase()) return p;
    }
    return null;
  }
}
