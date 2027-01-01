import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Optional compile-time toggle to point Firebase SDKs at the local/CI Emulator Suite.
const bool kUseFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

/// Optional compile-time flag to activate App Check debug provider during dev/testing.
/// NEVER set in production release builds.
const bool kUseAppCheckDebug = bool.fromEnvironment('USE_APP_CHECK_DEBUG');

/// Optional host override (e.g., `10.0.2.2` on Android emulator, `127.0.0.1` on CI/iOS).
const String kFirebaseEmulatorHost = String.fromEnvironment(
  'FIREBASE_EMULATOR_HOST',
  defaultValue: '127.0.0.1',
);

/// Safe, offline-first Firebase initialization & App Check setup for CYBERELLE.
///
/// Guarantees:
/// - **Zero-crash Guest Mode fallback**: if config is missing, unsupported, or
///   initialization fails offline, returns `false` and the app runs cleanly in
///   Guest Mode with `UnconfiguredAuthGateway` & `NoopCloudSyncGateway`.
/// - **App Check starts in monitoring mode**: Play Integrity (Android release),
///   App Attest with DeviceCheck fallback (iOS release), Debug provider strictly
///   behind `kUseAppCheckDebug` or non-release builds.
class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  static Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      final options = DefaultFirebaseOptions.currentPlatformOrNull;
      if (options == null) return false;

      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }

      if (kUseFirebaseEmulator) {
        await FirebaseAuth.instance.useAuthEmulator(kFirebaseEmulatorHost, 9099);
        FirebaseFirestore.instance.useFirestoreEmulator(kFirebaseEmulatorHost, 8080);
      } else {
        // Monitoring-first App Check activation (defense-in-depth).
        // Do NOT enforce hard rejection until Direct APK, Play AAB, and iOS
        // compatibility have been verified on real devices.
        try {
          final useDebug = !kReleaseMode || kUseAppCheckDebug;
          await FirebaseAppCheck.instance.activate(
            providerAndroid: useDebug
                ? const AndroidDebugProvider()
                : const AndroidPlayIntegrityProvider(),
            providerApple: useDebug
                ? const AppleDebugProvider()
                : const AppleAppAttestWithDeviceCheckFallbackProvider(),
          );
        } catch (_) {
          // App Check activation failure must never block app startup or Guest Mode.
        }
      }

      // Enable bounded offline cache for signed-in Firestore sessions.
      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: 25 * 1024 * 1024, // 25 MiB cap
        );
      } catch (_) {}

      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }
}
