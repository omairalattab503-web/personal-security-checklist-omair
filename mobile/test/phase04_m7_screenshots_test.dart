import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/l10n/app_strings.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/articles/articles_screen.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/publishing/dynamic_posts_controller.dart';
import 'package:nexaryx_security/features/publishing/post_detail_screen.dart';
import 'package:nexaryx_security/features/publishing/posts_feed_screen.dart';
import 'package:nexaryx_security/features/publishing/publishing_models.dart';
import 'package:nexaryx_security/features/publishing/publishing_repository.dart';
import 'package:nexaryx_security/features/publishing/widgets/cloudinary_media_widgets.dart';
import 'package:nexaryx_security/features/stories/stories_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _captureEnabled = bool.fromEnvironment('CAPTURE_PHASE04_M7_SCREENSHOTS');
const _outDir = 'build/phase04-m7-screenshots';

const _cover1 =
    'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/cover1.webp';
const _cover2 =
    'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/cover2.webp';
const _cover3 =
    'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/cover3.webp';
const _videoPoster =
    'https://res.cloudinary.com/un4xuu8y/video/upload/so_0,f_auto,q_auto,c_limit,w_800/cyberelle/public/videos/guide.jpg';
const _videoStream =
    'https://res.cloudinary.com/un4xuu8y/video/upload/f_auto,q_auto:good,vc_auto,w_1280/cyberelle/public/videos/guide.mp4';

Future<void> _loadMaterialIcons() async {
  final candidates = <String>[];
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    candidates.add(
      '$envRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  }
  try {
    final exe = File(Platform.resolvedExecutable);
    final flutterRoot = exe.parent.parent.parent.parent.parent.path;
    candidates.add(
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  } catch (_) {}
  for (final path in candidates) {
    final f = File(path);
    if (f.existsSync()) {
      final bytes = await f.readAsBytes();
      final loader = FontLoader('MaterialIcons');
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      return;
    }
  }
}

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final path in files) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await loader.load();
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String filename,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 260));
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
  final byteData =
      await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
  final bytes = byteData!.buffer.asUint8List();
  await tester.runAsync(() async {
    final file = File('$_outDir/$filename');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
  });
  image?.dispose();
}

ImageProvider<Object> _assetOverride(String url) {
  if (url.contains('cover2')) {
    return const AssetImage('assets/images/cyberelle/cyberelle_celebration.webp');
  }
  if (url.contains('cover3')) {
    return const AssetImage('assets/images/cyberelle/cyberelle_icon_portrait.webp');
  }
  if (url.contains('guide.jpg')) {
    return const AssetImage('assets/images/cyberelle/cyberelle_hero_wide.webp');
  }
  return const AssetImage('assets/images/cyberelle/cyberelle_hero_wide.webp');
}

List<PublishedPost> _samplePosts() => [
      PublishedPost(
        id: 'pub-phishing-2027',
        slug: 'spot-modern-phishing-links',
        contentType: PublishedContentType.article,
        titleAr: 'كيف تكتشف روابط التصيّد الحديثة قبل النقر عليها؟',
        titleEn: 'How to Spot Modern Phishing Links Before You Tap',
        summaryAr:
            'دليل عملي مصوّر لفهم الحيل الشائعة في الرسائل النصية وروابط البنوك المزيفة.',
        summaryEn:
            'A practical visual guide to spotting deceptive SMS lures and fake banking links.',
        blocksAr: const [
          PostContentBlock(
            type: PostBlockType.heading,
            level: 2,
            text: 'علامات فورية تستدعي الحذر',
          ),
          PostContentBlock(
            type: PostBlockType.paragraph,
            text:
                'المهاجمون يعتمدون على **الاستعجال المصطنع** وانتحال أسماء منصات مألوفة لإرباك المستخدم.',
          ),
          PostContentBlock(
            type: PostBlockType.calloutWarning,
            title: 'تنبيه مهم',
            text: 'لا تُدخل رمز التحقق OTP أبداً في رابط وصلك عبر رسالة نصية.',
          ),
          PostContentBlock(
            type: PostBlockType.bulletList,
            items: [
              'تحقق من النطاق الحقيقي للرابط قبل الفتح',
              'افصل بين كلمة مرور بريدك وحسابات التواصل',
              'تواصل مباشرة عبر التطبيق الرسمي لا عبر الرابط',
            ],
          ),
          PostContentBlock(
            type: PostBlockType.quote,
            text: 'لحظة تأمل واحدة قبل النقر تحميك من خسارة حسابك بالكامل.',
            attribution: 'فريق التوعية في CYBERELLE',
          ),
          PostContentBlock(
            type: PostBlockType.linkCard,
            title: 'مرجع CISA للحماية من التصيد',
            description: 'إرشادات رسمية موثوقة ومبسطة.',
            url: 'https://www.cisa.gov/secure-our-world',
          ),
        ],
        blocksEn: const [
          PostContentBlock(
            type: PostBlockType.heading,
            level: 2,
            text: 'Quick Warning Signs',
          ),
          PostContentBlock(
            type: PostBlockType.paragraph,
            text:
                'Attackers combine **artificial urgency** with look-alike domains to bypass careful thinking.',
          ),
          PostContentBlock(
            type: PostBlockType.calloutWarning,
            title: 'Security Reminder',
            text: 'Never enter a one-time passcode from an unsolicited SMS link.',
          ),
          PostContentBlock(
            type: PostBlockType.bulletList,
            items: [
              'Inspect the exact domain before signing in',
              'Use unique passwords per critical account',
              'Open the official app directly instead of tapping links',
            ],
          ),
        ],
        coverUrls: const PostCoverUrls(
          thumb400: _cover1,
          card800: _cover1,
          hero1200: _cover1,
          altAr: 'حماية من روابط التصيد',
          altEn: 'Phishing link protection',
        ),
        galleryItems: const [
          PostGalleryItem(
            mediaId: 'g1',
            thumb400: _cover2,
            full1200: _cover2,
            altAr: 'مثال توضيحي 1',
            altEn: 'Illustration 1',
          ),
          PostGalleryItem(
            mediaId: 'g2',
            thumb400: _cover3,
            full1200: _cover3,
            altAr: 'مثال توضيحي 2',
            altEn: 'Illustration 2',
          ),
        ],
        videoDelivery: const PostVideoDelivery(
          posterUrl: _videoPoster,
          streamUrl: _videoStream,
          durationSec: 124,
          width: 1280,
          height: 720,
        ),
        categoryId: 'phishing-awareness',
        tagIds: const ['phishing', '2fa'],
        authorDisplayName: 'م. عمير العطاب',
        featured: true,
        readingTimeMin: 4,
        publishedAt: DateTime.utc(2027, 1, 2, 8),
      ),
      PublishedPost(
        id: 'pub-alert-whatsapp',
        slug: 'critical-whatsapp-impersonation-alert',
        contentType: PublishedContentType.securityAlert,
        alertSeverity: PublishedAlertSeverity.critical,
        titleAr: 'تنبيه عاجل: موجة انتحال عبر مجموعات المراسلة',
        titleEn: 'Critical Alert: Messaging Group Impersonation Wave',
        summaryAr:
            'خطوات فورية لتأمين حسابك وتفعيل التحقق بخطوتين لمنع سرقة الجلسة.',
        summaryEn:
            'Immediate steps to secure your account and enable two-step verification.',
        coverUrls: const PostCoverUrls(
          thumb400: _cover2,
          card800: _cover2,
          hero1200: _cover2,
          altAr: 'تنبيه أمني عاجل',
          altEn: 'Critical security alert',
        ),
        categoryId: 'security-alerts',
        tagIds: const ['2fa'],
        authorDisplayName: 'CYBERELLE Security',
        readingTimeMin: 2,
        publishedAt: DateTime.utc(2027, 1, 1, 16),
      ),
      PublishedPost(
        id: 'pub-story-ai-voice',
        slug: 'voice-clone-family-scam-story',
        contentType: PublishedContentType.story,
        titleAr: 'قصة واقعية: مكالمة صوتية مزيفة بالذكاء الاصطناعي',
        titleEn: 'Real Story: Surviving an AI Voice-Clone Call',
        summaryAr:
            'كيف أنقذت كلمة سر عائلية بسيطة عائلة كاملة من تحويل مالي عاجل.',
        summaryEn:
            'How a simple family passphrase stopped an urgent fraudulent wire transfer.',
        coverUrls: const PostCoverUrls(
          thumb400: _cover3,
          card800: _cover3,
          hero1200: _cover3,
          altAr: 'قصة التزييف الصوتي',
          altEn: 'Voice cloning story',
        ),
        categoryId: 'real-stories',
        tagIds: const ['ai-safety'],
        authorDisplayName: 'CYBERELLE Editorial',
        readingTimeMin: 5,
        publishedAt: DateTime.utc(2026, 12, 30, 12),
      ),
    ];

void main() {
  if (!_captureEnabled) {
    test('Phase 04 M7 screenshots skipped unless CAPTURE_PHASE04_M7_SCREENSHOTS=true', () {
      expect(true, isTrue);
    });
    return;
  }

  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    bundle = NexaryxBundle.fromJson(
      jsonDecode(File('assets/data/nexaryx_bundle.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    stories = StoriesCatalog.fromJson(
      jsonDecode(
        File('assets/data/cybersecurity_stories.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    ).stories;

    await _loadFont('Alexandria', [
      'assets/fonts/Alexandria-Medium.ttf',
      'assets/fonts/Alexandria-SemiBold.ttf',
      'assets/fonts/Alexandria-Bold.ttf',
      'assets/fonts/Alexandria-ExtraBold.ttf',
    ]);
    await _loadFont('ReadexPro', [
      'assets/fonts/ReadexPro-Regular.ttf',
      'assets/fonts/ReadexPro-Medium.ttf',
      'assets/fonts/ReadexPro-SemiBold.ttf',
      'assets/fonts/ReadexPro-Bold.ttf',
    ]);
    await _loadFont('Cairo', [
      'assets/fonts/Cairo-Regular.ttf',
      'assets/fonts/Cairo-SemiBold.ttf',
      'assets/fonts/Cairo-Bold.ttf',
      'assets/fonts/Cairo-ExtraBold.ttf',
    ]);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
      'assets/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
      'assets/fonts/Tajawal-ExtraBold.ttf',
    ]);
    await _loadFont('Inter', [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
      'assets/fonts/Inter-ExtraBold.ttf',
    ]);
    await _loadMaterialIcons();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<void> snap(
    WidgetTester tester, {
    required String filename,
    required CyberelleThemeId themeId,
    required bool isAr,
    required Widget child,
    Future<void> Function(WidgetTester tester)? afterPump,
  }) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: CyberelleMediaTestOverrides(
          imageProviderBuilder: _assetOverride,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(isAr ? 'ar' : 'en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: NexaryxTheme.buildForId(themeId, isAr: isAr),
            builder: (context, inner) => AmbientMotionScope(
              enabled: false,
              child: inner ?? const SizedBox.shrink(),
            ),
            home: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (afterPump != null) {
      await afterPump(tester);
      await tester.pumpAndSettle();
    }
    // Wait briefly for newly scrolled-in bundled assets to decode in headless CI.
    final ctx = boundaryKey.currentContext;
    if (ctx != null) {
      await tester.runAsync(() async {
        for (final path in [
          'assets/images/cyberelle/cyberelle_hero_wide.webp',
          'assets/images/cyberelle/cyberelle_celebration.webp',
          'assets/images/cyberelle/cyberelle_icon_portrait.webp',
          if (stories.isNotEmpty) stories.first.imageAsset,
        ]) {
          if (path.isNotEmpty) {
            await precacheImage(AssetImage(path), ctx);
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
    }
    await tester.pumpAndSettle();
    await _capture(tester, boundaryKey, filename);
  }

  testWidgets('capture 8 Phase 04 M7 screenshots', (tester) async {
    final posts = _samplePosts();
    const tags = [
      PublishingTag(
        id: 'phishing',
        slug: 'phishing',
        nameAr: 'تصيّد',
        nameEn: 'Phishing',
        postCount: 4,
      ),
      PublishingTag(
        id: '2fa',
        slug: '2fa',
        nameAr: 'التحقق الثنائي',
        nameEn: '2FA',
        postCount: 6,
      ),
      PublishingTag(
        id: 'ai-safety',
        slug: 'ai-safety',
        nameAr: 'الذكاء الاصطناعي',
        nameEn: 'AI Safety',
        postCount: 3,
      ),
    ];

    final pc = DynamicPostsController(
      gateway: InMemoryPublishingGateway(
        posts: posts,
        categories: PublishingCategory.defaultFallbackCategories,
        tags: tags,
      ),
    );
    await pc.init();
    await pc.toggleBookmark(posts.first.id);

    final repo = ProgressRepository();
    final appCtrl = AppController(
      bundle: bundle,
      repository: repo,
      initialState: await repo.load(),
      stories: stories,
    );

    // 1. Home screen with dynamic posts section (AR, instaLight)
    await snap(
      tester,
      filename: '01_home_dynamic_posts_ar_light.png',
      themeId: CyberelleThemeId.instaLight,
      isAr: true,
      child: HomeScreen(
        controller: appCtrl,
        onOpenChecklistsTab: () {},
        onOpenSection: (_, {highlightItemId}) {},
        dynamicPostsController: pc,
        onOpenPublishedPost: (_) {},
        onOpenPostsFeed: () {},
      ),
      afterPump: (t) async {
        await t.scrollUntilVisible(
          find.text('أحدث المنشورات'),
          320,
          scrollable: find.byType(Scrollable).first,
        );
      },
    );

    // 2. Posts feed (AR RTL, instaDark)
    await snap(
      tester,
      filename: '02_posts_feed_ar_dark.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      child: PostsFeedScreen(
        controller: pc,
        isAr: true,
        strings: const AppStrings(true),
        onOpenPost: (_) {},
      ),
    );

    // 3. Posts feed (EN LTR, instaLight)
    await snap(
      tester,
      filename: '03_posts_feed_en_light.png',
      themeId: CyberelleThemeId.instaLight,
      isAr: false,
      child: PostsFeedScreen(
        controller: pc,
        isAr: false,
        strings: const AppStrings(false),
        onOpenPost: (_) {},
      ),
    );

    // 4. Post detail with structured blocks & alert/quote/link card (AR, instaDark)
    await snap(
      tester,
      filename: '04_post_detail_blocks_ar_dark.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      child: PostDetailScreen(
        post: posts.first,
        controller: pc,
        isAr: true,
        strings: const AppStrings(true),
      ),
      afterPump: (t) async {
        await t.drag(find.byType(ListView).first, const Offset(0, -520));
      },
    );

    // 5. Post detail with lazy video poster & metadata (EN, instaLight)
    await snap(
      tester,
      filename: '05_post_detail_video_en_light.png',
      themeId: CyberelleThemeId.instaLight,
      isAr: false,
      child: PostDetailScreen(
        post: posts.first,
        controller: pc,
        isAr: false,
        strings: const AppStrings(false),
      ),
    );

    // 6. Hybrid ArticlesScreen preserving offline guides (AR, instaLight)
    await snap(
      tester,
      filename: '06_learning_articles_coexistence_ar.png',
      themeId: CyberelleThemeId.instaLight,
      isAr: true,
      child: Scaffold(
        appBar: AppBar(title: const Text('الأدلة والمقالات')),
        body: ArticlesScreen(
          controller: appCtrl,
          onOpenArticle: (_) {},
          dynamicPostsController: pc,
          onOpenPublishedPost: (_) {},
          onOpenPostsFeed: () {},
          embedded: true,
        ),
      ),
    );

    // 7. Hybrid StoriesScreen preserving curated stories (AR, instaDark)
    await snap(
      tester,
      filename: '07_stories_hybrid_ar_dark.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: true,
      child: Scaffold(
        appBar: AppBar(title: const Text('القصص السيبرانية')),
        body: StoriesScreen(
          controller: appCtrl,
          onOpenStory: (_) {},
          dynamicPostsController: pc,
          onOpenPublishedPost: (_) {},
          embedded: true,
        ),
      ),
      afterPump: (t) async {
        await t.scrollUntilVisible(
          find.text('قصص منشورة جديدة'),
          260,
          scrollable: find.byType(Scrollable).first,
        );
      },
    );

    // 8. Empty / offline state (EN, instaDark)
    final offlinePc = DynamicPostsController(
      gateway: InMemoryPublishingGateway(failWith: PublishingFailure.offline),
      cache: PublishingLocalCache(),
    );
    await PublishingLocalCache().clear();
    await offlinePc.init();
    await snap(
      tester,
      filename: '08_posts_empty_offline_en_dark.png',
      themeId: CyberelleThemeId.instaDark,
      isAr: false,
      child: PostsFeedScreen(
        controller: offlinePc,
        isAr: false,
        strings: const AppStrings(false),
        onOpenPost: (_) {},
      ),
    );

    pc.dispose();
    offlinePc.dispose();
  });
}
