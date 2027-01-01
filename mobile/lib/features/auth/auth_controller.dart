import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_gateway.dart';
import 'auth_models.dart';

/// Manages CYBERELLE's optional cloud authentication state independently from
/// local `BiometricAuthenticationController` / `AppSecurityGate` app locking.
///
/// Offline-first Guest Mode is the default: zero Firebase Anonymous Auth
/// accounts are created for guests.
class AuthController extends ChangeNotifier {
  AuthController({AuthGateway? gateway})
      : _gateway = gateway ?? const UnconfiguredAuthGateway() {
    _currentUser = _gateway.currentUser;
    _subscription = _gateway.authStateChanges.listen((user) {
      final changed = _currentUser?.uid != user?.uid ||
          _currentUser?.emailVerified != user?.emailVerified ||
          _currentUser?.displayName != user?.displayName;
      _currentUser = user;
      if (changed) notifyListeners();
    });
  }

  final AuthGateway _gateway;
  StreamSubscription<AuthUser?>? _subscription;

  AuthUser? _currentUser;
  bool _busy = false;
  AuthErrorCode _lastError = AuthErrorCode.none;
  bool _passwordResetSent = false;
  bool _verificationEmailSent = false;

  bool get isConfigured => _gateway.isConfigured;
  bool get isGoogleSignInAvailable => _gateway.isGoogleSignInAvailable;
  bool get isBusy => _busy;
  bool get isSignedIn => _currentUser != null;
  bool get isGuest => _currentUser == null;
  AuthUser? get currentUser => _currentUser;
  AuthErrorCode get lastError => _lastError;
  bool get passwordResetSent => _passwordResetSent;
  bool get verificationEmailSent => _verificationEmailSent;

  AuthSessionStatus get sessionStatus {
    final user = _currentUser;
    if (user == null) return AuthSessionStatus.guest;
    if (user.emailVerified || user.provider == AuthProviderKind.google) {
      return AuthSessionStatus.signedInVerified;
    }
    return AuthSessionStatus.signedInUnverified;
  }

  void clearError() {
    if (_lastError == AuthErrorCode.none &&
        !_passwordResetSent &&
        !_verificationEmailSent) {
      return;
    }
    _lastError = AuthErrorCode.none;
    _passwordResetSent = false;
    _verificationEmailSent = false;
    notifyListeners();
  }

  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    return _run(() async {
      final result = await _gateway.signUpWithEmail(
        email: email.trim(),
        password: password,
        displayName: displayName.trim(),
      );
      if (result.ok) {
        _currentUser = result.user ?? _gateway.currentUser;
        // Best-effort verification email immediately after sign-up.
        final verifyRes = await _gateway.sendEmailVerification();
        _verificationEmailSent = verifyRes.ok;
      } else {
        _lastError = result.errorCode;
      }
      return result;
    });
  }

  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _run(() async {
      final result = await _gateway.signInWithEmail(
        email: email.trim(),
        password: password,
      );
      if (result.ok) {
        _currentUser = result.user ?? _gateway.currentUser;
      } else {
        _lastError = result.errorCode;
      }
      return result;
    });
  }

  Future<AuthResult> signInWithGoogle() async {
    return _run(() async {
      final result = await _gateway.signInWithGoogle();
      if (result.ok) {
        _currentUser = result.user ?? _gateway.currentUser;
      } else {
        _lastError = result.errorCode;
      }
      return result;
    });
  }

  Future<AuthResult> sendEmailVerification() async {
    return _run(() async {
      final result = await _gateway.sendEmailVerification();
      _verificationEmailSent = result.ok;
      if (!result.ok) _lastError = result.errorCode;
      return result;
    });
  }

  Future<void> refreshUser() async {
    if (!isConfigured || isGuest) return;
    final refreshed = await _gateway.reloadCurrentUser();
    _currentUser = refreshed;
    notifyListeners();
  }

  Future<AuthResult> sendPasswordResetEmail(String email) async {
    return _run(() async {
      final result = await _gateway.sendPasswordResetEmail(email: email.trim());
      _passwordResetSent = result.ok;
      if (!result.ok) _lastError = result.errorCode;
      return result;
    });
  }

  Future<AuthResult> reauthenticateWithPassword(String password) async {
    return _run(() async {
      final result = await _gateway.reauthenticateWithPassword(password: password);
      if (!result.ok) _lastError = result.errorCode;
      return result;
    });
  }

  Future<AuthResult> reauthenticateWithGoogle() async {
    return _run(() async {
      final result = await _gateway.reauthenticateWithGoogle();
      if (!result.ok) _lastError = result.errorCode;
      return result;
    });
  }

  Future<AuthResult> changePassword(String newPassword) async {
    return _run(() async {
      final result = await _gateway.changePassword(newPassword: newPassword);
      if (!result.ok) _lastError = result.errorCode;
      return result;
    });
  }

  Future<AuthResult> updateDisplayName(String displayName) async {
    return _run(() async {
      final result = await _gateway.updateAuthDisplayName(displayName.trim());
      if (result.ok) {
        _currentUser = result.user ?? _currentUser?.copyWith(displayName: displayName.trim());
      } else {
        _lastError = result.errorCode;
      }
      return result;
    });
  }

  Future<void> signOut() async {
    _busy = true;
    _lastError = AuthErrorCode.none;
    notifyListeners();
    try {
      await _gateway.signOut();
      _currentUser = null;
      _passwordResetSent = false;
      _verificationEmailSent = false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<AuthResult> deleteCurrentUser() async {
    return _run(() async {
      final result = await _gateway.deleteCurrentUser();
      if (result.ok) {
        _currentUser = null;
        _passwordResetSent = false;
        _verificationEmailSent = false;
      } else {
        _lastError = result.errorCode;
      }
      return result;
    });
  }

  Future<AuthResult> _run(Future<AuthResult> Function() op) async {
    _busy = true;
    _lastError = AuthErrorCode.none;
    _passwordResetSent = false;
    notifyListeners();
    try {
      return await op();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _gateway.dispose();
    super.dispose();
  }
}
