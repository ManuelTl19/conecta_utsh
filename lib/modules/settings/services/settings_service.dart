import 'package:conecta_utsh/helpers/providers/providers.dart';
import 'package:conecta_utsh/helpers/push_service.dart';

class SettingsService {
  const SettingsService();

  static const _defaults = <String, bool>{'push_notifications': true};

  Future<Map<String, bool>> loadToggleValues() async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    return {
      for (final entry in _defaults.entries)
        entry.key: prefs.getBool('settings_${entry.key}') ?? entry.value,
    };
  }

  Future<void> saveToggleValue(String id, bool value) async {
    if (!_defaults.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'La opción no es persistible.');
    }
    if (id == 'push_notifications') {
      await PushService.setNotificationsEnabled(value);
      return;
    }

    final saved = await prefs.setBool('settings_$id', value);
    if (!saved) {
      throw StateError('No se pudo guardar la preferencia "$id".');
    }
  }
}
