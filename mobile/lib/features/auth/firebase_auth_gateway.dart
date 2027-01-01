import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import 'auth_gateway.dart';
import 'auth_models.dart';

/// Production [AuthGateway] backed by Firebase Auth + `google_sign_in` 7.2.0.
///
/// Key details:
/// - **Guest Mode never uses Anonymous Auth** — `signOut()` leaves the user in
///   pure local Guest Mode (0 Spark MAUs, 0 network calls).
/// - **`google_sign_in` 7.2.0 API**: calls `GoogleSignIn.instance.initialize()`
///   (guarded with `!kIsWeb`), `authenticate()`, and passes `idToken`-only
///   `GoogleAuthProvider.credential(idToken: ...)`.
/// - Maps all `FirebaseAuthException` codes to safe, non-enumerating
///   [AuthErrorCode] values without leaking raw messages or credentials.
class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({
    FirebaseAuth? auth,
    bool googleConfigured = true,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _googleConfigured = googleConfigured;

  final FirebaseAuth _auth;
  final bool _googleConfigured;
  bool _googleInitialized = false;

  Future<bool> _ensureGoogleInitialized() async {
    if (kIsWeb || !_googleConfigured) return false;
    if (_googleInitialized) return true;
    try {
      await GoogleSignIn.instance.initialize();
      _googleInitialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  AuthUser _mapUser(User user) {
    final isGoogle = user.providerData.any((p) => p.providerId == 'google.com');
    return AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName ?? '',
      emailVerified: user.emailVerified || isGoogle,
      provider: isGoogle ? AuthProviderKind.google : AuthProviderKind.emailPassword,
      createdAt: user.metadata.creationTime?.toUtc(),
    );
  }

  AuthErrorCode _mapAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' ||
      'INVALID_LOGIN_CREDENTIALS' =>
        AuthErrorCode.invalidCredentials,
      'invalid-email' => AuthErrorCode.invalidEmail,
      'weak-password' => AuthErrorCode.weakPassword,
      'email-already-in-use' => AuthErrorCode.emailAlreadyInUse,
      'too-many-requests' => AuthErrorCode.tooManyRequests,
      'network-request-failed' => AuthErrorCode.offline,
      'requires-recent-login' => AuthErrorCode.requiresRecentLogin,
      'user-disabled' => AuthErrorCode.userDisabled,
      'operation-not-allowed' => AuthErrorCode.operationNotAllowed,
      'account-exists-with-different-credential' =>
        AuthErrorCode.accountExistsWithDifferentCredential,
      _ => AuthErrorCode.unknown,
    };
  }

  @override
  bool get isConfigured => true;

  @override
  bool get isGoogleSignInAvailable => !kIsWeb && _googleConfigured;

  @override
  AuthUser? get currentUser {
    final u = _auth.currentUser;
    return u == null ? null : _mapUser(u);
  }

  @override
  Stream<AuthUser?> get authStateChanges =>
      _auth.authStateChanges().map((u) => u == null ? null : _mapUser(u));

  @override
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) return const AuthResult.failure(AuthErrorCode.unknown);
      final safeName = displayName.trim();
      if (safeName.isNotEmpty) {
        await user.updateDisplayName(
          safeName.length <= 60 ? safeName : safeName.substring(0, 60),
        );
      }
      return AuthResult.success(user: _mapUser(user));
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) return const AuthResult.failure(AuthErrorCode.unknown);
      return AuthResult.success(user: _mapUser(user));
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    if (!await _ensureGoogleInitialized()) {
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const AuthResult.failure(AuthErrorCode.googleUnavailable);
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final cred = await _auth.signInWithCredential(credential);
      final user = cred.user;
      if (user == null) return const AuthResult.failure(AuthErrorCode.unknown);
      return AuthResult.success(user: _mapUser(user));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult.failure(AuthErrorCode.googleCancelled);
      }
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    }
  }

  @override
  Future<AuthResult> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    try {
      await user.sendEmailVerification();
      return AuthResult.success(user: _mapUser(user));
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      final reloaded = _auth.currentUser;
      return reloaded == null ? null : _mapUser(reloaded);
    } catch (_) {
      return _mapUser(user);
    }
  }

  @override
  Future<AuthResult> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      // Non-enumerating: treat user-not-found as success in UX.
      if (e.code == 'user-not-found') return const AuthResult.success();
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<AuthResult> reauthenticateWithPassword({required String password}) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    try {
      final cred = EmailAuthProvider.credential(email: email, password: password);
      await user.reauthenticateWithCredential(cred);
      return AuthResult.success(user: _mapUser(user));
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<AuthResult> reauthenticateWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    if (!await _ensureGoogleInitialized()) {
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return const AuthResult.failure(AuthErrorCode.googleUnavailable);
      }
      final cred = GoogleAuthProvider.credential(idToken: idToken);
      await user.reauthenticateWithCredential(cred);
      return AuthResult.success(user: _mapUser(user));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult.failure(AuthErrorCode.googleCancelled);
      }
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    }
  }

  @override
  Future<AuthResult> changePassword({required String newPassword}) async {
    final user = _auth.currentUser;
    if (user == null) return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    try {
      await user.updatePassword(newPassword);
      return AuthResult.success(user: _mapUser(user));
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<AuthResult> updateAuthDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    try {
      final safe = displayName.trim();
      await user.updateDisplayName(safe.length <= 60 ? safe : safe.substring(0, 60));
      return AuthResult.success(user: _mapUser(_auth.currentUser ?? user));
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (!kIsWeb && _googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    await _auth.signOut();
  }

  @override
  Future<AuthResult> deleteCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    try {
      await user.delete();
      try {
        if (!kIsWeb && _googleInitialized) {
          await GoogleSignIn.instance.signOut();
        }
      } catch (_) {}
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapAuthError(e));
    } catch (_) {
      return const AuthResult.failure(AuthErrorCode.unknown);
    }
  }

  @override
  void dispose() {}
}
