import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/auth_service.dart';
import 'data/cloud_sync_service.dart';
import 'data/local_store.dart';
import 'data/reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStore.init();
  await AuthService.init();
  CloudSyncService.init();
  await ReminderService.init();
  runApp(const CoreUpApp());
}
