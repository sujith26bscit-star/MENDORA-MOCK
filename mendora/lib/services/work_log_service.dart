import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/active_repair.dart';
import '../models/completed_work.dart';

abstract class WorkLogService {
  Future<List<ActiveRepair>> fetchActiveRepairs();
  Future<void> saveActiveRepair(ActiveRepair repair);
  Future<void> deleteActiveRepair(String guideId);

  Future<List<CompletedWork>> fetchCompletedWorks();
  Future<CompletedWork> insertCompletedWork(CompletedWork work);
  Future<void> deleteCompletedWork(int id);

  Future<Set<String>> fetchBookmarks();
  Future<void> setBookmarked(String guideId, bool bookmarked);

  Future<Set<String>> fetchFocusTopics();
  Future<void> saveFocusTopics(Set<String> topicIds);

  Future<String?> fetchPreference(String key);
  Future<void> savePreference(String key, String value);

  Future<void> clearWorkHistory();
}

class SqliteWorkLogService implements WorkLogService {
  SqliteWorkLogService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  static const String _focusTopicsKey = 'focus_topics';

  final AppDatabase _database;

  @override
  Future<List<ActiveRepair>> fetchActiveRepairs() async {
    final db = await _database.database;
    final rows = await db.query(
      'active_repairs',
      orderBy: 'updated_at DESC',
    );
    return rows.map(ActiveRepair.fromMap).toList();
  }

  @override
  Future<void> saveActiveRepair(ActiveRepair repair) async {
    final db = await _database.database;
    await db.insert(
      'active_repairs',
      repair.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteActiveRepair(String guideId) async {
    final db = await _database.database;
    await db.delete(
      'active_repairs',
      where: 'guide_id = ?',
      whereArgs: [guideId],
    );
  }

  @override
  Future<List<CompletedWork>> fetchCompletedWorks() async {
    final db = await _database.database;
    final rows = await db.query(
      'completed_works',
      orderBy: 'completed_at DESC, id DESC',
    );
    return rows.map(CompletedWork.fromMap).toList();
  }

  @override
  Future<CompletedWork> insertCompletedWork(CompletedWork work) async {
    final db = await _database.database;
    final insertedId = await db.insert('completed_works', work.toMap());
    return work.copyWith(id: insertedId);
  }

  @override
  Future<void> deleteCompletedWork(int id) async {
    final db = await _database.database;
    await db.delete(
      'completed_works',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<Set<String>> fetchBookmarks() async {
    final db = await _database.database;
    final rows = await db.query('bookmarks', columns: ['guide_id']);
    return rows.map((row) => row['guide_id'] as String).toSet();
  }

  @override
  Future<void> setBookmarked(String guideId, bool bookmarked) async {
    final db = await _database.database;
    if (bookmarked) {
      await db.insert(
        'bookmarks',
        {
          'guide_id': guideId,
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.delete(
        'bookmarks',
        where: 'guide_id = ?',
        whereArgs: [guideId],
      );
    }
  }

  @override
  Future<Set<String>> fetchFocusTopics() async {
    final raw = await fetchPreference(_focusTopicsKey);
    if (raw == null || raw.isEmpty) {
      return <String>{};
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((item) => item as String).toSet();
  }

  @override
  Future<void> saveFocusTopics(Set<String> topicIds) async {
    final sorted = topicIds.toList()..sort();
    await savePreference(_focusTopicsKey, jsonEncode(sorted));
  }

  @override
  Future<String?> fetchPreference(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      'preferences',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  @override
  Future<void> savePreference(String key, String value) async {
    final db = await _database.database;
    await db.insert(
      'preferences',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> clearWorkHistory() async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete('active_repairs');
      await txn.delete('completed_works');
    });
  }
}

class InMemoryWorkLogService implements WorkLogService {
  final Map<String, ActiveRepair> _active = {};
  final List<CompletedWork> _completed = [];
  final Set<String> _bookmarks = {};
  final Set<String> _focusTopics = {};
  final Map<String, String> _preferences = {};
  int _nextId = 1;

  @override
  Future<List<ActiveRepair>> fetchActiveRepairs() async {
    final list = _active.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<void> saveActiveRepair(ActiveRepair repair) async {
    _active[repair.guideId] = repair;
  }

  @override
  Future<void> deleteActiveRepair(String guideId) async {
    _active.remove(guideId);
  }

  @override
  Future<List<CompletedWork>> fetchCompletedWorks() async {
    final list = List<CompletedWork>.from(_completed)
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return list;
  }

  @override
  Future<CompletedWork> insertCompletedWork(CompletedWork work) async {
    final saved = work.copyWith(id: _nextId++);
    _completed.add(saved);
    return saved;
  }

  @override
  Future<void> deleteCompletedWork(int id) async {
    _completed.removeWhere((item) => item.id == id);
  }

  @override
  Future<Set<String>> fetchBookmarks() async => Set<String>.from(_bookmarks);

  @override
  Future<void> setBookmarked(String guideId, bool bookmarked) async {
    if (bookmarked) {
      _bookmarks.add(guideId);
    } else {
      _bookmarks.remove(guideId);
    }
  }

  @override
  Future<Set<String>> fetchFocusTopics() async =>
      Set<String>.from(_focusTopics);

  @override
  Future<void> saveFocusTopics(Set<String> topicIds) async {
    _focusTopics
      ..clear()
      ..addAll(topicIds);
  }

  @override
  Future<String?> fetchPreference(String key) async => _preferences[key];

  @override
  Future<void> savePreference(String key, String value) async {
    _preferences[key] = value;
  }

  @override
  Future<void> clearWorkHistory() async {
    _active.clear();
    _completed.clear();
  }
}
