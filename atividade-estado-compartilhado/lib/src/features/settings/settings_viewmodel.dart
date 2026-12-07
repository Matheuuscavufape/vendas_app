import 'package:flutter/foundation.dart';
import 'package:vendas_app/src/services/settings_service.dart';

class SettingsViewModel extends ChangeNotifier {
  final SettingsService _settingsService;
  bool _isDarkMode;

  SettingsViewModel(this._settingsService) : _isDarkMode = _settingsService.isDarkMode;

  bool get isDarkMode => _isDarkMode;

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode != value) {
      _isDarkMode = value;
      notifyListeners();
    }
    await _settingsService.saveDarkMode(value);
  }
}
