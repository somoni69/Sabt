import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sabt/core/storage/welcome_storage.dart';

/// Тесты формы входа начинаются с повторного запуска без активной сессии.
Future<void> mockReturningGuest() async {
  FlutterSecureStorage.setMockInitialValues({});
  await WelcomeStorage.markSeen();
}
