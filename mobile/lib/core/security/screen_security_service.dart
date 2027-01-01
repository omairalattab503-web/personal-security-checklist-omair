import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Platform bridge controlling Android `FLAG_SECURE` screenshot and recent-apps
/// protection.
///
/// NOTE: On iOS, universal OS-level screenshot blocking is NOT supported by
/// UIKit/AppKit; iOS instead uses a task-switcher privacy blur overlay in
/// `AppDelegate.swift` (`applicationWillResignActive`) plus the Flutter-level
/// `AppSecurityGate` privacy veil.
abstract class ScreenSecurityBridge {
  Future<void> setSecureFlag(bool enabled);
}

class MethodChannelScreenSecurityBridge implements ScreenSecurityBridge {
  static const MethodChannel _channel =
      MethodChannel('com.nexaryx.security/screen_security');

  @override
  Future<void> setSecureFlag(bool enabled) async {
    try {
      await _channel.invokeMethod<void>(
        'setSecureFlag',
        <String, dynamic>{'enabled': enabled},
      );
    } on MissingPluginException {
      // Safe no-op on platforms/tests without the native handler.
    } on PlatformException {
      // Avoid crashing UI if platform refuses window flag updates.
    }
  }
}

/// Test/development bridge recording every `setSecureFlag` transition.
class InMemoryScreenSecurityBridge implements ScreenSecurityBridge {
  bool isSecure = false;
  final List<bool> history = [];

  @override
  Future<void> setSecureFlag(bool enabled) async {
    isSecure = enabled;
    history.add(enabled);
  }
}

/// Reference-counted coordinator ensuring `FLAG_SECURE` remains enabled while
/// ANY sensitive surface or biometric lock requires protection.
class ScreenSecurityController extends ChangeNotifier {
  ScreenSecurityController({ScreenSecurityBridge? bridge})
      : _bridge = bridge ?? MethodChannelScreenSecurityBridge();

  final ScreenSecurityBridge _bridge;
  final Set<String> _activeTokens = <String>{};
  bool _applied = false;

  bool get isSecured => _activeTokens.isNotEmpty;
  Set<String> get activeTokens => Set.unmodifiable(_activeTokens);

  Future<void> acquire(String token) async {
    final added = _activeTokens.add(token);
    if (!added) return;
    await _sync();
  }

  Future<void> release(String token) async {
    final removed = _activeTokens.remove(token);
    if (!removed) return;
    await _sync();
  }

  Future<void> _sync() async {
    final shouldSecure = _activeTokens.isNotEmpty;
    if (shouldSecure == _applied) return;
    _applied = shouldSecure;
    await _bridge.setSecureFlag(shouldSecure);
    notifyListeners();
  }
}

/// Provides the nearest [ScreenSecurityController] down the widget tree.
class ScreenSecurityScope extends StatefulWidget {
  const ScreenSecurityScope({
    super.key,
    required this.token,
    required this.child,
    this.controller,
  });

  final String token;
  final ScreenSecurityController? controller;
  final Widget child;

  static ScreenSecurityController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ScreenSecurityInherited>()
        ?.controller;
  }

  @override
  State<ScreenSecurityScope> createState() => _ScreenSecurityScopeState();
}

class _ScreenSecurityScopeState extends State<ScreenSecurityScope> {
  ScreenSecurityController? _boundController;
  late String _boundToken;

  @override
  void initState() {
    super.initState();
    _boundToken = widget.token;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = widget.controller ?? ScreenSecurityScope.maybeOf(context);
    if (next == _boundController && _boundToken == widget.token) return;
    _boundController?.release(_boundToken);
    _boundController = next;
    _boundToken = widget.token;
    _boundController?.acquire(_boundToken);
  }

  @override
  void didUpdateWidget(covariant ScreenSecurityScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token ||
        oldWidget.controller != widget.controller) {
      final next = widget.controller ?? ScreenSecurityScope.maybeOf(context);
      _boundController?.release(_boundToken);
      _boundController = next;
      _boundToken = widget.token;
      _boundController?.acquire(_boundToken);
    }
  }

  @override
  void dispose() {
    _boundController?.release(_boundToken);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.controller == null) return widget.child;
    return _ScreenSecurityInherited(
      controller: widget.controller!,
      child: widget.child,
    );
  }
}

class _ScreenSecurityInherited extends InheritedWidget {
  const _ScreenSecurityInherited({
    required this.controller,
    required super.child,
  });

  final ScreenSecurityController controller;

  @override
  bool updateShouldNotify(covariant _ScreenSecurityInherited oldWidget) =>
      oldWidget.controller != controller;
}

/// Exposes an existing [ScreenSecurityController] without acquiring a token.
class ScreenSecurityProvider extends StatelessWidget {
  const ScreenSecurityProvider({
    super.key,
    required this.controller,
    required this.child,
  });

  final ScreenSecurityController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _ScreenSecurityInherited(
      controller: controller,
      child: child,
    );
  }
}
