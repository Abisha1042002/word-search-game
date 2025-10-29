import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'levels.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE completed_levels(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category TEXT,
          level INTEGER,
          completed INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE coins (
            id INTEGER PRIMARY KEY,
            amount INTEGER
          )
        ''');
        await db.insert('coins', {'id': 1, 'amount': 0});
      },
    );
  }

  Future<void> markLevelCompleted(String category, int level) async {
    final db = await database;

    // Check if the level already exists
    final existing = await db.query(
      'completed_levels',
      where: 'category = ? AND level = ?',
      whereArgs: [category, level],
    );

    if (existing.isEmpty) {
      // Only insert if not already completed
      await db.insert(
        'completed_levels',
        {'category': category, 'level': level, 'completed': 1},
      );
      await addCoins(5);
    }
  }


  Future<List<int>> getCompletedLevels(String category) async {
    final db = await database;
    final result = await db.query(
      'completed_levels',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'level ASC',
    );
    return result.map((e) => e['level'] as int).toList();
  }

  Future<void> addCoins(int amount) async {
    final db = await database;
    await db.rawUpdate(
        'UPDATE coins SET amount = amount + ? WHERE id = 1', [amount]);
  }

  Future<int> getCoins() async {
    final db = await database;
    final result =
    await db.rawQuery('SELECT amount FROM coins WHERE id = 1 LIMIT 1');
    return result.isNotEmpty ? result.first['amount'] as int : 0;
  }
}

