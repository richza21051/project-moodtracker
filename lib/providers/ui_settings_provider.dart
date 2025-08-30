import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kIsGuest   = 'isGuest';
const _kUserEmail = 'user_email';

String _scopedKey(String base, String identity) => '${base}_${identity.toLowerCase()}';

Future<String> _currentIdentity() async {
  final prefs = await SharedPreferences.getInstance();
  final isGuest = prefs.getBool(_kIsGuest) ?? true;
  final email   = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : (email ?? 'guest');
}

class UiSettingsProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Color _bottomBarColor = Colors.lightBlueAccent.shade100;
  Color get bottomBarColor => _bottomBarColor;
  Color get onBottomBarColor =>
      _bottomBarColor.computeLuminance() > 0.5 ? Colors.black : Colors.white;

  // โหลดค่าของ “ตัวตนปัจจุบัน”
  Future<void> reloadFromStorage() async {
    final id    = await _currentIdentity();
    final prefs = await SharedPreferences.getInstance();

    final themeStr = prefs.getString(_scopedKey('theme_mode', id));
    _themeMode = switch (themeStr) {
      'light'  => ThemeMode.light,
      'dark'   => ThemeMode.dark,
      'system' => ThemeMode.system,
      _        => ThemeMode.system,
    };

    final colorInt = prefs.getInt(_scopedKey('bottom_bar_color', id));
    if (colorInt != null) _bottomBarColor = Color(colorInt);

    notifyListeners();
  }

  // บันทึกแบบ per-identity
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final id    = await _currentIdentity();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scopedKey('theme_mode', id), _encodeTheme(mode));
  }

  Future<void> setBottomBarColor(Color c) async {
    _bottomBarColor = c;
    notifyListeners();
    final id    = await _currentIdentity();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_scopedKey('bottom_bar_color', id), c.value);
  }

  String _encodeTheme(ThemeMode m) {
    switch (m) {
      case ThemeMode.light: return 'light';
      case ThemeMode.dark:  return 'dark';
      case ThemeMode.system:
      default: return 'system';
    }
  }
}
