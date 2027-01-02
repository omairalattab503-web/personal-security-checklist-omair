import 'package:flutter/widgets.dart';

import 'notification_controller.dart';

/// Exposes [NotificationController] below `MaterialApp.builder` so notification
/// updates never trigger unnecessary `MaterialApp` rebuilds.
class NotificationScope extends InheritedWidget {
  const NotificationScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final NotificationController controller;

  static NotificationController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<NotificationScope>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(covariant NotificationScope oldWidget) =>
      oldWidget.controller != controller;
}
