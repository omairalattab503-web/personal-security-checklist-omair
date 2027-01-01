import 'dart:async';

import 'auth_models.dart';

/// Testable abstraction isolating authentication state from Firebase SDK internals.
///
/// Implementations:
/// - [FirebaseAuthGateway]: production Firebase Auth + Google Sign-In 7.x+
/// - [UnconfiguredAuthGateway]: safe offline Guest-only fallback
/// - [InMemoryAuthGateway]: deterministic test double
abstract class AuthGateway {
  bool get isConfigured;
  bool get isGoogleSignInAvailable;
  AuthUser? get currentUser;
  Stream<AuthUser?> get authStateChanges;

  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  });

  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthResult> signInWithGoogle();

  Future<AuthResult> sendEmailVerification();

  Future<AuthUser?> reloadCurrentUser();

  Future<AuthResult> sendPasswordResetEmail({required String email});

  Future<AuthResult> reauthenticateWithPassword({required String password});

  Future<AuthResult> reauthenticateWithGoogle();

  Future<AuthResult> changePassword({required String newPassword});

  Future<AuthResult> updateAuthDisplayName(String displayName);

  Future<void> signOut();

  Future<AuthResult> deleteCurrentUser();

  void dispose() {}
}

/// Safe fallback used when Firebase configuration is absent or offline init fails.
///
/// Guarantees full offline Guest Mode with zero network calls and zero crashes.
class UnconfiguredAuthGateway implements AuthGateway {
  const UnconfiguredAuthGateway();

  @override
  bool get isConfigured => false;

  @override
  bool get isGoogleSignInAvailable => false;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get authStateChanges => const Stream<AuthUser?>.empty();

  @override
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> signInWithGoogle() async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> sendEmailVerification() async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthUser?> reloadCurrentUser() async => null;

  @override
  Future<AuthResult> sendPasswordResetEmail({required String email}) async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> reauthenticateWithPassword({required String password}) async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> reauthenticateWithGoogle() async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> changePassword({required String newPassword}) async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<AuthResult> updateAuthDisplayName(String displayName) async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthResult> deleteCurrentUser() async =>
      const AuthResult.failure(AuthErrorCode.unconfigured);

  @override
  void dispose() {}
}

/// Deterministic in-memory [AuthGateway] strictly for automated tests.
class InMemoryAuthGateway implements AuthGateway {
  InMemoryAuthGateway({
    this.googleAvailable = true,
    this.failNextWith,
  });

  final bool googleAvailable;
  AuthErrorCode? failNextWith;
  AuthErrorCode? failNextDeleteWith;

  final Map<String, ({String password, AuthUser user})> _users = {};
  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  bool _recentReauth = false;
  int _seq = 0;

  void resetRecentReauth() => _recentReauth = false;

  void seedUser({
    required String uid,
    required String email,
    required String password,
    String displayName = '',
    bool emailVerified = false,
    AuthProviderKind provider = AuthProviderKind.emailPassword,
  }) {
    _users[email.toLowerCase()] = (
      password: password,
      user: AuthUser(
        uid: uid,
        email: email.toLowerCase(),
        displayName: displayName,
        emailVerified: emailVerified,
        provider: provider,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  void markEmailVerified(String email) {
    final key = email.toLowerCase();
    final rec = _users[key];
    if (rec == null) return;
    final updated = rec.user.copyWith(emailVerified: true);
    _users[key] = (password: rec.password, user: updated);
    if (_current?.uid == updated.uid) {
      _current = updated;
      _changes.add(_current);
    }
  }

  AuthErrorCode? _consumeFailure() {
    final err = failNextWith;
    failNextWith = null;
    return err;
  }

  @override
  bool get isConfigured => true;

  @override
  bool get isGoogleSignInAvailable => googleAvailable;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> get authStateChanges => _changes.stream;

  @override
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    final normalized = email.trim().toLowerCase();
    if (!normalized.contains('@') || !normalized.contains('.')) {
      return const AuthResult.failure(AuthErrorCode.invalidEmail);
    }
    if (password.length < 8) {
      return const AuthResult.failure(AuthErrorCode.weakPassword);
    }
    if (_users.containsKey(normalized)) {
      return const AuthResult.failure(AuthErrorCode.emailAlreadyInUse);
    }
    _seq++;
    final user = AuthUser(
      uid: 'mem_uid_$_seq',
      email: normalized,
      displayName: displayName.trim(),
      emailVerified: false,
      provider: AuthProviderKind.emailPassword,
      createdAt: DateTime.now().toUtc(),
    );
    _users[normalized] = (password: password, user: user);
    _current = user;
    _recentReauth = true;
    _changes.add(_current);
    return AuthResult.success(user: user);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    final normalized = email.trim().toLowerCase();
    final rec = _users[normalized];
    if (rec == null || rec.password != password) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    _current = rec.user;
    _recentReauth = true;
    _changes.add(_current);
    return AuthResult.success(user: rec.user);
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    if (!googleAvailable) {
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    }
    const email = 'google.user@example.com';
    final existing = _users[email];
    final user = existing?.user ??
        AuthUser(
          uid: 'mem_google_1',
          email: email,
          displayName: 'CYBERELLE Learner',
          emailVerified: true,
          provider: AuthProviderKind.google,
          createdAt: DateTime.now().toUtc(),
        );
    _users[email] = (password: '', user: user);
    _current = user;
    _recentReauth = true;
    _changes.add(_current);
    return AuthResult.success(user: user);
  }

  @override
  Future<AuthResult> sendEmailVerification() async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    if (_current == null) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    return const AuthResult.success();
  }

  @override
  Future<AuthUser?> reloadCurrentUser() async {
    final u = _current;
    if (u?.email != null) {
      final rec = _users[u!.email!.toLowerCase()];
      if (rec != null) _current = rec.user;
    }
    return _current;
  }

  @override
  Future<AuthResult> sendPasswordResetEmail({required String email}) async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    final normalized = email.trim().toLowerCase();
    if (!normalized.contains('@') || !normalized.contains('.')) {
      return const AuthResult.failure(AuthErrorCode.invalidEmail);
    }
    // Always succeed (non-enumerating behavior).
    return const AuthResult.success();
  }

  @override
  Future<AuthResult> reauthenticateWithPassword({required String password}) async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    final u = _current;
    if (u?.email == null) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    final rec = _users[u!.email!.toLowerCase()];
    if (rec == null || rec.password != password) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    _recentReauth = true;
    return AuthResult.success(user: u);
  }

  @override
  Future<AuthResult> reauthenticateWithGoogle() async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    if (!googleAvailable || _current?.provider != AuthProviderKind.google) {
      return const AuthResult.failure(AuthErrorCode.googleUnavailable);
    }
    _recentReauth = true;
    return AuthResult.success(user: _current);
  }

  @override
  Future<AuthResult> changePassword({required String newPassword}) async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    if (!_recentReauth) {
      return const AuthResult.failure(AuthErrorCode.requiresRecentLogin);
    }
    if (newPassword.length < 8) {
      return const AuthResult.failure(AuthErrorCode.weakPassword);
    }
    final u = _current;
    if (u?.email == null) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    _users[u!.email!.toLowerCase()] = (password: newPassword, user: u);
    return AuthResult.success(user: u);
  }

  @override
  Future<AuthResult> updateAuthDisplayName(String displayName) async {
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    final u = _current;
    if (u == null) {
      return const AuthResult.failure(AuthErrorCode.invalidCredentials);
    }
    final updated = u.copyWith(displayName: displayName.trim());
    if (u.email != null && _users.containsKey(u.email!.toLowerCase())) {
      final rec = _users[u.email!.toLowerCase()]!;
      _users[u.email!.toLowerCase()] = (password: rec.password, user: updated);
    }
    _current = updated;
    _changes.add(_current);
    return AuthResult.success(user: updated);
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _recentReauth = false;
    _changes.add(null);
  }

  @override
  Future<AuthResult> deleteCurrentUser() async {
    final forcedDelete = failNextDeleteWith;
    failNextDeleteWith = null;
    if (forcedDelete != null) return AuthResult.failure(forcedDelete);
    final forced = _consumeFailure();
    if (forced != null) return AuthResult.failure(forced);
    if (!_recentReauth) {
      return const AuthResult.failure(AuthErrorCode.requiresRecentLogin);
    }
    final u = _current;
    if (u?.email != null) {
      _users.remove(u!.email!.toLowerCase());
    }
    _current = null;
    _recentReauth = false;
    _changes.add(null);
    return const AuthResult.success();
  }

  @override
  void dispose() {
    _changes.close();
  }
}
