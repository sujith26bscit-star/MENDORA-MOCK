import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, AppConstants.databaseName);

    return openDatabase(
      fullPath,
      version: AppConstants.databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE active_repairs (
            guide_id TEXT PRIMARY KEY,
            completed_steps_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE completed_works (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            guide_id TEXT,
            title TEXT NOT NULL,
            category_id TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            estimated_savings REAL NOT NULL,
            completed_at TEXT NOT NULL,
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');

        await db.execute('''
          CREATE TABLE bookmarks (
            guide_id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE preferences (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await _createCommentsTable(db);
        await _createNotificationsTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createCommentsTable(db);
        }
        if (oldVersion < 3) {
          await _createNotificationsTable(db);
        }
      },
    );
  }

  Future<void> _createNotificationsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_notifications (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'system',
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createCommentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS repair_comments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        target_type TEXT NOT NULL,
        target_id TEXT NOT NULL,
        target_title TEXT NOT NULL DEFAULT '',
        author_name TEXT NOT NULL,
        body TEXT NOT NULL,
        rating INTEGER NOT NULL DEFAULT 5,
        helpful_count INTEGER NOT NULL DEFAULT 0,
        is_helpful_by_me INTEGER NOT NULL DEFAULT 0,
        is_mine INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
