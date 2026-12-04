import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Имя устройства для «Активных сеансов» (`device_name` при входе),
/// полностью совместимое с `app_business` и бэкендом Sabt.
class DeviceNameService {
  const DeviceNameService({this._fixedName});

  static const maxLength = 100;

  final String? _fixedName;

  static String? format({
    required TargetPlatform platform,
    required String model,
    String manufacturer = '',
  }) {
    final suffix = switch (platform) {
      TargetPlatform.iOS => ' (iOS)',
      TargetPlatform.android => ' (Android)',
      _ => null,
    };
    if (suffix == null) return null;

    var name = model.trim();
    final maker = manufacturer.trim();
    if (maker.isNotEmpty &&
        !name.toLowerCase().startsWith(maker.toLowerCase())) {
      final brand = maker[0].toUpperCase() + maker.substring(1);
      name = name.isEmpty ? brand : '$brand $name';
    }
    if (name.isEmpty) {
      name = platform == TargetPlatform.iOS ? 'iPhone' : 'Смартфон';
    }
    final room = maxLength - suffix.length;
    if (name.length > room) name = name.substring(0, room).trimRight();
    return '$name$suffix';
  }

  Future<String?> resolve() async {
    if (_fixedName != null) return _fixedName;
    try {
      final info = DeviceInfoPlugin();
      switch (defaultTargetPlatform) {
        case TargetPlatform.iOS:
          final ios = await info.iosInfo.timeout(const Duration(seconds: 2));
          return format(
            platform: TargetPlatform.iOS,
            model: ios.modelName.isNotEmpty ? ios.modelName : ios.model,
          );
        case TargetPlatform.android:
          final android = await info.androidInfo.timeout(
            const Duration(seconds: 2),
          );
          return format(
            platform: TargetPlatform.android,
            model: android.model,
            manufacturer: android.manufacturer,
          );
        default:
          return null;
      }
    } catch (_) {
      return format(platform: defaultTargetPlatform, model: '');
    }
  }
}
