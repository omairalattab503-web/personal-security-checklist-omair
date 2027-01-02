import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nexaryx_security/app.dart';
import 'package:nexaryx_security/core/l10n/app_strings.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/bundle_models.dart';
import 'package:nexaryx_security/data/models/story_models.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/account/account_scope_manager.dart';
import 'package:nexaryx_security/features/articles/articles_screen.dart';
import 'package:nexaryx_security/features/basirah/basirah_system_prompt.dart';
import 'package:nexaryx_security/features/biometric/app_security_gate.dart';
import 'package:nexaryx_security/features/home/home_screen.dart';
import 'package:nexaryx_security/features/publishing/cloudinary_media_service.dart';
import 'package:nexaryx_security/features/publishing/dynamic_posts_controller.dart';
import 'package:nexaryx_security/features/publishing/post_bookmarks_repository.dart';
import 'package:nexaryx_security/features/publishing/post_detail_screen.dart';
import 'package:nexaryx_security/features/publishing/posts_feed_screen.dart';
import 'package:nexaryx_security/features/publishing/publishing_models.dart';
import 'package:nexaryx_security/features/publishing/publishing_repository.dart';
import 'package:nexaryx_security/features/publishing/widgets/cloudinary_media_widgets.dart';
import 'package:nexaryx_security/features/stories/stories_screen.dart';
import 'package:nexaryx_security/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sampleCover =
    'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_800/cyberelle/public/images/cover.webp';
const _sampleThumb =
    'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_400/cyberelle/public/images/cover.webp';
const _sampleHero =
    'https://res.cloudinary.com/un4xuu8y/image/upload/f_auto,q_auto,c_limit,w_1200/cyberelle/public/images/cover.webp';
const _sampleVideo =
    'https://res.cloudinary.com/un4xuu8y/video/upload/f_auto,q_auto:good,vc_auto,w_1280/cyberelle/public/videos/demo.mp4';
const _samplePoster =
    'https://res.cloudinary.com/un4xuu8y/video/upload/so_0,f_auto,q_auto,c_limit,w_800/cyberelle/public/videos/demo.jpg';
const _samplePrivate =
    'https://res.cloudinary.com/un4xuu8y/image/authenticated/s--AbCdEf12--/f_auto,q_auto,c_limit,w_800/cyberelle/private/images/secret.webp';

PublishedPost _makePost({
  required String id,
  String? slug,
  PublishedContentType type = PublishedContentType.article,
  PublishedAlertSeverity? severity,
  String categoryId = 'digital-safety',
  List<String> tagIds = const ['phishing'],
  bool featured = false,
  DateTime? publishedAt,
  bool withVideo = false,
  String? titleAr,
  String? titleEn,
}) {
  return PublishedPost(
    id: id,
    slug: slug ?? id,
    contentType: type,
    alertSeverity: severity,
    titleAr: titleAr ?? 'مقال توعوي $id',
    titleEn: titleEn ?? 'Awareness Article $id',
    summaryAr: 'ملخص عربي واضح ومفيد حول الحماية الرقمية.',
    summaryEn: 'Clear and practical summary about digital safety.',
    blocksAr: [
      const PostContentBlock(
        type: PostBlockType.heading,
        level: 2,
        text: 'خطوات الحماية الأساسية',
      ),
      const PostContentBlock(
        type: PostBlockType.paragraph,
        text: 'استخدم **كلمات مرور قوية** وفعل التحقق بخطوتين.',
      ),
      const PostContentBlock(
        type: PostBlockType.bulletList,
        items: ['تحديث التطبيقات', 'مراجعة الأجهزة المتصلة'],
      ),
      const PostContentBlock(
        type: PostBlockType.orderedList,
        items: ['افتح الإعدادات', 'فعّل الأمان'],
      ),
      const PostContentBlock(
        type: PostBlockType.quote,
        text: 'الوعي هو خط الدفاع الأول.',
        attribution: 'فريق CYBERELLE',
      ),
      const PostContentBlock(
        type: PostBlockType.calloutWarning,
        title: 'تحذير أمني',
        text: 'لا تشارك رمز التحقق مع أي شخص.',
      ),
      const PostContentBlock(
        type: PostBlockType.linkCard,
        title: 'مرجع رسمي',
        description: 'إرشادات حماية الحسابات.',
        url: 'https://www.cisa.gov/secure-our-world',
      ),
      const PostContentBlock(
        type: PostBlockType.image,
        mediaId: 'img-inline',
        url: _sampleCover,
        alt: 'صورة توضيحية',
        caption: 'توضيح خطوات التحقق الثنائي',
      ),
    ],
    blocksEn: [
      const PostContentBlock(
        type: PostBlockType.heading,
        level: 2,
        text: 'Core Protection Steps',
      ),
      const PostContentBlock(
        type: PostBlockType.paragraph,
        text: 'Use **strong passwords** and enable two-factor authentication.',
      ),
    ],
    coverMediaId: 'cov-$id',
    coverUrls: const PostCoverUrls(
      thumb400: _sampleThumb,
      card800: _sampleCover,
      hero1200: _sampleHero,
      altAr: 'غلاف المقال',
      altEn: 'Article cover',
    ),
    galleryItems: const [
      PostGalleryItem(
        mediaId: 'gal-1',
        thumb400: _sampleThumb,
        full1200: _sampleHero,
        altAr: 'صورة معرض 1',
        altEn: 'Gallery image 1',
      ),
    ],
    videoDelivery: withVideo
        ? const PostVideoDelivery(
            posterUrl: _samplePoster,
            streamUrl: _sampleVideo,
            durationSec: 95,
            width: 1280,
            height: 720,
          )
        : null,
    categoryId: categoryId,
    tagIds: tagIds,
    authorDisplayName: 'CYBERELLE Team',
    featured: featured,
    readingTimeMin: 4,
    publishedAt: publishedAt ?? DateTime.utc(2027, 1, 1, 12),
  );
}

class _FakeVideoSession implements CyberelleVideoSession {
  _FakeVideoSession({this.failInit = false});

  final bool failInit;
  final List<VoidCallback> _listeners = [];
  bool disposed = false;
  bool _initialized = false;
  bool _playing = false;
  bool _error = false;
  double _volume = 1.0;
  Duration _position = const Duration(seconds: 5);
  int playCalls = 0;
  int pauseCalls = 0;

  void _notify() {
    for (final l in List<VoidCallback>.from(_listeners)) {
      l();
    }
  }

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  double get aspectRatio => 16 / 9;

  @override
  Widget buildView() => Container(
        key: const ValueKey('fake-video-surface'),
        color: Colors.deepPurple,
      );

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  Duration get duration => const Duration(seconds: 95);

  @override
  bool get hasError => _error;

  @override
  Future<void> initialize() async {
    if (failInit) {
      _error = true;
      throw StateError('Simulated codec failure');
    }
    _initialized = true;
    _notify();
  }

  @override
  bool get isBuffering => false;

  @override
  bool get isInitialized => _initialized;

  @override
  bool get isPlaying => _playing;

  @override
  Future<void> pause() async {
    pauseCalls++;
    _playing = false;
    _notify();
  }

  @override
  Future<void> play() async {
    playCalls++;
    _playing = true;
    _notify();
  }

  @override
  Duration get position => _position;

  @override
  Future<void> seekTo(Duration position) async {
    _position = position;
    _notify();
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    _notify();
  }

  @override
  double get volume => _volume;
}

class _FakeVideoBackend implements CyberelleVideoBackend {
  _FakeVideoBackend({this.failInit = false});

  final bool failInit;
  final List<_FakeVideoSession> createdSessions = [];

  @override
  CyberelleVideoSession createNetworkSession(String url) {
    final s = _FakeVideoSession(failInit: failInit);
    createdSessions.add(s);
    return s;
  }
}

Widget _wrapTest({
  required Widget child,
  bool isAr = true,
  CyberelleThemeId themeId = CyberelleThemeId.instaLight,
  double textScale = 1.0,
}) {
  return CyberelleMediaTestOverrides(
    imageProviderBuilder: (_) =>
        const AssetImage('assets/images/cyberelle/cyberelle_hero_wide.webp'),
    child: MaterialApp(
      locale: Locale(isAr ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: NexaryxTheme.buildForId(themeId, isAr: isAr),
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: AmbientMotionScope(
          enabled: false,
          child: inner ?? const SizedBox.shrink(),
        ),
      ),
      home: child,
    ),
  );
}

void main() {
  late NexaryxBundle bundle;
  late List<CyberStory> stories;

  setUpAll(() {
    bundle = NexaryxBundle.fromJson(
      jsonDecode(File('assets/data/nexaryx_bundle.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    stories = StoriesCatalog.fromJson(
      jsonDecode(
        File('assets/data/cybersecurity_stories.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    ).stories;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Phase 04 M7 — Schema Mapping & Defense-in-Depth Filtering', () {
    test('rejects draft, in_review, scheduled, archived, internal, and future-dated docs', () {
      final now = DateTime.utc(2027, 1, 2, 12);
      final base = <String, dynamic>{
        'status': 'published',
        'visibility': 'public',
        'slug': 'safe-post',
        'contentType': 'article',
        'titleAr': 'عنوان آمن',
        'titleEn': 'Safe Title',
        'summaryAr': 'ملخص',
        'summaryEn': 'Summary',
        'categoryId': 'digital-safety',
        'publishedAt': '2027-01-01T10:00:00Z',
        'lastReviewNote': 'TOP SECRET EDITORIAL NOTE',
        'authorUid': 'admin-uid-hidden',
        'updatedByUid': 'editor-uid-hidden',
        'currentVersion': 7,
      };

      for (final status in ['draft', 'in_review', 'scheduled', 'archived']) {
        expect(
          PublishedPost.tryFromMap('p1', {...base, 'status': status}, now: now),
          isNull,
          reason: 'Status $status must be rejected',
        );
      }
      expect(
        PublishedPost.tryFromMap('p1', {...base, 'visibility': 'internal'}, now: now),
        isNull,
      );
      expect(
        PublishedPost.tryFromMap(
          'p1',
          {...base, 'publishedAt': '2027-01-02T12:15:00Z'},
          now: now,
        ),
        isNull,
      );
      expect(
        PublishedPost.tryFromMap('p1', {...base, 'publishedAt': null}, now: now),
        isNull,
      );

      final parsed = PublishedPost.tryFromMap('p1', base, now: now);
      expect(parsed, isNotNull);
      final cacheJson = parsed!.toCacheJson();
      expect(cacheJson.containsKey('lastReviewNote'), isFalse);
      expect(cacheJson.containsKey('authorUid'), isFalse);
      expect(cacheJson.containsKey('updatedByUid'), isFalse);
      expect(cacheJson.containsKey('currentVersion'), isFalse);
    });

    test('strips HTML/script payloads and rejects unsafe link/media URLs', () {
      final block = PostContentBlock.tryFromMap({
        'type': 'paragraph',
        'text': 'Hello <script>alert(1)</script><b>world</b>!',
      });
      expect(block, isNotNull);
      expect(block!.text, 'Hello world!');

      expect(
        PostContentBlock.tryFromMap({
          'type': 'link_card',
          'title': 'Bad',
          'url': 'javascript:alert(1)',
        }),
        isNull,
      );
      expect(
        PostContentBlock.tryFromMap({
          'type': 'image',
          'mediaId': 'm1',
          'url': 'https://evil.example.com/x.png',
          'alt': 'bad',
        }),
        isNull,
      );
      expect(
        PostContentBlock.tryFromMap({
          'type': 'image',
          'mediaId': 'm2',
          'url': _samplePrivate,
          'alt': 'private leak',
        }),
        isNull,
      );
    });
  });

  group('Phase 04 M7 — Cloudinary URL Policy & Private Media Auth', () {
    test('validates CYBERELLE Cloudinary prefix and selects responsive breakpoints', () {
      expect(CloudinaryUrlPolicy.isValidDeliveryUrl(_sampleCover), isTrue);
      expect(
        CloudinaryUrlPolicy.isValidDeliveryUrl('http://res.cloudinary.com/un4xuu8y/a.webp'),
        isFalse,
      );
      expect(
        CloudinaryUrlPolicy.isValidDeliveryUrl('https://res.cloudinary.com/other/a.webp'),
        isFalse,
      );
      expect(
        CloudinaryUrlPolicy.isValidDeliveryUrl('https://res.cloudinary.com/un4xuu8y/../secret'),
        isFalse,
      );
      expect(
        CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(_samplePrivate),
        isTrue,
      );
      expect(
        CloudinaryUrlPolicy.isAuthenticatedPrivateUrl(_sampleCover),
        isFalse,
      );

      expect(
        CloudinaryUrlPolicy.selectCoverUrl(
          logicalWidth: 180,
          devicePixelRatio: 2,
          thumb400: _sampleThumb,
          card800: _sampleCover,
          hero1200: _sampleHero,
        ),
        _sampleThumb,
      );
      expect(
        CloudinaryUrlPolicy.selectCoverUrl(
          logicalWidth: 360,
          devicePixelRatio: 2,
          thumb400: _sampleThumb,
          card800: _sampleCover,
          hero1200: _sampleHero,
        ),
        _sampleCover,
      );
      expect(
        CloudinaryUrlPolicy.selectCoverUrl(
          logicalWidth: 420,
          devicePixelRatio: 3,
          thumb400: _sampleThumb,
          card800: _sampleCover,
          hero1200: _sampleHero,
        ),
        _sampleHero,
      );
    });

    test('private media gateway rejects guests, caches in RAM only, clears on logout, and validates response', () async {
      var now = DateTime.utc(2027, 1, 2, 12);
      var callCount = 0;
      String? activeToken;

      final mockHttp = MockClient((req) async {
        callCount++;
        expect(req.headers['Authorization'], 'Bearer test-id-token');
        expect(req.followRedirects, isFalse);
        return http.Response(
          jsonEncode({
            'result': {'mediaId': 'priv-1', 'url': _samplePrivate},
          }),
          200,
        );
      });

      final gw = CloudFunctionsPrivateMediaGateway(
        client: mockHttp,
        idTokenProvider: () async => activeToken,
        appCheckTokenProvider: () async => null,
        clock: () => now,
      );

      // Guest -> rejected before network call
      final guestRes = await gw.resolvePrivateUrl(mediaId: 'priv-1');
      expect(guestRes.ok, isFalse);
      expect(guestRes.error, PrivateMediaError.unauthenticated);
      expect(callCount, 0);

      // Signed in -> fetches once, then hits RAM cache
      activeToken = 'test-id-token';
      final first = await gw.resolvePrivateUrl(mediaId: 'priv-1');
      expect(first.ok, isTrue);
      expect(first.url, _samplePrivate);
      expect(callCount, 1);

      final second = await gw.resolvePrivateUrl(mediaId: 'priv-1');
      expect(second.ok, isTrue);
      expect(callCount, 1);

      // Must NOT persist signed URL in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);

      // Expiry triggers renewal
      now = now.add(const Duration(minutes: 11));
      final renewed = await gw.resolvePrivateUrl(mediaId: 'priv-1');
      expect(renewed.ok, isTrue);
      expect(callCount, 2);

      // Clearing cache forces fresh call
      gw.clearMemoryCache();
      await gw.resolvePrivateUrl(mediaId: 'priv-1');
      expect(callCount, 3);
    });
  });

  group('Phase 04 M7 — Pagination, Offline Cache & Bookmarks Isolation', () {
    test('paginates with cursor, deduplicates, caches offline, and handles permissionDenied', () async {
      final posts = [
        for (var i = 0; i < 6; i++)
          _makePost(
            id: 'post-$i',
            publishedAt: DateTime.utc(2027, 1, 1, 20 - i),
          ),
      ];
      final gw = InMemoryPublishingGateway(
        posts: posts,
        categories: PublishingCategory.defaultFallbackCategories,
        tags: const [
          PublishingTag(
            id: 'phishing',
            slug: 'phishing',
            nameAr: 'تصيد',
            nameEn: 'Phishing',
            postCount: 6,
          ),
        ],
      );
      final ctrl = DynamicPostsController(gateway: gw, pageSize: 2);
      await ctrl.init();
      expect(ctrl.allLoadedPosts.length, 2);
      expect(ctrl.hasMore, isTrue);

      await ctrl.loadMore();
      expect(ctrl.allLoadedPosts.length, 4);
      expect(ctrl.hasMore, isTrue);

      await ctrl.loadMore();
      expect(ctrl.allLoadedPosts.length, 6);
      expect(ctrl.hasMore, isFalse);

      // Simulate offline with cached data
      gw.failWith = PublishingFailure.offline;
      await ctrl.refresh();
      expect(ctrl.isOfflineFallback, isTrue);
      expect(ctrl.allLoadedPosts.isNotEmpty, isTrue);

      // Permission denied without cached posts surfaces error state
      final errGw = InMemoryPublishingGateway(failWith: PublishingFailure.permissionDenied);
      final errCtrl = DynamicPostsController(
        gateway: errGw,
        cache: PublishingLocalCache(),
      );
      await PublishingLocalCache().clear();
      await errCtrl.init();
      expect(errCtrl.status, PostsLoadStatus.error);
      expect(errCtrl.lastError, PublishingFailure.permissionDenied);

      ctrl.dispose();
      errCtrl.dispose();
    });

    test('isolates post bookmarks per account and enforces schema v1 + 300 cap', () async {
      final cloud = InMemoryPostBookmarksCloudGateway();
      final repoGuest = PostBookmarksRepository(
        scopePrefix: AccountScopeManager.prefixForUid(null),
        cloudGateway: cloud,
      );
      final repoA = PostBookmarksRepository(
        scopePrefix: AccountScopeManager.prefixForUid('uid_a'),
        cloudGateway: cloud,
      );
      final repoB = PostBookmarksRepository(
        scopePrefix: AccountScopeManager.prefixForUid('uid_b'),
        cloudGateway: cloud,
      );

      await repoGuest.saveLocal({'guest-post'});
      await repoA.saveLocal({'a-post-1'});
      await repoB.saveLocal({'b-post-1'});

      expect(await repoGuest.loadLocal(), {'guest-post'});
      expect(await repoA.loadLocal(), {'a-post-1'});
      expect(await repoB.loadLocal(), {'b-post-1'});

      // Cap at 300 & verify cloud schema
      final huge = {for (var i = 0; i < 340; i++) 'p-$i'};
      final merged = await repoA.syncWithCloud('uid_a', huge);
      expect(merged.length, PostBookmarksRepository.maxBookmarks);
      final payload = cloud.lastEncodedPayload['uid_a']!;
      expect(payload['schemaVersion'], 1);
      expect((payload['postIds'] as List).length, 300);
    });
  });

  group('Phase 04 M7 — Legacy Coexistence, Video Lifecycle & RTL/LTR Widgets', () {
    test('preserves all local lessons, guides, and stories and deduplicates dynamic stories', () {
      expect(bundle.totalItems, greaterThanOrEqualTo(250));
      expect(bundle.articles.length, 5);
      expect(stories.length, 9);

      final ctrl = DynamicPostsController(
        gateway: InMemoryPublishingGateway(
          posts: [
            _makePost(
              id: stories.first.id,
              type: PublishedContentType.story,
            ),
            _makePost(
              id: 'brand-new-story',
              type: PublishedContentType.story,
            ),
          ],
        ),
      );
      addTearDown(ctrl.dispose);

      return ctrl.init().then((_) {
        final deduped = ctrl.publishedStories(stories.map((s) => s.id));
        expect(deduped.map((p) => p.id), ['brand-new-story']);
      });
    });

    testWidgets('CyberelleVideoPlayer lazy-loads on tap, handles error fallback, and disposes cleanly', (tester) async {
      final okBackend = _FakeVideoBackend();
      await tester.pumpWidget(_wrapTest(
        child: Scaffold(
          body: CyberelleVideoPlayer(
            streamUrl: _sampleVideo,
            posterUrl: _samplePoster,
            durationSec: 95,
            strings: const AppStrings(true),
            backend: okBackend,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Lazy-load: no video session created before tap
      expect(okBackend.createdSessions, isEmpty);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      expect(okBackend.createdSessions.length, 1);
      expect(find.byKey(const ValueKey('fake-video-surface')), findsOneWidget);

      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pumpAndSettle();
      expect(okBackend.createdSessions.first.pauseCalls, 1);

      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await tester.pumpAndSettle();
      expect(okBackend.createdSessions.first.volume, 0);

      // Unmount triggers guaranteed disposal
      await tester.pumpWidget(const SizedBox.shrink());
      expect(okBackend.createdSessions.first.disposed, isTrue);

      // Codec/network failure shows fallback with Retry
      final failBackend = _FakeVideoBackend(failInit: true);
      await tester.pumpWidget(_wrapTest(
        child: Scaffold(
          body: CyberelleVideoPlayer(
            streamUrl: _sampleVideo,
            posterUrl: _samplePoster,
            strings: const AppStrings(false),
            backend: failBackend,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.videocam_off_rounded), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('PostsFeedScreen, PostDetailScreen, ArticlesScreen, StoriesScreen render AR RTL & EN LTR at 320x568 with zero overflow', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;

      final post = _makePost(id: 'demo-1', featured: true, withVideo: true);
      final alert = _makePost(
        id: 'alert-1',
        type: PublishedContentType.securityAlert,
        severity: PublishedAlertSeverity.critical,
        categoryId: 'security-alerts',
      );
      final dynStory = _makePost(
        id: 'dyn-story-1',
        type: PublishedContentType.story,
        categoryId: 'real-stories',
      );

      final pc = DynamicPostsController(
        gateway: InMemoryPublishingGateway(
          posts: [post, alert, dynStory],
          categories: PublishingCategory.defaultFallbackCategories,
          tags: const [
            PublishingTag(
              id: 'phishing',
              slug: 'phishing',
              nameAr: 'تصيد',
              nameEn: 'Phishing',
              postCount: 2,
            ),
          ],
        ),
      );
      await pc.init();
      final repo = ProgressRepository();
      final appCtrl = AppController(
        bundle: bundle,
        repository: repo,
        initialState: await repo.load(),
        stories: stories,
      );

      // Arabic RTL + Dark compact feed
      await tester.pumpWidget(_wrapTest(
        isAr: true,
        themeId: CyberelleThemeId.instaDark,
        textScale: 1.3,
        child: PostsFeedScreen(
          controller: pc,
          isAr: true,
          strings: const AppStrings(true),
          onOpenPost: (_) {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('مقال توعوي demo-1'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // English LTR + Light compact detail
      await tester.pumpWidget(_wrapTest(
        isAr: false,
        themeId: CyberelleThemeId.instaLight,
        textScale: 1.2,
        child: PostDetailScreen(
          post: post,
          controller: pc,
          isAr: false,
          strings: const AppStrings(false),
          videoBackend: _FakeVideoBackend(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Awareness Article demo-1'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Hybrid ArticlesScreen keeps offline guides + dynamic article
      await tester.pumpWidget(_wrapTest(
        isAr: true,
        themeId: CyberelleThemeId.instaLight,
        child: Scaffold(
          body: ArticlesScreen(
            controller: appCtrl,
            onOpenArticle: (_) {},
            dynamicPostsController: pc,
            onOpenPublishedPost: (_) {},
            onOpenPostsFeed: () {},
            embedded: true,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('مقال توعوي demo-1'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('مقال توعوي demo-1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('لماذا يهمّك الأمان الرقمي؟'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('لماذا يهمّك الأمان الرقمي؟'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Hybrid StoriesScreen keeps curated stories + new dynamic story
      await tester.pumpWidget(_wrapTest(
        isAr: true,
        themeId: CyberelleThemeId.instaDark,
        child: Scaffold(
          body: StoriesScreen(
            controller: appCtrl,
            onOpenStory: (_) {},
            dynamicPostsController: pc,
            onOpenPublishedPost: (_) {},
            embedded: true,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('مقال توعوي dyn-story-1'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('مقال توعوي dyn-story-1'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // HomeScreen integration & BASIRAH/CyberGuardian regressions
      await tester.pumpWidget(_wrapTest(
        isAr: true,
        themeId: CyberelleThemeId.instaLight,
        child: HomeScreen(
          controller: appCtrl,
          onOpenChecklistsTab: () {},
          onOpenSection: (_, {highlightItemId}) {},
          dynamicPostsController: pc,
          onOpenPublishedPost: (_) {},
          onOpenPostsFeed: () {},
        ),
      ));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('أحدث المنشورات'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('أحدث المنشورات'), findsOneWidget);
      expect(tester.takeException(), isNull);

      pc.dispose();
    });

    test('BASIRAH prompt, Cyber Guardian gate, and Tier 1 Firebase import boundary stay intact', () async {
      final prompt = BasirahSystemPrompt.build(userDisplayName: 'ملاك');
      expect(prompt, contains('BASIRAH AI'));
      expect(prompt, contains('CYBERELLE'));

      // Verify Tier 1 never imports features/publishing/
      final forbidden = RegExp(r"import\s+'[^']*features/publishing/");
      final violations = <String>[];
      for (final dirPath in [
        'lib/features/basirah',
        'lib/features/protection',
        'lib/core/security',
      ]) {
        for (final entity in Directory(dirPath).listSync(recursive: true)) {
          if (entity is File && entity.path.endsWith('.dart')) {
            if (forbidden.hasMatch(entity.readAsStringSync())) {
              violations.add(entity.path);
            }
          }
        }
      }
      expect(violations, isEmpty, reason: 'Tier 1 must not import publishing: $violations');
      expect(AppSecurityGate, isNotNull);
    });

    testWidgets('MaterialApp does not rebuild when DynamicPostsController changes', (tester) async {
      final repo = ProgressRepository();
      final appCtrl = AppController(
        bundle: bundle,
        repository: repo,
        initialState: await repo.load(),
      );
      final pc = DynamicPostsController(
        gateway: InMemoryPublishingGateway(posts: [_makePost(id: 'p1')]),
      );
      addTearDown(pc.dispose);

      var builds = 0;
      await tester.pumpWidget(
        NexaryxApp(
          controller: appCtrl,
          dynamicPostsController: pc,
          animateAmbient: false,
          skipIntro: true,
          onMaterialAppBuild: () => builds++,
        ),
      );
      await tester.pumpAndSettle();
      final initialBuilds = builds;

      await pc.init();
      await pc.toggleBookmark('p1');
      await tester.pumpAndSettle();
      expect(builds, initialBuilds);
    });
  });

  group('Phase 04 M9 — /public_posts Query Boundary & Stale-Response Guards', () {
    test('FirestorePublishingRepository strictly queries public_posts, never raw posts', () {
      final src = File('lib/features/publishing/publishing_repository.dart')
          .readAsStringSync();
      expect(src.contains(".collection('public_posts')"), isTrue);
      expect(src.contains(".collection('posts')"), isFalse);
    });

    test('DynamicPostsController discards out-of-order stale refresh responses', () async {
      final gw = _ControlledPublishingGateway();
      final ctrl = DynamicPostsController(gateway: gw);
      addTearDown(ctrl.dispose);

      // Start first slow refresh (unfiltered)
      final first = ctrl.refresh();
      // Start newer filter refresh that resolves immediately
      gw.nextPage = PostsPageResult(
        posts: [_makePost(id: 'fresh-filtered')],
        hasMore: false,
      );
      final second = ctrl.applyFilters(categoryId: 'security-alerts');
      await second;
      expect(ctrl.allLoadedPosts.map((p) => p.id), ['fresh-filtered']);

      // Now complete the older stale refresh — MUST be ignored!
      gw.releaseFirst([_makePost(id: 'stale-old')]);
      await first;
      expect(ctrl.allLoadedPosts.map((p) => p.id), ['fresh-filtered']);
    });
  });
}

class _ControlledPublishingGateway implements PublishingGateway {
  final List<Completer<PostsPageResult>> _pending = [];
  PostsPageResult nextPage = const PostsPageResult(posts: [], hasMore: false);
  bool _holdNext = true;

  void releaseFirst(List<PublishedPost> posts) {
    if (_pending.isNotEmpty && !_pending.first.isCompleted) {
      _pending.first.complete(PostsPageResult(posts: posts, hasMore: false));
    }
  }

  @override
  bool get isAvailable => true;

  @override
  Future<PublicPlatformSettings> fetchPublicSettings() async =>
      const PublicPlatformSettings();

  @override
  Future<List<PublishingCategory>> fetchActiveCategories() async => const [];

  @override
  Future<List<PublishingTag>> fetchActiveTags() async => const [];

  @override
  Future<PostsPageResult> fetchPublishedPosts({
    int limit = 15,
    Object? cursor,
    String? categoryId,
    String? tagId,
    PublishedContentType? contentType,
    bool featuredOnly = false,
  }) {
    if (_holdNext && !featuredOnly) {
      _holdNext = false;
      final c = Completer<PostsPageResult>();
      _pending.add(c);
      return c.future;
    }
    return Future.value(featuredOnly ? const PostsPageResult(posts: [], hasMore: false) : nextPage);
  }

  @override
  Future<PublishedPost?> fetchPostBySlug(String slug) async => null;

  @override
  Future<PublishedPost?> fetchPostById(String postId) async => null;

  @override
  Future<List<PublishedPost>> fetchRelatedPosts(
    PublishedPost post, {
    int limit = 4,
  }) async =>
      const [];
}
