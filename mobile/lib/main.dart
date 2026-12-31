import 'package:flutter/material.dart';

import 'app.dart';
import 'data/models/bundle_models.dart';
import 'data/repositories/content_repository.dart';
import 'data/repositories/progress_repository.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final contentRepo = ContentRepository();
  final progressRepo = ProgressRepository();

  final NexaryxBundle bundle = await contentRepo.loadBundle();
  final ProgressSnapshot initialState = await progressRepo.load();

  final controller = AppController(
    bundle: bundle,
    repository: progressRepo,
    initialState: initialState,
  );

  runApp(NexaryxApp(controller: controller));
}
