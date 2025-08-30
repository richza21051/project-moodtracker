import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDB {
  static Database? _db;

  static const String tableUsers   = 'users';
  static const String tableGoals   = 'goals';
  static const String tableNotes   = 'notes';
  static const String tableDiary   = 'diary';
  static const String tableSettings= 'user_settings';

  // แนะนำให้ใช้ email 'guest' เป็นผู้ใช้พิเศษสำหรับโหมดผู้เยี่ยมชม
  static const String guestEmail = 'guest';

  // ---------- เปิด/เตรียมฐานข้อมูล ----------
  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'mood_tracker.db');

    _db = await openDatabase(
      path,
      version: 2, // <-- อัปเวอร์ชันเพื่อสร้างตาราง settings
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        // Users
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableUsers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email TEXT UNIQUE,
            password TEXT
          )
        ''');

        // Goals
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableGoals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            detail TEXT,
            is_done INTEGER DEFAULT 0,
            created_at TEXT,
            user_id INTEGER NOT NULL,
            FOREIGN KEY (user_id) REFERENCES $tableUsers(id) ON DELETE CASCADE
          )
        ''');

        // Notes
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableNotes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content TEXT,
            mood INTEGER,
            created_at TEXT,
            user_id INTEGER NOT NULL,
            FOREIGN KEY (user_id) REFERENCES $tableUsers(id) ON DELETE CASCADE
          )
        ''');

        // Diary
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableDiary (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            emoji TEXT,
            title TEXT,
            body TEXT,
            at_time TEXT,
            user_id INTEGER NOT NULL,
            FOREIGN KEY (user_id) REFERENCES $tableUsers(id) ON DELETE CASCADE
          )
        ''');

        // User Settings (key–value ต่อ user)
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableSettings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            setting_key TEXT NOT NULL,
            setting_value TEXT,
            UNIQUE(user_id, setting_key),
            FOREIGN KEY (user_id) REFERENCES $tableUsers(id) ON DELETE CASCADE
          )
        ''');

        // index ช่วย query เร็วขึ้น
        await db.execute('CREATE INDEX IF NOT EXISTS idx_goals_user ON $tableGoals(user_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_notes_user ON $tableNotes(user_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_diary_user ON $tableDiary(user_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_settings_user ON $tableSettings(user_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_settings_key ON $tableSettings(setting_key)');

        // สร้าง guest user ถ้ายังไม่มี
        await _ensureGuestUser(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // อัปเกรดจาก v1 -> v2: เพิ่มตาราง settings + indexes + guest
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS $tableSettings (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER NOT NULL,
              setting_key TEXT NOT NULL,
              setting_value TEXT,
              UNIQUE(user_id, setting_key),
              FOREIGN KEY (user_id) REFERENCES $tableUsers(id) ON DELETE CASCADE
            )
          ''');
          await db.execute('CREATE INDEX IF NOT EXISTS idx_settings_user ON $tableSettings(user_id)');
          await db.execute('CREATE INDEX IF NOT EXISTS idx_settings_key ON $tableSettings(setting_key)');
          await _ensureGuestUser(db);
        }
      },
    );
    return _db!;
  }

  // ---------- Helper: สร้าง guest ถ้ายังไม่มี ----------
  static Future<void> _ensureGuestUser(Database db) async {
    final res = await db.query(
      tableUsers,
      where: 'email = ?',
      whereArgs: [guestEmail],
      limit: 1,
    );
    if (res.isEmpty) {
      await db.insert(tableUsers, {
        'email': guestEmail,
        'password': null, // หรือให้ว่างไว้
      });
    }
  }

  // ---------- ผู้ใช้ ----------
  /// สมัครสมาชิก local
  static Future<int> register(String email, String password) async {
    final db = await database;
    return await db.insert(
      tableUsers,
      {'email': email.trim().toLowerCase(), 'password': password},
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// ล็อกอิน local (คืนค่า user record ถ้าถูกต้อง)
  static Future<Map<String, dynamic>?> login(String email, String password) async {
    final db = await database;
    final res = await db.query(
      tableUsers,
      where: 'email = ? AND password = ?',
      whereArgs: [email.trim().toLowerCase(), password],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return res.first;
  }

  /// คืนค่า user_id จาก email
  static Future<int?> getUserIdByEmail(String email) async {
    final db = await database;
    final res = await db.query(
      tableUsers,
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return res.first['id'] as int;
  }

  /// คืนค่า user_id ของ guest
  static Future<int> getGuestUserId() async {
    final db = await database;
    final res = await db.query(
      tableUsers,
      where: 'email = ?',
      whereArgs: [guestEmail],
      limit: 1,
    );
    if (res.isEmpty) {
      // ป้องกันกรณีฐานเก่ามาก ๆ
      await _ensureGuestUser(db);
      return (await getGuestUserId());
    }
    return res.first['id'] as int;
  }

  // ---------- Goals ----------
  static Future<void> insertGoal(int userId, String title, String detail) async {
    final db = await database;
    await db.insert(tableGoals, {
      'title': title,
      'detail': detail,
      'created_at': DateTime.now().toIso8601String(),
      'user_id': userId,
    });
  }

  static Future<List<Map<String, dynamic>>> getGoals(int userId) async {
    final db = await database;
    return await db.query(
      tableGoals,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  static Future<int> setGoalDone(int goalId, {required bool done}) async {
    final db = await database;
    return await db.update(
      tableGoals,
      {'is_done': done ? 1 : 0},
      where: 'id = ?',
      whereArgs: [goalId],
    );
  }

  static Future<int> deleteGoal(int goalId) async {
    final db = await database;
    return await db.delete(tableGoals, where: 'id = ?', whereArgs: [goalId]);
  }

  // ---------- Notes ----------
  static Future<void> insertNote(int userId, String content, int mood) async {
    final db = await database;
    await db.insert(tableNotes, {
      'content': content,
      'mood': mood,
      'created_at': DateTime.now().toIso8601String(),
      'user_id': userId,
    });
  }

  static Future<List<Map<String, dynamic>>> getNotes(int userId) async {
    final db = await database;
    return await db.query(
      tableNotes,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  static Future<int> deleteNote(int noteId) async {
    final db = await database;
    return await db.delete(tableNotes, where: 'id = ?', whereArgs: [noteId]);
  }

  // ---------- Diary ----------
  static Future<void> insertDiary(int userId, String emoji, String title, String body) async {
    final db = await database;
    await db.insert(tableDiary, {
      'emoji': emoji,
      'title': title,
      'body': body,
      'at_time': DateTime.now().toIso8601String(),
      'user_id': userId,
    });
  }

  static Future<List<Map<String, dynamic>>> getDiaries(int userId) async {
    final db = await database;
    return await db.query(
      tableDiary,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'at_time DESC',
    );
  }

  static Future<int> deleteDiary(int diaryId) async {
    final db = await database;
    return await db.delete(tableDiary, where: 'id = ?', whereArgs: [diaryId]);
  }

  // ---------- User Settings (ต่ออีเมล/ต่อ user) ----------
  /// บันทึก/อัปเดตค่า setting (string) ต่อผู้ใช้ เช่น
  /// setSetting(userId, 'profile_nickname', 'gram')
  static Future<void> setSetting(int userId, String key, String value) async {
    final db = await database;
    await db.insert(
      tableSettings,
      {
        'user_id': userId,
        'setting_key': key,
        'setting_value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace, // UNIQUE(user_id,key) → upsert
    );
  }

  /// อ่านค่า setting (string) ต่อผู้ใช้
  static Future<String?> getSetting(int userId, String key) async {
    final db = await database;
    final res = await db.query(
      tableSettings,
      where: 'user_id = ? AND setting_key = ?',
      whereArgs: [userId, key],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return res.first['setting_value'] as String?;
  }

  /// ลบ setting รายการเดียว
  static Future<int> removeSetting(int userId, String key) async {
    final db = await database;
    return await db.delete(
      tableSettings,
      where: 'user_id = ? AND setting_key = ?',
      whereArgs: [userId, key],
    );
  }

  /// อ่าน settings ทั้งหมดของ user (คืนเป็น Map<String,String?>)
  static Future<Map<String, String?>> getAllSettings(int userId) async {
    final db = await database;
    final res = await db.query(
      tableSettings,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    final out = <String, String?>{};
    for (final row in res) {
      out[row['setting_key'] as String] = row['setting_value'] as String?;
    }
    return out;
  }
}
