// Generated from mobile/firebase/google-services.json and
// mobile/firebase/GoogleService-Info.plist for CYBERELLE (project: cyberelle-security).
//
// NOTE: Firebase client configuration identifies the app/project; it is NOT a
// privileged admin secret. Authorization is enforced strictly by Firestore
// Security Rules and Firebase App Check.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static const String projectId = 'cyberelle-security';
  static const String projectNumber = '573531028027';
  static const bool isConfigured = true;

  static FirebaseOptions? get currentPlatformOrNull {
    if (kIsWeb) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return null;
    }
  }

  static FirebaseOptions get currentPlatform {
    final options = currentPlatformOrNull;
    if (options == null) {
      throw UnsupportedError(
        'DefaultFirebaseOptions are configured only for Android and iOS.',
      );
    }
    return options;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCCaXLwEakURlF4vMnv5jWTi54BuFiSbBI',
    appId: '1:573531028027:android:dcac020901b9062f223a1e',
    messagingSenderId: '573531028027',
    projectId: 'cyberelle-security',
    storageBucket: 'cyberelle-security.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAbc4EK2Qa5ztlFfYVEEqYtnYZnRfvM-uA',
    appId: '1:573531028027:ios:07a328a0647ca599223a1e',
    messagingSenderId: '573531028027',
    projectId: 'cyberelle-security',
    storageBucket: 'cyberelle-security.firebasestorage.app',
    iosClientId:
        '573531028027-vr5dlakmstqe4d6iaii03qtm8c97mebf.apps.googleusercontent.com',
    iosBundleId: 'com.nexaryx.nexaryxSecurity',
  );
}
