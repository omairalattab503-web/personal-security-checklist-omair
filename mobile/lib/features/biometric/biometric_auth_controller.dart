import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';

enum BiometricKind { fingerprint, face, strong, none }

enum BiometricAuthState {
  idle,
  scanning,
  success,
  failed,
  lockedOut,
  permanentlyLockedOut,
  unavailable,
  notEnrolled,
}

class BiometricAvailability {
  const BiometricAvailability({
    required this.isSupported,
    required this.canCheck,
    required this.enrolledTypes,
  });

  final bool isSupported;
  final bool canCheck;
  final List<BiometricType> enrolledTypes;

  bool get isReady => isSupported && canCheck && enrolledTypes.isNotEmpty;

  BiometricKind get primaryKind {
    if (!isReady) return BiometricKind.none;
    if (enrolledTypes.contains(BiometricType.face)) return BiometricKind.face;
    if (enrolledTypes.contains(BiometricType.fingerprint)) return BiometricKind.fingerprint;
    if (enrolledTypes.contains(BiometricType.strong)) return BiometricKind.strong;
    return BiometricKind.fingerprint;
  }
}

/// Abstract platform gateway so real `local_auth` is used in production while
/// automated tests can deterministically verify every OS outcome.
abstract class BiometricGateway {
  Future<BiometricAvailability> checkAvailability();
  Future<bool> authenticateBiometricOnly({required String localizedReason});
}

/// Production gateway backed directly by native Android/iOS biometric APIs via `local_auth`.
class LocalAuthBiometricGateway implements BiometricGateway {
  LocalAuthBiometricGateway({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<BiometricAvailability> checkAvailability() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      final enrolled = canCheck ? await _auth.getAvailableBiometrics() : const <BiometricType>[];
      return BiometricAvailability(
        isSupported: supported,
        canCheck: canCheck,
        enrolledTypes: enrolled,
      );
    } on MissingPluginException {
      return const BiometricAvailability(
        isSupported: false,
        canCheck: false,
        enrolledTypes: [],
      );
    } on PlatformException {
      return const BiometricAvailability(
        isSupported: false,
        canCheck: false,
        enrolledTypes: [],
      );
    }
  }

  @override
  Future<bool> authenticateBiometricOnly({required String localizedReason}) {
    return _auth.authenticate(
      localizedReason: localizedReason,
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
        useErrorDialogs: true,
      ),
    );
  }
}

/// Coordinates real native biometric verification for the CYBER GUARDIAN experience.
/// Never simulates a successful verification and never stores biometric data.
class BiometricAuthenticationController extends ChangeNotifier {
  BiometricAuthenticationController({BiometricGateway? gateway})
      : _gateway = gateway ?? LocalAuthBiometricGateway();

  final BiometricGateway _gateway;

  BiometricAuthState _state = BiometricAuthState.idle;
  BiometricKind _kind = BiometricKind.fingerprint;
  bool _checking = false;
  bool _disposed = false;

  BiometricAuthState get state => _state;
  BiometricKind get kind => _kind;
  bool get isChecking => _checking;
  bool get isScanning => _state == BiometricAuthState.scanning;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<BiometricAvailability> checkAvailability() async {
    _checking = true;
    _safeNotify();
    try {
      final availability = await _gateway.checkAvailability();
      if (!availability.isSupported || !availability.canCheck) {
        _kind = BiometricKind.none;
        _state = BiometricAuthState.unavailable;
      } else if (availability.enrolledTypes.isEmpty) {
        _kind = BiometricKind.none;
        _state = BiometricAuthState.notEnrolled;
      } else {
        _kind = availability.primaryKind;
        if (_state == BiometricAuthState.unavailable ||
            _state == BiometricAuthState.notEnrolled) {
          _state = BiometricAuthState.idle;
        }
      }
      return availability;
    } finally {
      _checking = false;
      _safeNotify();
    }
  }

  Future<bool> authenticate({required String reason}) async {
    if (_state == BiometricAuthState.scanning) return false;
    final availability = await checkAvailability();
    if (!availability.isReady) {
      return false;
    }

    _state = BiometricAuthState.scanning;
    _safeNotify();

    try {
      final ok = await _gateway.authenticateBiometricOnly(localizedReason: reason);
      _state = ok ? BiometricAuthState.success : BiometricAuthState.failed;
      _safeNotify();
      return ok;
    } on PlatformException catch (e) {
      _state = switch (e.code) {
        auth_error.lockedOut => BiometricAuthState.lockedOut,
        auth_error.permanentlyLockedOut => BiometricAuthState.permanentlyLockedOut,
        auth_error.notEnrolled || auth_error.passcodeNotSet => BiometricAuthState.notEnrolled,
        auth_error.notAvailable || auth_error.otherOperatingSystem => BiometricAuthState.unavailable,
        _ => BiometricAuthState.failed,
      };
      _safeNotify();
      return false;
    } on MissingPluginException {
      _state = BiometricAuthState.unavailable;
      _safeNotify();
      return false;
    } catch (_) {
      _state = BiometricAuthState.failed;
      _safeNotify();
      return false;
    }
  }

  Future<bool> verifyForFirstTimeActivation({required String reason}) {
    return authenticate(reason: reason);
  }

  void resetToIdle() {
    if (_state == BiometricAuthState.idle) return;
    _state = BiometricAuthState.idle;
    _safeNotify();
  }
}
