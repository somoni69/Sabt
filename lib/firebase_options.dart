import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Конфигурация Firebase для приложения Sabt (`tj.sabt.app`, проект `sabt-2054c`).
///
/// Значения получены из `firebase apps:sdkconfig` для зарегистрированных
/// Android и iOS приложений `Sabt`. Существующие приложения `Sabt Business`
/// не затронуты.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions не настроены для Web в sabt_lite.',
      );
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError(
        'DefaultFirebaseOptions не поддерживаются на $defaultTargetPlatform.',
      ),
    };
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBoSco837kl3Ug2TkmYxR9r9z0fP8aVrp4',
    appId: '1:821586090355:android:4ca8436bbd0be0ff304d06',
    messagingSenderId: '821586090355',
    projectId: 'sabt-2054c',
    storageBucket: 'sabt-2054c.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD0hrO2DiaBMrsyP3FSCSBieZcfIxGqYB0',
    appId: '1:821586090355:ios:384c686b69a8f758304d06',
    messagingSenderId: '821586090355',
    projectId: 'sabt-2054c',
    storageBucket: 'sabt-2054c.firebasestorage.app',
    iosBundleId: 'tj.sabt.app',
  );
}
