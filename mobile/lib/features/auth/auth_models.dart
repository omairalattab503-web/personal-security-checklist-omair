/// Privacy-first authentication domain models for CYBERELLE (Phase 02).
///
/// Architectural guarantees:
/// - **Zero gender fields** (`gender`, `sex`, `pronouns` are prohibited).
/// - **Zero birth-date / birth-year storage** (eligibility checked in RAM only).
/// - **Zero Tier 1 secrets** (API keys, BASIRAH history, Cyber SOS, contacts).
/// - Completely independent from local `BiometricAuthenticationController`.
library;

enum AuthSessionStatus {
  /// Default offline-first local mode. No Firebase Anonymous Auth account created.
  guest,

  /// Signed in with Firebase Auth, email verification still pending.
  signedInUnverified,

  /// Signed in with Firebase Auth and verified (or federated Google provider).
  signedInVerified,
}

enum AuthProviderKind {
  guest,
  emailPassword,
  google,
}

/// Safe, non-enumerating error codes mapped to bilingual AR/EN copy in `AppStrings`.
enum AuthErrorCode {
  none,
  unconfigured,
  offline,
  invalidCredentials,
  invalidEmail,
  weakPassword,
  emailAlreadyInUse,
  tooManyRequests,
  requiresRecentLogin,
  userDisabled,
  operationNotAllowed,
  accountExistsWithDifferentCredential,
  googleCancelled,
  googleUnavailable,
  ageIneligible,
  unknown,
}

/// Immutable authenticated user identity snapshot.
///
/// Deliberately omits `gender`, `birthDate`, `birthYear`, `role`, and `isAdmin`.
class AuthUser {
  const AuthUser({
    required this.uid,
    this.email,
    this.displayName = '',
    this.emailVerified = false,
    this.provider = AuthProviderKind.emailPassword,
    this.createdAt,
  });

  final String uid;
  final String? email;
  final String displayName;
  final bool emailVerified;
  final AuthProviderKind provider;
  final DateTime? createdAt;

  AuthUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    bool? emailVerified,
    AuthProviderKind? provider,
    DateTime? createdAt,
  }) {
    return AuthUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      emailVerified: emailVerified ?? this.emailVerified,
      provider: provider ?? this.provider,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Outcome returned by [AuthGateway] operations without leaking raw exceptions.
class AuthResult {
  const AuthResult.success({this.user})
      : ok = true,
        errorCode = AuthErrorCode.none;

  const AuthResult.failure(this.errorCode)
      : ok = false,
        user = null;

  final bool ok;
  final AuthUser? user;
  final AuthErrorCode errorCode;
}
