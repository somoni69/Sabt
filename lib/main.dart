import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/sabt_app.dart';
import 'package:sabt/core/config/api_config.dart';
import 'package:sabt/core/notifications/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
  );
  await initializeSabtFirebase();
  runApp(const SabtApp());
  unawaited(
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
        .catchError((_) {}),
  );
  unawaited(ApiConfig.load());
}
