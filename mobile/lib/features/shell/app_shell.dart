import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/cyberelle_theme_models.dart';
import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/widgets/animated_ui.dart';
import '../../data/models/bundle_models.dart';
import '../../data/models/story_models.dart';
import '../../state/app_controller.dart';
import '../../state/update_controller.dart';
import '../articles/article_detail_screen.dart';
import '../account/account_coordinator.dart';
import '../basirah/basirah_analysis_models.dart';
import '../basirah/basirah_analyzer_screen.dart';
import '../basirah/basirah_chat_screen.dart';
import '../basirah/basirah_controller.dart';
import '../basirah/basirah_intelligence_controller.dart';
import '../basirah/basirah_secret_store.dart';
import '../basirah/basirah_settings_screen.dart';
import '../biometric/app_security_gate.dart';
import '../biometric/biometric_auth_controller.dart';
import '../biometric/cyber_guardian_screen.dart';
import '../checklists/lesson_detail_screen.dart';
import '../checklists/section_detail_screen.dart';
import '../gamification/achievements_xp_screen.dart';
import '../gamification/daily_challenge_screen.dart';
import '../gamification/gamification_celebration_dialog.dart';
import '../gamification/gamification_controller.dart';
import '../home/home_screen.dart';
import '../learning/learning_hub_screen.dart';
import '../notifications/notification_controller.dart';
import '../notifications/notification_inbox_screen.dart';
import '../notifications/notification_models.dart';
import '../notifications/notification_scope.dart';
import '../protection/cyber_sos_catalog.dart';
import '../protection/cyber_sos_screen.dart';
import '../protection/digital_safety_checklist_screen.dart';
import '../protection/incident_workflow_screen.dart';
import '../protection/protection_center_screen.dart';
import '../protection/protection_controller.dart';
import '../protection/protection_models.dart';
import '../protection/protection_repository.dart';
import '../protection/protection_secret_store.dart';
import '../protection/security_score_screen.dart';
import '../publishing/dynamic_posts_scope.dart';
import '../publishing/post_detail_screen.dart';
import '../publishing/posts_feed_screen.dart';
import '../publishing/publishing_models.dart';
import '../settings/settings_screen.dart';
import '../stories/story_detail_screen.dart';
import '../threat_intel/platform_safety_screen.dart';
import '../threat_intel/scam_watch_screen.dart';
import '../threat_intel/security_notification_center_screen.dart';
import '../threat_intel/threat_radar_controller.dart';
import '../threat_intel/threat_radar_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    this.updateController,
    this.biometricGateway,
    this.basirahController,
    this.basirahIntelligenceController,
    this.gamificationController,
    this.protectionController,
    this.threatRadarController,
    this.relockGraceDuration = const Duration(seconds: 30),
  });

  final AppController controller;
  final UpdateController? updateController;
  final BiometricGateway? biometricGateway;
  final BasirahController? basirahController;
  final BasirahIntelligenceController? basirahIntelligenceController;
  final GamificationController? gamificationController;
  final ProtectionController? protectionController;
  final ThreatRadarController? threatRadarController;
  final Duration relockGraceDuration;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  final _learningSubTab = ValueNotifier<int>(0);
  final _confetti = ConfettiController();
  DateTime? _pausedAt;
  bool _locked = false;
  BasirahController? _ownedBasirahController;
  BasirahIntelligenceController? _ownedIntelController;
  GamificationController? _ownedGamificationController;
  ProtectionController? _ownedProtectionController;
  ThreatRadarController? _ownedThreatRadarController;
  NotificationController? _boundNotificationController;
  bool? _lastSyncedNotifIsAr;
  bool _routeDispatchScheduled = false;

  BasirahController get _effectiveBasirahController {
    if (widget.basirahController != null) return widget.basirahController!;
    return _ownedBasirahController ??= BasirahController(
      appController: widget.controller,
      secretStore: FlutterBasirahSecretStore(),
    );
  }

  BasirahIntelligenceController get _effectiveIntelController {
    if (widget.basirahIntelligenceController != null) {
      return widget.basirahIntelligenceController!;
    }
    return _ownedIntelController ??= BasirahIntelligenceController(
      basirahController: _effectiveBasirahController,
    );
  }

  GamificationController get _effectiveGamificationController {
    if (widget.gamificationController != null) return widget.gamificationController!;
    return _ownedGamificationController ??= GamificationController(
      appController: widget.controller,
    );
  }

  ProtectionController get _effectiveProtectionController {
    if (widget.protectionController != null) return widget.protectionController!;
    return _ownedProtectionController ??= ProtectionController(
      appController: widget.controller,
      repository: ProtectionRepository(secretStore: FlutterProtectionSecretStore()),
    );
  }

  ThreatRadarController get _effectiveThreatRadarController {
    if (widget.threatRadarController != null) return widget.threatRadarController!;
    if (_ownedThreatRadarController == null) {
      final ctrl = ThreatRadarController();
      ctrl.init();
      _ownedThreatRadarController = ctrl;
    }
    return _ownedThreatRadarController!;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.updateController?.addListener(_onUpdateChanged);
    widget.controller.themeController.addListener(_onThemeLanguageChanged);
    _lastSyncedNotifIsAr = widget.controller.isAr;
    _effectiveGamificationController.addListener(_onGamificationChanged);
    if (widget.basirahIntelligenceController == null) {
      _effectiveIntelController.init();
    }
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.updateController != widget.updateController) {
      oldWidget.updateController?.removeListener(_onUpdateChanged);
      widget.updateController?.addListener(_onUpdateChanged);
    }
    if (oldWidget.gamificationController != widget.gamificationController) {
      (oldWidget.gamificationController ?? _ownedGamificationController)
          ?.removeListener(_onGamificationChanged);
      _effectiveGamificationController.addListener(_onGamificationChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nc = NotificationScope.maybeOf(context);
    if (nc != _boundNotificationController) {
      _boundNotificationController?.removeListener(_onNotificationStateChanged);
      _boundNotificationController = nc;
      _boundNotificationController?.addListener(_onNotificationStateChanged);
    }
    _maybeFlushPendingNotificationRoute();
  }

  @override
  void dispose() {
    _boundNotificationController?.removeListener(_onNotificationStateChanged);
    widget.controller.themeController.removeListener(_onThemeLanguageChanged);
    widget.updateController?.removeListener(_onUpdateChanged);
    _effectiveGamificationController.removeListener(_onGamificationChanged);
    WidgetsBinding.instance.removeObserver(this);
    _ownedBasirahController?.dispose();
    _ownedIntelController?.dispose();
    _ownedGamificationController?.dispose();
    _ownedProtectionController?.dispose();
    _ownedThreatRadarController?.dispose();
    _learningSubTab.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _onThemeLanguageChanged() {
    final isAr = widget.controller.isAr;
    if (_lastSyncedNotifIsAr == isAr) return;
    _lastSyncedNotifIsAr = isAr;
    _boundNotificationController?.syncLanguageTopics(isAr: isAr);
  }

  void _onNotificationStateChanged() {
    if (!mounted) return;
    _maybeFlushPendingNotificationRoute();
  }

  void _maybeFlushPendingNotificationRoute() {
    final nc = _boundNotificationController;
    if (nc == null || nc.pendingRoute == null || _routeDispatchScheduled) {
      return;
    }
    // Never execute notification deep links while Cyber Guardian is locked.
    final isGateLocked = AppSecurityGateScope.maybeOf(context)?.isLocked ?? false;
    if (isGateLocked || _locked) return;

    _routeDispatchScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _routeDispatchScheduled = false;
      if (!mounted) return;
      final stillLocked =
          (AppSecurityGateScope.maybeOf(context)?.isLocked ?? false) || _locked;
      if (stillLocked) return;
      final route = nc.consumePendingRoute();
      if (route != null) {
        _openNotificationRoute(route);
      }
    });
  }

  Future<void> _openNotificationRoute(ParsedNotificationRoute route) async {
    final nc = _boundNotificationController;
    if (route.destination == NotificationDestination.inbox ||
        route.postId == null) {
      if (nc == null || !mounted) return;
      Navigator.of(context).push(
        FadeSlideRoute<void>(
          builder: (_) => NotificationInboxScreen(
            appController: widget.controller,
            notificationController: nc,
            onOpenRoute: _openNotificationRoute,
          ),
        ),
      );
      return;
    }

    final pc = DynamicPostsScope.maybeOf(context);
    if (pc == null) return;
    PublishedPost? resolved;
    for (final p in pc.allLoadedPosts) {
      if (p.id == route.postId) {
        resolved = p;
        break;
      }
    }
    resolved ??= await pc.gateway.fetchPostById(route.postId!);
    if (!mounted) return;
    if (resolved != null) {
      _openPublishedPost(resolved);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.strings.m8PostUnavailableSnack)),
      );
    }
  }

  void _onGamificationChanged() {
    final event = _effectiveGamificationController.consumeCelebration();
    if (event == null || !event.hasCelebration || !mounted) return;
    _confetti.burst();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showGamificationCelebration(
        context: context,
        event: event,
        strings: widget.controller.strings,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hasGlobalGate = AppSecurityGateScope.maybeOf(context)?.active == true;
    if (state == AppLifecycleState.paused) {
      if (!hasGlobalGate) _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      widget.updateController?.onAppResumed();
      if (hasGlobalGate) return;
      final paused = _pausedAt;
      _pausedAt = null;
      if (widget.controller.biometricLockEnabled &&
          !_locked &&
          paused != null &&
          DateTime.now().difference(paused) >= widget.relockGraceDuration) {
        setState(() => _locked = true);
      }
    }
  }

  void _onUpdateChanged() {
    final uc = widget.updateController;
    if (uc == null || !mounted) return;
    if (uc.contentJustUpdated) {
      uc.consumeContentUpdatedFlag();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.strings.contentSyncedSnack)),
      );
    }
  }

  void _celebrate({bool showSnack = false}) {
    _confetti.burst();
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(milliseconds: 1600),
            content: Text(widget.controller.strings.stepSecuredSnack),
          ),
        );
    }
  }

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _tabIndex = index);
  }

  void _openLearningSubTab(int subIndex) {
    _learningSubTab.value = subIndex.clamp(0, 3);
    _selectTab(1);
  }

  void _openDailyChallenge() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => DailyChallengeScreen(
          appController: widget.controller,
          gamificationController: _effectiveGamificationController,
        ),
      ),
    );
  }

  void _openAchievementsXp() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => AchievementsXpScreen(
          appController: widget.controller,
          gamificationController: _effectiveGamificationController,
        ),
      ),
    );
  }

  void _openSectionBySlug(String slug) {
    final sec = widget.controller.bundle.sectionBySlug(slug);
    if (sec != null) _openSection(sec);
  }

  void _openCyberSosById(String sosId) {
    final cat = CyberSosCatalog.byId(sosId);
    if (cat == null) {
      _openCyberSos();
      return;
    }
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => IncidentWorkflowScreen(
          category: cat,
          protectionController: _effectiveProtectionController,
        ),
      ),
    );
  }

  void _openLinkCheck() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahAnalyzerScreen(
          intelligenceController: _effectiveIntelController,
          initialMode: AnalysisType.link,
          onOpenSectionSlug: _openSectionBySlug,
          onOpenCyberSosId: _openCyberSosById,
        ),
      ),
    );
  }

  void _openBasirahWithContext(String prefillText, AnalysisType? mode) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahAnalyzerScreen(
          intelligenceController: _effectiveIntelController,
          initialMode: mode ?? AnalysisType.situation,
          initialText: prefillText,
          onOpenSectionSlug: _openSectionBySlug,
          onOpenCyberSosId: _openCyberSosById,
        ),
      ),
    );
  }

  void _openThreatRadar() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => ThreatRadarScreen(
          appController: widget.controller,
          radarController: _effectiveThreatRadarController,
          onOpenSectionSlug: _openSectionBySlug,
          onOpenCyberSosId: _openCyberSosById,
          onOpenSafetyChecklist: _openSafetyChecklist,
          onAskBasirah: _openBasirahWithContext,
        ),
      ),
    );
  }

  void _openScamWatch() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => ScamWatchScreen(
          appController: widget.controller,
          onOpenSectionSlug: _openSectionBySlug,
          onOpenCyberSosId: _openCyberSosById,
        ),
      ),
    );
  }

  void _openPlatformSafety() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => PlatformSafetyScreen(
          appController: widget.controller,
          radarController: _effectiveThreatRadarController,
          onOpenSectionSlug: _openSectionBySlug,
        ),
      ),
    );
  }

  void _openNotificationCenter({int initialTab = 0}) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => SecurityNotificationCenterScreen(
          appController: widget.controller,
          radarController: _effectiveThreatRadarController,
          initialTab: initialTab,
        ),
      ),
    );
  }

  void _openCyberSos() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => CyberSosScreen(
          protectionController: _effectiveProtectionController,
        ),
      ),
    );
  }

  void _openSafetyChecklist({ProtectionCategoryId? initialCategory}) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => DigitalSafetyChecklistScreen(
          protectionController: _effectiveProtectionController,
          initialCategory: initialCategory,
          onOpenSection: _openSection,
        ),
      ),
    );
  }

  void _openSecurityScore() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => SecurityScoreScreen(
          protectionController: _effectiveProtectionController,
          onOpenChecklist: (cat) {
            Navigator.of(context).pop();
            _openSafetyChecklist(initialCategory: cat);
          },
        ),
      ),
    );
  }

  void _openSection(SecuritySection section, {String? highlightItemId}) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => SectionDetailScreen(
          controller: widget.controller,
          section: section,
          highlightItemId: highlightItemId,
          onInternalRoute: _handleInternalRoute,
          onOpenLesson: _openLesson,
          onCelebrate: () => _celebrate(),
        ),
      ),
    );
  }

  void _openLesson(SecuritySection section, ChecklistItem item) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => LessonDetailScreen(
          controller: widget.controller,
          section: section,
          item: item,
          onInternalRoute: _handleInternalRoute,
          onCelebrate: () => _celebrate(showSnack: true),
        ),
      ),
    );
  }

  void _openArticle(GuideArticle article) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => ArticleDetailScreen(
          controller: widget.controller,
          article: article,
          onInternalRoute: _handleInternalRoute,
        ),
      ),
    );
  }

  void _openStory(CyberStory story) {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => StoryDetailScreen(
          controller: widget.controller,
          story: story,
          gamificationController: _effectiveGamificationController,
        ),
      ),
    );
  }

  void _openPublishedPost(PublishedPost post) {
    final pc = DynamicPostsScope.maybeOf(context);
    if (pc == null) return;
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => PostDetailScreen(
          post: post,
          controller: pc,
          isAr: widget.controller.isAr,
          strings: widget.controller.strings,
          onOpenPost: _openPublishedPost,
          onOpenCategory: (catId) {
            Navigator.of(context).pop();
            _openPostsFeed(categoryId: catId);
          },
          onOpenTag: (tagId) {
            Navigator.of(context).pop();
            _openPostsFeed(tagId: tagId);
          },
          onInternalRoute: _handleInternalRoute,
        ),
      ),
    );
  }

  void _openPostsFeed({
    String? categoryId,
    String? tagId,
    PublishedContentType? contentType,
  }) {
    final pc = DynamicPostsScope.maybeOf(context);
    if (pc == null) return;
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => PostsFeedScreen(
          controller: pc,
          isAr: widget.controller.isAr,
          strings: widget.controller.strings,
          onOpenPost: _openPublishedPost,
          initialCategoryId: categoryId,
          initialTagId: tagId,
          initialContentType: contentType,
        ),
      ),
    );
  }

  void _openBasirahChat() {
    _selectTab(2);
  }

  void _openBasirahSettings() {
    Navigator.of(context).push(
      FadeSlideRoute<void>(
        builder: (_) => BasirahSettingsScreen(
          basirahController: _effectiveBasirahController,
        ),
      ),
    );
  }

  void _handleInternalRoute(String rawRoute) {
    final cleaned = rawRoute.split('#').first.split('?').first.trim();
    final parts = cleaned.split('/').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return;

    if (parts.first == 'checklist') {
      if (parts.length >= 2) {
        final section = widget.controller.bundle.sectionBySlug(parts[1]);
        if (section != null) {
          _openSection(section);
          return;
        }
      }
      Navigator.of(context).popUntil((r) => r.isFirst);
      _openLearningSubTab(0);
      return;
    }

    if (parts.first == 'article') {
      if (parts.length >= 2) {
        final article = widget.controller.bundle.articleBySlug(parts[1]);
        if (article != null) {
          _openArticle(article);
          return;
        }
      }
      Navigator.of(context).popUntil((r) => r.isFirst);
      _openLearningSubTab(3);
      return;
    }

    if (parts.first == 'post') {
      final pc = DynamicPostsScope.maybeOf(context);
      if (pc != null && parts.length >= 2) {
        pc.resolvePostBySlug(parts[1]).then((post) {
          if (!mounted) return;
          if (post != null) {
            _openPublishedPost(post);
          } else {
            _openPostsFeed();
          }
        });
        return;
      }
      if (pc != null) _openPostsFeed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final uc = widget.updateController;
    final bc = _effectiveBasirahController;
    final pc = DynamicPostsScope.maybeOf(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final s = widget.controller.strings;
        // Unified Phase 01 5-Tab Bottom Navigation:
        // 0: HOME | 1: LEARNING | 2: BASIRAH AI (center emphasis) | 3: PROTECTION | 4: MY PROFILE
        final dockItems = [
          (Icons.home_outlined, Icons.home_rounded, s.tabHome),
          (Icons.menu_book_outlined, Icons.menu_book_rounded, s.tabLearning),
          (Icons.psychology_outlined, Icons.psychology_rounded, s.tabBasirah),
          (Icons.verified_user_outlined, Icons.verified_user_rounded, s.tabProtection),
          (Icons.person_outline_rounded, Icons.person_rounded, s.tabSettings),
        ];

        return Stack(
          children: [
            ConfettiBurstOverlay(
              controller: _confetti,
              child: Scaffold(
                extendBody: true,
                body: Column(
                  children: [
                    if (uc != null)
                      ListenableBuilder(
                        listenable: uc,
                        builder: (context, _) {
                          if (!uc.showBanner) return const SizedBox.shrink();
                          return _AutoUpdateBanner(
                            controller: widget.controller,
                            updateController: uc,
                          );
                        },
                      ),
                    if (_boundNotificationController != null)
                      ListenableBuilder(
                        listenable: _boundNotificationController!,
                        builder: (context, _) {
                          final nc = _boundNotificationController!;
                          final isGateLocked =
                              AppSecurityGateScope.maybeOf(context)?.isLocked ??
                                  false;
                          if (isGateLocked ||
                              _locked ||
                              nc.foregroundBanner == null) {
                            return const SizedBox.shrink();
                          }
                          final banner = nc.foregroundBanner!;
                          return _ForegroundNotificationBanner(
                            appController: widget.controller,
                            event: banner,
                            onDismiss: nc.dismissForegroundBanner,
                            onOpen: () {
                              nc.queueRouteFromBanner();
                              _maybeFlushPendingNotificationRoute();
                            },
                          );
                        },
                      ),
                    Expanded(
                      child: IndexedStack(
                        index: _tabIndex,
                        children: [
                          HomeScreen(
                            controller: widget.controller,
                            basirahController: bc,
                            gamificationController: _effectiveGamificationController,
                            protectionController: _effectiveProtectionController,
                            threatRadarController: _effectiveThreatRadarController,
                            onOpenThreatRadar: _openThreatRadar,
                            onOpenBasirahChat: _openBasirahChat,
                            onOpenBasirahSettings: _openBasirahSettings,
                            onOpenBasirahTab: () => _selectTab(2),
                            onOpenProtectionTab: () => _selectTab(3),
                            onOpenCyberSos: _openCyberSos,
                            onOpenSecurityScore: _openSecurityScore,
                            onOpenSafetyChecklist: _openSafetyChecklist,
                            onOpenDailyChallenge: _openDailyChallenge,
                            onOpenAchievementsXp: _openAchievementsXp,
                            onOpenLearningJourney: () => _openLearningSubTab(1),
                            onOpenChecklistsTab: () => _openLearningSubTab(0),
                            onOpenStoriesTab: () => _openLearningSubTab(2),
                            onOpenSection: _openSection,
                            onOpenLesson: _openLesson,
                            onOpenArticle: _openArticle,
                            onOpenStory: _openStory,
                            dynamicPostsController: pc,
                            onOpenPublishedPost: pc != null ? _openPublishedPost : null,
                            onOpenPostsFeed: pc != null ? () => _openPostsFeed() : null,
                            onOpenProfileTab: () => _selectTab(4),
                            onCelebrate: () => _celebrate(showSnack: true),
                          ),
                          LearningHubScreen(
                            controller: widget.controller,
                            gamificationController: _effectiveGamificationController,
                            onOpenDailyChallenge: _openDailyChallenge,
                            subTabController: _learningSubTab,
                            onOpenSection: _openSection,
                            onOpenLesson: _openLesson,
                            onOpenStory: _openStory,
                            onOpenArticle: _openArticle,
                            dynamicPostsController: pc,
                            onOpenPublishedPost: pc != null ? _openPublishedPost : null,
                            onOpenPostsFeed: pc != null ? () => _openPostsFeed() : null,
                          ),
                          BasirahChatScreen(
                            basirahController: bc,
                            intelligenceController: _effectiveIntelController,
                            onOpenSectionSlug: _openSectionBySlug,
                            onOpenCyberSosId: _openCyberSosById,
                            embedded: true,
                          ),
                          ProtectionCenterScreen(
                            controller: widget.controller,
                            basirahController: bc,
                            protectionController: _effectiveProtectionController,
                            onOpenSection: _openSection,
                            onOpenLearningSubTab: _openLearningSubTab,
                            onOpenBasirahTab: () => _selectTab(2),
                            onOpenProfileTab: () => _selectTab(4),
                            onOpenCyberSos: _openCyberSos,
                            onOpenSafetyChecklist: _openSafetyChecklist,
                            onOpenSecurityScore: _openSecurityScore,
                            onOpenLinkCheck: _openLinkCheck,
                            threatRadarController: _effectiveThreatRadarController,
                            onOpenThreatRadar: _openThreatRadar,
                            onOpenScamWatch: _openScamWatch,
                            onOpenPlatformSafety: _openPlatformSafety,
                            onOpenNotificationCenter: () => _openNotificationCenter(initialTab: 0),
                          ),
                          SettingsScreen(
                            controller: widget.controller,
                            updateController: uc,
                            biometricGateway: widget.biometricGateway,
                            basirahController: bc,
                            gamificationController: _effectiveGamificationController,
                            accountCoordinator: AccountScopeProvider.maybeOf(context),
                            onOpenAchievementsXp: _openAchievementsXp,
                            onOpenThreatPreferences: () => _openNotificationCenter(initialTab: 1),
                            onOpenNotificationRoute: (route) {
                              if (route is ParsedNotificationRoute) {
                                _openNotificationRoute(route);
                              }
                            },
                            onOpenSection: _openSection,
                            onOpenLesson: _openLesson,
                            onOpenArticle: _openArticle,
                            onOpenStory: _openStory,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                bottomNavigationBar: _FloatingGlassDock(
                  selectedIndex: _tabIndex,
                  centerEmphasisIndex: 2,
                  items: dockItems,
                  onSelect: _selectTab,
                ),
              ),
            ),
            if (_locked &&
                widget.controller.biometricLockEnabled &&
                AppSecurityGateScope.maybeOf(context)?.active != true)
              Positioned.fill(
                child: CyberGuardianScreen(
                  controller: widget.controller,
                  updateController: uc,
                  basirahController: bc,
                  basirahIntelligenceController: _effectiveIntelController,
                  gamificationController: _effectiveGamificationController,
                  protectionController: _effectiveProtectionController,
                  threatRadarController: _effectiveThreatRadarController,
                  gateway: widget.biometricGateway,
                  onUnlocked: () {
                    if (mounted) setState(() => _locked = false);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FloatingGlassDock extends StatelessWidget {
  const _FloatingGlassDock({
    required this.selectedIndex,
    this.centerEmphasisIndex,
    required this.items,
    required this.onSelect,
  });

  final int selectedIndex;
  final int? centerEmphasisIndex;
  final List<(IconData, IconData, String)> items;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final isDark = p.brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: p.panel.withValues(alpha: isDark ? 0.88 : 0.94),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: p.stroke.withValues(alpha: 0.85)),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? Colors.black : p.deepPurple)
                        .withValues(alpha: isDark ? 0.44 : 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(i),
                        child: _buildItem(context, p, i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, NexaryxPalette p, int i) {
    final t = CyberelleSurfaceTokens.of(context);
    final selected = selectedIndex == i;
    final isCenter = centerEmphasisIndex == i;

    if (isCenter) {
      final centerFg = selected ? t.dockActiveForeground : p.gold;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: selected ? LinearGradient(colors: p.heroGradient) : null,
          color: selected ? null : p.tint.withValues(alpha: 0.72),
          border: selected ? null : Border.all(color: p.stroke),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: Icon(
                selected ? items[i].$2 : items[i].$1,
                size: 22,
                color: centerFg,
              ),
            ),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                items[i].$3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: NexaryxTheme.labelFontOf(context),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: centerFg,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: selected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  p.goldBright.withValues(alpha: 0.16),
                  p.gold.withValues(alpha: 0.18),
                  p.goldDeep.withValues(alpha: 0.14),
                ],
              )
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: selected ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: Icon(
              selected ? items[i].$2 : items[i].$1,
              size: 21,
              color: selected ? p.gold : p.sub,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              items[i].$3,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NexaryxTheme.labelFontOf(context),
                fontSize: 10.8,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? p.gold : p.sub,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoUpdateBanner extends StatelessWidget {
  const _AutoUpdateBanner({
    required this.controller,
    required this.updateController,
  });

  final AppController controller;
  final UpdateController updateController;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = controller.strings;
    final uc = updateController;
    final pct = (uc.downloadProgress * 100).round();
    final version = uc.manifest?.version ?? '';

    late final IconData icon;
    late final String title;
    String? subtitle;
    String? actionLabel;
    VoidCallback? onAction;

    switch (uc.status) {
      case UpdateStatus.downloading:
        icon = Icons.downloading_rounded;
        title = s.downloadingUpdate(pct);
      case UpdateStatus.readyToInstall:
        icon = Icons.system_update_rounded;
        title = s.updateReady;
        subtitle = version.isNotEmpty ? 'v$version' : null;
        actionLabel = s.installNow;
        onAction = uc.installDownloadedApk;
      case UpdateStatus.awaitingPermission:
        icon = Icons.security_update_warning_rounded;
        title = s.allowInstallTitle;
        subtitle = s.allowInstallSubtitle;
        actionLabel = s.allowPermissionBtn;
        onAction = uc.openInstallPermissionSettings;
      case UpdateStatus.available:
        icon = Icons.system_update_alt_rounded;
        title = s.updateAvailable(version);
        actionLabel = s.downloadAndInstall;
        onAction = uc.manifest == null ? null : () => uc.downloadAndInstall(uc.manifest!);
      default:
        return const SizedBox.shrink();
    }

    return Material(
      color: p.tint,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.stroke)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, color: p.gold, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            style: TextStyle(color: p.sub, fontSize: 11.5),
                          ),
                      ],
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: onAction,
                      child: Text(actionLabel, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                  if (uc.status != UpdateStatus.downloading)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: uc.dismissBanner,
                      icon: Icon(Icons.close_rounded, color: p.sub, size: 18),
                    ),
                ],
              ),
              if (uc.status == UpdateStatus.downloading) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: uc.downloadProgress > 0 ? uc.downloadProgress : null,
                    minHeight: 4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ForegroundNotificationBanner extends StatelessWidget {
  const _ForegroundNotificationBanner({
    required this.appController,
    required this.event,
    required this.onDismiss,
    required this.onOpen,
  });

  final AppController appController;
  final IncomingNotificationEvent event;
  final VoidCallback onDismiss;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final s = appController.strings;
    final isAlert = event.type == 'security_alert';

    return Material(
      color: p.panel,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isAlert
                    ? p.advanced.withValues(alpha: 0.45)
                    : p.stroke,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isAlert
                    ? Icons.shield_rounded
                    : Icons.notifications_active_rounded,
                color: isAlert ? p.advanced : p.gold,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    if (event.body.isNotEmpty)
                      Text(
                        event.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.sub, fontSize: 11.8),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onOpen,
                child: Text(s.m8BannerOpen),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: s.m8BannerDismiss,
                onPressed: onDismiss,
                icon: Icon(Icons.close_rounded, color: p.sub, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
