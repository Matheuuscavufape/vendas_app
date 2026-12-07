import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _themeKey = 'isDarkMode';

  final SharedPreferences _preferences;

  SettingsService(this._preferences);

  bool get isDarkMode => _preferences.getBool(_themeKey) ?? false;

  Future<void> saveDarkMode(bool value) async {
    final saved = await _preferences.setBool(_themeKey, value);
    if (!saved) {
      throw StateError('Não foi possível salvar a preferência de tema.');
    }
  }
}
