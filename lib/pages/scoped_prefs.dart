import 'package:shared_preferences/shared_preferences.dart';
import 'user_store.dart';

/// ใช้แทน SharedPreferences ตรง ๆ เพื่อทำ key แยกตามผู้ใช้
class ScopedPrefs {
  ScopedPrefs._();
  static final ScopedPrefs instance = ScopedPrefs._();

  Future<String> _k() => UserStore.instance.getCurrentUserKey();

  String _wrap(String base, String userKey) => '${base}_$userKey';

  Future<void> setString(String baseKey, String value) async {
    final p = await SharedPreferences.getInstance();
    final k = await _k();
    await p.setString(_wrap(baseKey, k), value);
  }

  Future<void> setStringList(String baseKey, List<String> value) async {
    final p = await SharedPreferences.getInstance();
    final k = await _k();
    await p.setStringList(_wrap(baseKey, k), value);
  }

  Future<String?> getString(String baseKey) async {
    final p = await SharedPreferences.getInstance();
    final k = await _k();
    return p.getString(_wrap(baseKey, k));
  }

  Future<List<String>> getStringList(String baseKey) async {
    final p = await SharedPreferences.getInstance();
    final k = await _k();
    return p.getStringList(_wrap(baseKey, k)) ?? <String>[];
  }

  Future<void> remove(String baseKey) async {
    final p = await SharedPreferences.getInstance();
    final k = await _k();
    await p.remove(_wrap(baseKey, k));
  }
}
