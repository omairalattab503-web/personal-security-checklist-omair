import 'package:flutter/widgets.dart';

import 'dynamic_posts_controller.dart';

/// Top-level `InheritedWidget` making [DynamicPostsController] available across
/// pushed routes (`AppShell`, `HomeScreen`, `LearningHubScreen`,
/// `ArticlesScreen`, `StoriesScreen`) without constructor churn in `SplashScreen`,
/// `OnboardingScreen`, or `CyberGuardianScreen`.
class DynamicPostsScope extends InheritedWidget {
  const DynamicPostsScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final DynamicPostsController controller;

  static DynamicPostsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<DynamicPostsScope>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(covariant DynamicPostsScope oldWidget) =>
      oldWidget.controller != controller;
}
