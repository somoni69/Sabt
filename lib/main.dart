import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/app/sabt_lite_app.dart';
import 'package:sabt_lite/core/config/api_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await ApiConfig.load();
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
  );
  runApp(const SabtLiteApp());
}
