import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  // Initialize database
  static Future<Database> initDb() async {
    if (_db != null) return _db!;
    String path = join(await getDatabasesPath(), 'user_data.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE user(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT,
            dob TEXT
          )
        ''');
      },
    );
    return _db!;
  }

  // Save user
  static Future<void> saveUser(String username, String dob) async {
    final db = await initDb();
    await db.insert(
      'user',
      {'username': username, 'dob': dob},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Get user (optional, if you want to retrieve later)
  static Future<Map<String, dynamic>?> getUser() async {
    final db = await initDb();
    final result = await db.query('user', limit: 1);
    if (result.isNotEmpty) return result.first;
    return null;
  }
}