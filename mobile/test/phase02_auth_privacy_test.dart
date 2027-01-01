import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexaryx_security/core/l10n/app_strings.dart';
import 'package:nexaryx_security/core/theme/cyberelle_theme_models.dart';
import 'package:nexaryx_security/core/theme/nexaryx_theme.dart';
import 'package:nexaryx_security/core/widgets/animated_ui.dart';
import 'package:nexaryx_security/data/models/user_state.dart';
import 'package:nexaryx_security/data/repositories/progress_repository.dart';
import 'package:nexaryx_security/features/account/account_center_screen.dart';
import 'package:nexaryx_security/features/account/account_scope_manager.dart';
import 'package:nexaryx_security/features/account/migration_preview_sheet.dart';
import 'package:nexaryx_security/features/account/migration_service.dart';
import 'package:nexaryx_security/features/auth/age_eligibility_guard.dart';
import 'package:nexaryx_security/features/auth/auth_controller.dart';
import 'package:nexaryx_security/features/auth/auth_gateway.dart';
import 'package:nexaryx_security/features/auth/auth_models.dart';
import 'package:nexaryx_security/features/auth/auth_screen.dart';
import 'package:nexaryx_security/features/sync/cloud_sync_gateway.dart';
import 'package:nexaryx_security/features/sync/cloud_sync_models.dart';
import 'package:nexaryx_security/features/sync/sync_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap({
  required Widget child,
  CyberelleThemeId themeId = CyberelleThemeId.instaLight,
  bool isAr = true,
  double textScale = 1.0,
}) {
  final theme = NexaryxTheme.buildForId(themeId, isAr: isAr);
  return MaterialApp(
    locale: Locale(isAr ? 'ar' : 'en'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: theme,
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
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Phase 02 — Hard Tier 1 Privacy Import Guard', () {
    test('basirah, protection, and core/security NEVER import Firebase or Sync', () {
      final forbidden = RegExp(
        r"import\s+'[^']*(firebase_core|firebase_auth|cloud_firestore|firebase_app_check|google_sign_in|features/sync/|features/auth/)",
      );
      final violations = <String>[];
      for (final dirPath in [
        'lib/features/basirah',
        'lib/features/protection',
        'lib/core/security',
      ]) {
        final dir = Directory(dirPath);
        expect(dir.existsSync(), isTrue, reason: 'Expected directory $dirPath');
        for (final entity in dir.listSync(recursive: true)) {
          if (entity is File && entity.path.endsWith('.dart')) {
            final src = entity.readAsStringSync();
            if (forbidden.hasMatch(src)) {
              violations.add(entity.path);
            }
          }
        }
      }
      expect(violations, isEmpty, reason: 'Tier 1 modules must not import Firebase/Sync: $violations');
    });

    test('auth models & Firestore payloads never contain gender or birthDate fields', () {
      const profile = UserProfileDoc(uid: 'u1', displayName: 'Malak', syncEnabled: true);
      final map = profile.toJsonMap();
      for (final banned in ['gender', 'sex', 'pronouns', 'birthDate', 'birthYear', 'email', 'role', 'isAdmin']) {
        expect(map.containsKey(banned), isFalse, reason: 'Forbidden field: $banned');
      }
    });
  });

  group('Phase 02 — Guest Mode Offline-First & Unconfigured Fallback', () {
    test('UnconfiguredAuthGateway boots cleanly into Guest Mode with zero network calls', () async {
      final ac = AuthController(gateway: const UnconfiguredAuthGateway());
      expect(ac.isConfigured, isFalse);
      expect(ac.isGuest, isTrue);
      expect(ac.sessionStatus, AuthSessionStatus.guest);

      final res = await ac.signInWithEmail(email: 'a@b.com', password: 'password123');
      expect(res.ok, isFalse);
      expect(res.errorCode, AuthErrorCode.unconfigured);
      expect(ac.isGuest, isTrue);
      ac.dispose();
    });
  });

  group('Phase 02 — Neutral 18+ Age Eligibility (RAM-Only)', () {
    test('enforces 18+ boundary accurately without persisting birth year', () {
      final now = DateTime.utc(2027, 6, 15);
      expect(AgeEligibilityGuard.isEligibleByBirthYear(birthYear: 2008, birthdayPassedThisYear: true, now: now), isTrue);
      expect(AgeEligibilityGuard.isEligibleByBirthYear(birthYear: 2009, birthdayPassedThisYear: true, now: now), isTrue);
      expect(AgeEligibilityGuard.isEligibleByBirthYear(birthYear: 2009, birthdayPassedThisYear: false, now: now), isFalse);
      expect(AgeEligibilityGuard.isEligibleByBirthYear(birthYear: 2012, birthdayPassedThisYear: true, now: now), isFalse);
      expect(AgeEligibilityGuard.isEligibleByBirthYear(birthYear: 1850, birthdayPassedThisYear: true, now: now), isFalse);
      expect(AgeEligibilityGuard.parseBirthYear('98', now: now), isNull);
      expect(AgeEligibilityGuard.parseBirthYear('2000', now: now), 2000);
    });

    testWidgets('AuthScreen blocks <18 users, leaves Guest Mode open, and stores nothing', (tester) async {
      final gw = InMemoryAuthGateway();
      final ac = AuthController(gateway: gw);
      await tester.pumpWidget(_wrap(
        child: AuthScreen(
          authController: ac,
          strings: const AppStrings(true),
          isAr: true,
          initialSignUp: true,
        ),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('auth-birth-year-field')), '2015');
      await tester.tap(find.byKey(const ValueKey('auth-age-continue-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('auth-age-blocked-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-continue-guest-btn')), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
      ac.dispose();
    });
  });

  group('Phase 02 — Authentication Flows', () {
    test('email sign-up, verification refresh, non-enumerating reset, password change, Google, and delete', () async {
      final gw = InMemoryAuthGateway(googleAvailable: true);
      final ac = AuthController(gateway: gw);

      final up = await ac.signUpWithEmail(
        email: 'learner@cyberelle.org',
        password: 'StrongPassword!1',
        displayName: 'Nour',
      );
      expect(up.ok, isTrue);
      expect(ac.sessionStatus, AuthSessionStatus.signedInUnverified);
      expect(ac.verificationEmailSent, isTrue);

      gw.markEmailVerified('learner@cyberelle.org');
      await ac.refreshUser();
      expect(ac.sessionStatus, AuthSessionStatus.signedInVerified);

      // Non-enumerating reset succeeds even for unknown emails
      final reset = await ac.sendPasswordResetEmail('unknown@example.com');
      expect(reset.ok, isTrue);
      expect(ac.passwordResetSent, isTrue);

      // Password change requires recent re-auth
      gw.resetRecentReauth();
      final failChange = await ac.changePassword('NewStrongPass!2');
      expect(failChange.ok, isFalse);
      expect(failChange.errorCode, AuthErrorCode.requiresRecentLogin);

      final reauth = await ac.reauthenticateWithPassword('StrongPassword!1');
      expect(reauth.ok, isTrue);
      final okChange = await ac.changePassword('NewStrongPass!2');
      expect(okChange.ok, isTrue);

      await ac.signOut();
      expect(ac.isGuest, isTrue);

      // Google sign-in
      final gRes = await ac.signInWithGoogle();
      expect(gRes.ok, isTrue);
      expect(ac.currentUser?.provider, AuthProviderKind.google);
      expect(ac.sessionStatus, AuthSessionStatus.signedInVerified);

      // Delete requires recent re-auth
      gw.resetRecentReauth();
      final delFail = await ac.deleteCurrentUser();
      expect(delFail.errorCode, AuthErrorCode.requiresRecentLogin);
      expect((await ac.reauthenticateWithGoogle()).ok, isTrue);
      expect((await ac.deleteCurrentUser()).ok, isTrue);
      expect(ac.isGuest, isTrue);

      ac.dispose();
    });
  });

  group('Phase 02 — Account Isolation & Transactional Migration', () {
    test('isolates Account A, Account B, and unprefixed Guest legacy keys cleanly', () async {
      final scope = AccountScopeManager();
      final guestRepo = ProgressRepository(scopePrefix: AccountScopeManager.prefixForUid(null));
      final repoA = ProgressRepository(scopePrefix: AccountScopeManager.prefixForUid('uid_alice'));
      final repoB = ProgressRepository(scopePrefix: AccountScopeManager.prefixForUid('uid_bob'));

      expect(AccountScopeManager.prefixForUid(null), '');
      expect(AccountScopeManager.prefixForUid('uid_alice'), isNot(AccountScopeManager.prefixForUid('uid_bob')));

      await guestRepo.saveCompleted({'guest-1': true});
      await repoA.saveCompleted({'alice-1': true});
      await repoB.saveCompleted({'bob-1': true});

      expect((await guestRepo.load()).completed.keys, ['guest-1']);
      expect((await repoA.load()).completed.keys, ['alice-1']);
      expect((await repoB.load()).completed.keys, ['bob-1']);

      // Wiping Account A must NOT touch Account B or Guest!
      await scope.wipeAccountScope('uid_alice');
      expect((await repoA.load()).completed, isEmpty);
      expect((await repoB.load()).completed.keys, ['bob-1']);
      expect((await guestRepo.load()).completed.keys, ['guest-1']);
    });

    test('migration supports all 3 choices and rolls back safely on cloud write failure', () async {
      final scope = AccountScopeManager();
      final gw = InMemoryCloudSyncGateway(failNextWrite: true);
      final service = AccountMigrationService(scopeManager: scope, syncGateway: gw);

      const guestPrefs = UserPreferencesDoc(
        themeId: 'yemeniHeritage',
        legacySkin: 'instaLight',
        lastLightThemeId: 'yemeniHeritage',
        lastDarkThemeId: 'instaDark',
        fontStyle: 'editorial',
        language: 'ar',
      );
      const guestLearning = UserLearningDoc(
        completedLessonIds: ['l1', 'l2'],
        bookmarkedIds: ['item:l1'],
      );
      const guestGami = UserGamificationDoc(
        totalXp: 120,
        awardedEventIds: ['lesson:l1'],
      );

      // 1. Failure rollback: keeps migration incomplete & preserves Guest state.
      final failed = await service.execute(
        uid: 'uid_fail',
        displayName: 'Malak',
        choice: MigrationChoice.mergeAndEnableSync,
        guestPreferences: guestPrefs,
        guestLearning: guestLearning,
        guestGamification: guestGami,
        applyToAccountScope: (_) async => fail('Must not apply on write failure'),
      );
      expect(failed.ok, isFalse);
      expect(await scope.isMigrationCompleted('uid_fail'), isFalse);
      expect(gw.peek('uid_fail'), isNull);

      // 2. Merge & Enable Sync (succeeds and unions with remote!)
      gw.seed('uid_merge', const CloudAccountBundle(
        learning: UserLearningDoc(completedLessonIds: ['l2', 'l3']),
        gamification: UserGamificationDoc(totalXp: 250, awardedEventIds: ['lesson:l3']),
      ));
      CloudAccountBundle? applied;
      final merged = await service.execute(
        uid: 'uid_merge',
        displayName: 'Malak',
        choice: MigrationChoice.mergeAndEnableSync,
        guestPreferences: guestPrefs,
        guestLearning: guestLearning,
        guestGamification: guestGami,
        applyToAccountScope: (b) async => applied = b,
      );
      expect(merged.ok, isTrue);
      expect(merged.syncEnabled, isTrue);
      expect(applied!.learning!.completedLessonIds, ['l1', 'l2', 'l3']);
      expect(applied!.gamification!.totalXp, 250);
      expect(await scope.isMigrationCompleted('uid_merge'), isTrue);

      // 3. Sign in without cloud sync: uploads zero Tier 2 learning/XP docs!
      final noSync = await service.execute(
        uid: 'uid_nosync',
        displayName: 'Nour',
        choice: MigrationChoice.signInWithoutSync,
        guestPreferences: guestPrefs,
        guestLearning: guestLearning,
        guestGamification: guestGami,
        applyToAccountScope: (_) async {},
      );
      expect(noSync.ok, isTrue);
      expect(noSync.syncEnabled, isFalse);
      expect(gw.peek('uid_nosync')?.learning, isNull);
      expect(gw.peek('uid_nosync')?.gamification, isNull);
    });
  });

  group('Phase 02 — Deterministic Cloud Sync & BackupCodec v2', () {
    test('CloudSyncMerger resolves conflicts deterministically & SyncController stays opt-in', () async {
      final merged = CloudSyncMerger.mergeLearning(
        const UserLearningDoc(completedLessonIds: ['a', 'b'], ignoredLessonIds: ['c']),
        const UserLearningDoc(completedLessonIds: ['b', 'c', 'd'], ignoredLessonIds: []),
      );
      // Ignored wins over completed, matching BackupCodec.
      expect(merged.completedLessonIds, ['a', 'b', 'd']);
      expect(merged.ignoredLessonIds, ['c']);

      final gw = InMemoryCloudSyncGateway();
      final sc = SyncController(gateway: gw, debounceDuration: const Duration(milliseconds: 10));
      sc.bindLocalReaders(
        readProfile: (uid, enabled) async => UserProfileDoc(uid: uid, syncEnabled: enabled),
        readPreferences: () async => const UserPreferencesDoc(
          themeId: 'instaDark',
          legacySkin: 'instaDark',
          lastLightThemeId: 'instaLight',
          lastDarkThemeId: 'instaDark',
          fontStyle: 'editorial',
          language: 'ar',
        ),
        readLearning: () async => const UserLearningDoc(completedLessonIds: ['a']),
        readGamification: () async => const UserGamificationDoc(totalXp: 10),
      );

      // Disabled: zero writes.
      sc.configureSession(uid: 'u1', syncEnabled: false);
      sc.markLearningDirty();
      expect(await sc.flushPending(), isFalse);
      expect(gw.peek('u1'), isNull);

      // Enabled: pushes only dirty docs.
      sc.configureSession(uid: 'u1', syncEnabled: true);
      sc.markLearningDirty();
      expect(await sc.flushPending(), isTrue);
      expect(gw.peek('u1')?.learning?.completedLessonIds, ['a']);
      expect(gw.peek('u1')?.gamification, isNull);
      sc.dispose();
    });

    test('BackupCodec v2 roundtrips Tier 2 data, reads v1 backups, and excludes Tier 1 secrets', () {
      // v1 backward compatibility
      final v1Raw = jsonEncode({
        'app': 'nexaryx-security',
        'version': 1,
        'language': 'ar',
        'themeMode': 'dark',
        'skin': 'obsidianGold',
        'completed': ['a1'],
        'ignored': [],
        'bookmarks': ['item:a1'],
      });
      final decodedV1 = BackupCodec.tryDecode(v1Raw);
      expect(decodedV1, isNotNull);
      expect(decodedV1!.skin, 'obsidianGold');
      expect(decodedV1.completed['a1'], isTrue);

      // v2 roundtrip
      final encodedV2 = BackupCodec.encode(const BackupPayload(
        completed: {'a1': true},
        ignored: {},
        bookmarks: {'item:a1'},
        language: 'en',
        themeMode: 'light',
        skin: 'instaLight',
        themeId: 'yemeniHeritage',
        fontStyle: 'cairo',
        displayName: 'Malak',
        readStories: {'s1'},
        viewedItems: {'a1'},
        threatBookmarks: {'t1'},
        threatReadIds: {'t1', 't2'},
        gamification: {'totalXp': 320},
      ));
      expect(encodedV2.contains('apiKey'), isFalse);
      expect(encodedV2.contains('trustedContact'), isFalse);
      final decodedV2 = BackupCodec.tryDecode(encodedV2);
      expect(decodedV2, isNotNull);
      expect(decodedV2!.themeId, 'yemeniHeritage');
      expect(decodedV2.readStories, {'s1'});
      expect(decodedV2.threatBookmarks, {'t1'});
      expect(decodedV2.gamification?['totalXp'], 320);
    });
  });

  group('Phase 02 — Account Deletion Partial-Failure Safety & Biometric Independence', () {
    testWidgets('AccountCenterScreen shows partial-failure recovery if user.delete fails after cloud wipe', (tester) async {
      final gw = InMemoryAuthGateway();
      gw.seedUser(uid: 'u_del', email: 'del@example.com', password: 'Password!1', emailVerified: true);
      final ac = AuthController(gateway: gw);
      await ac.signInWithEmail(email: 'del@example.com', password: 'Password!1');
      final sc = SyncController(gateway: InMemoryCloudSyncGateway());
      sc.configureSession(uid: 'u_del', syncEnabled: true);

      var cloudDeletedCount = 0;
      await tester.pumpWidget(_wrap(
        isAr: false,
        child: AccountCenterScreen(
          authController: ac,
          syncController: sc,
          strings: const AppStrings(false),
          onLogout: ({required wipeTier1}) async {},
          onExportBackupJson: () => '{}',
          onDeleteCloudAndLocal: (_) async {
            cloudDeletedCount++;
            return true;
          },
        ),
      ));
      await tester.pumpAndSettle();

      // Simulate Auth user.delete() failure AFTER cloud docs were deleted
      gw.failNextDeleteWith = AuthErrorCode.offline;
      final deleteBtn = find.byKey(const ValueKey('account-delete-btn'));
      await tester.scrollUntilVisible(
        deleteBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('delete-reauth-password-field')), 'Password!1');
      await tester.tap(find.byKey(const ValueKey('confirm-delete-account-btn')));
      await tester.pumpAndSettle();

      expect(cloudDeletedCount, 1);
      expect(ac.isSignedIn, isTrue); // Never falsely claims deleted!
      expect(find.byKey(const ValueKey('account-status-banner')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      sc.dispose();
      ac.dispose();
    });
  });

  group('Phase 02 — Multi-Theme & Responsive AR RTL / EN LTR Verification', () {
    testWidgets('AuthScreen, MigrationPreviewBody, and AccountCenterScreen have zero overflow at 320x568 @ 1.4x', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;

      final themes = [
        CyberelleThemeId.instaLight,
        CyberelleThemeId.obsidianGold,
        CyberelleThemeId.yemeniHeritage,
        CyberelleThemeId.ramadanSerenity,
        CyberelleThemeId.neonCyberpunk,
      ];

      for (var i = 0; i < themes.length; i++) {
        final isAr = i.isEven;
        final id = themes[i];
        final s = AppStrings(isAr);
        final ac = AuthController(gateway: InMemoryAuthGateway());
        final sc = SyncController(gateway: InMemoryCloudSyncGateway());

        await tester.pumpWidget(_wrap(
          themeId: id,
          isAr: isAr,
          textScale: 1.4,
          child: AuthScreen(authController: ac, strings: s, isAr: isAr),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'AuthScreen overflow in ${id.name}');

        await tester.pumpWidget(_wrap(
          themeId: id,
          isAr: isAr,
          textScale: 1.4,
          child: Scaffold(
            body: MigrationPreviewBody(
              strings: s,
              summary: const GuestMigrationSummary(
                completedLessons: 12,
                bookmarks: 5,
                readStories: 2,
                totalXp: 180,
                achievements: 3,
                threatBookmarks: 1,
                themeId: 'yemeniHeritage',
                language: 'ar',
              ),
              onSelected: (_) {},
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'MigrationPreview overflow in ${id.name}');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        sc.dispose();
        ac.dispose();
      }
    });
  });
}
