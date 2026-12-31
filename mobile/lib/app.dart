import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/nexaryx_theme.dart';
import 'features/shell/app_shell.dart';
import 'state/app_controller.dart';
import 'state/update_controller.dart';

class NexaryxApp extends StatelessWidget {
  const NexaryxApp({
    super.key,
    required this.controller,
    this.updateController,
  });

  final AppController controller;
  final UpdateController? updateController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'NEXARYX',
          debugShowCheckedModeBanner: false,
          locale: controller.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: controller.themeMode,
          theme: NexaryxTheme.build(Brightness.light),
          darkTheme: NexaryxTheme.build(Brightness.dark),
          home: AppShell(
            controller: controller,
            updateController: updateController,
          ),
        );
      },
    );
  }
}
