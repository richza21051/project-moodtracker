// lib/user_store.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'local_db.dart'; // ใช้ LocalDB.database ที่มีอยู่เดิม

/// ─────────────────────────────────────────────────────────
/// 1) UserStore: จัดการ "ผู้ใช้ปัจจุบัน" (email หรือ guest_user) ด้วย SharedPreferences
/// ─────────────────────────────────────────────────────────
class UserStore {
  static const _kCurrentUserKey = 'current_user_key';
  static const guestKey = 'guest_user';

  UserStore._();
  static final UserStore instance = UserStore._();

  /// ตั้งผู้ใช้ (หลังล็อกอินสำเร็จ)
  Future<void> setLoggedInEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurrentUserKey, email.trim().toLowerCase());
  }

  /// ตั้งเป็น Guest
  Future<void> setGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurrentUserKey, guestKey);
  }

  /// อ่านตัวระบุผู้ใช้ปัจจุบัน (email ปกติหรือ 'guest_user')
  Future<String> getCurrentUserKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kCurrentUserKey) ?? guestKey;
  }

  Future<bool> isGuest() async {
    return (await getCurrentUserKey()) == guestKey;
  }
}

/// ─────────────────────────────────────────────────────────
/// 2) SettingsDB: เก็บ "การตั้งค่าต่อผู้ใช้" ลง SQLite (ตาราง user_settings)
///    - ไม่ต้องแก้ local_db.dart: เราสร้างตารางเองตอนใช้งานครั้งแรก
///    - ผูกด้วย user_key (email ที่ normalize แล้ว หรือ 'guest_user')
///    - ฟิลด์: theme_mode, pin_hash, nickname, avatar_path, updated_at
/// ─────────────────────────────────────────────────────────
class SettingsDB {
  static const _table = 'user_settings';

  /// เรียกก่อนทุกครั้งที่ต้องการใช้งาน เพื่อแน่ใจว่ามีตาราง
  static Future<void> _ensureTable() async {
    final db = await LocalDB.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_table (
        user_key   TEXT PRIMARY KEY,
        theme_mode TEXT,           -- 'light' | 'dark' | 'system'
        pin_hash   TEXT,
        nickname   TEXT,
        avatar_path TEXT,
        updated_at TEXT
      )
    ''');
  }

  /// อ่านการตั้งค่า (ทั้งก้อน) ของ user_key ปัจจุบัน
  static Future<Map<String, dynamic>> getAll() async {
    await _ensureTable();
    final db = await LocalDB.database;
    final key = await UserStore.instance.getCurrentUserKey();
    final res = await db.query(_table, where: 'user_key = ?', whereArgs: [key], limit: 1);
    if (res.isEmpty) {
      return {
        'user_key': key,
        'theme_mode': 'system',
        'pin_hash': null,
        'nickname': null,
        'avatar_path': null,
        'updated_at': null,
      };
    }
    return res.first;
  }

  /// upsert แบบทั่วไป (ส่ง map เฉพาะฟิลด์ที่จะอัปเดต)
  static Future<void> _upsertPartial(Map<String, Object?> patch) async {
    await _ensureTable();
    final db = await LocalDB.database;
    final key = await UserStore.instance.getCurrentUserKey();
    final now = DateTime.now().toIso8601String();

    final exist = await db.query(_table, where: 'user_key=?', whereArgs: [key], limit: 1);
    final payload = <String, Object?>{
      'user_key': key,
      'updated_at': now,
      ...patch,
    };

    if (exist.isEmpty) {
      await db.insert(_table, payload);
    } else {
      await db.update(_table, payload, where: 'user_key=?', whereArgs: [key]);
    }
  }

  // ───────────── Theme ─────────────
  static Future<String> getTheme() async {
    final all = await getAll();
    return (all['theme_mode'] as String?) ?? 'system';
  }

  static Future<void> setTheme(String mode) async {
    // ค่าที่รองรับ: 'light'|'dark'|'system'
    await _upsertPartial({'theme_mode': mode});
  }

  // ───────────── PIN ─────────────
  static String _hash(String s) =>
      s.codeUnits.fold<int>(0, (a, b) => (a + b) & 0x7fffffff).toString();
  // โปรดเปลี่ยนเป็น SHA-256 ในงานจริง

  static Future<bool> hasPin() async {
    final all = await getAll();
    return (all['pin_hash'] as String?) != null;
  }

  static Future<void> setPin(String pin) async {
    await _upsertPartial({'pin_hash': _hash(pin)});
  }

  static Future<bool> verifyPin(String pin) async {
    final all = await getAll();
    final saved = all['pin_hash'] as String?;
    return saved != null && saved == _hash(pin);
  }

  static Future<void> clearPin() async {
    await _upsertPartial({'pin_hash': null});
  }

  // ───────────── Nickname ─────────────
  static Future<String?> getNickname() async {
    final all = await getAll();
    return all['nickname'] as String?;
  }

  static Future<void> setNickname(String name) async {
    await _upsertPartial({'nickname': name.trim()});
  }

  // ───────────── Avatar ─────────────
  static Future<String?> getAvatarPath() async {
    final all = await getAll();
    return all['avatar_path'] as String?;
  }

  static Future<void> setAvatarPath(String path) async {
    await _upsertPartial({'avatar_path': path});
  }

  static Future<void> clearAvatar() async {
    await _upsertPartial({'avatar_path': null});
  }

  /// (ทางเลือก) ย้ายข้อมูลเดิมที่เคยเก็บใน SharedPreferences (คีย์แบบเดิม) → SQLite
  /// เรียกสักครั้งตอนเปิดแอปหลังออกเวอร์ชันนี้
  static Future<void> migrateFromPrefsIfAny() async {
    final prefs = await SharedPreferences.getInstance();
    final key = await UserStore.instance.getCurrentUserKey();

    String _suffix(String base) => '${base}_$key';
    final theme = prefs.getString(_suffix('theme_mode'));
    final pin = prefs.getString(_suffix('user_pin_hash'));
    final hasPin = prefs.getBool(_suffix('has_pin')) ?? (pin != null);
    final nick = prefs.getString(_suffix('nickname'));
    final avatar = prefs.getString(_suffix('avatar_path'));

    final patch = <String, Object?>{};
    if (theme != null) patch['theme_mode'] = theme;
    if (hasPin && pin != null) patch['pin_hash'] = pin; // เป็นแฮชเดิมอยู่แล้ว
    if (nick != null) patch['nickname'] = nick;
    if (avatar != null) patch['avatar_path'] = avatar;

    if (patch.isNotEmpty) {
      await _upsertPartial(patch);
      // จะลบคีย์เดิมใน prefs ทิ้งหรือไม่ ขึ้นกับนโยบายคุณ
      // ถ้าจะลบ:
      // await prefs.remove(_suffix('theme_mode'));
      // await prefs.remove(_suffix('user_pin_hash'));
      // await prefs.remove(_suffix('has_pin'));
      // await prefs.remove(_suffix('nickname'));
      // await prefs.remove(_suffix('avatar_path'));
    }
  }
}
