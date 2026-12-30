import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/repair_comment.dart';

abstract class CommentService {
  Future<List<RepairComment>> fetchAllComments();
  Future<RepairComment> insertComment(RepairComment comment);
  Future<void> updateComment(RepairComment comment);
  Future<void> deleteComment(int id);
}

class SqliteCommentService implements CommentService {
  SqliteCommentService({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  static List<RepairComment> _starterComments() {
    final now = DateTime.now();
    return [
      RepairComment(
        targetType: CommentTargetType.guide,
        targetId: 'fix-dripping-faucet',
        targetTitle: 'Stop a Dripping Kitchen Faucet',
        authorName: 'Maya Patel',
        body:
            'Putting a towel over the drain saved me from losing a tiny hex screw. Took 25 minutes total!',
        rating: 5,
        helpfulCount: 12,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      RepairComment(
        targetType: CommentTargetType.guide,
        targetId: 'clean-phone-charging-port',
        targetTitle: 'Clean a Loose Phone Charging Port',
        authorName: 'Daniel Kim',
        body:
            'Gentle scraping with a wooden toothpick pulled out way more lint than I expected. Cable clicks in like new.',
        rating: 5,
        helpfulCount: 18,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      RepairComment(
        targetType: CommentTargetType.guide,
        targetId: 'fix-overheating-laptop',
        targetTitle: 'Clean Laptop Vents & Fix Overheating',
        authorName: 'Priya Nair',
        body:
            'Holding the fan blade still while blowing dust out made a huge difference in fan noise.',
        rating: 5,
        helpfulCount: 9,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      RepairComment(
        targetType: CommentTargetType.localRepair,
        targetId: 'sample-mobile-1',
        targetTitle: 'Pulse Mobile Lab',
        authorName: 'Sam Rivera',
        body:
            'Replaced my charging port in under an hour with clear upfront pricing.',
        rating: 5,
        helpfulCount: 7,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      RepairComment(
        targetType: CommentTargetType.localRepair,
        targetId: 'sample-vehicle-1',
        targetTitle: 'Apex Auto Care Garage',
        authorName: 'Jordan Lee',
        body:
            'Honest team—tested my battery and alternator before recommending a replacement.',
        rating: 5,
        helpfulCount: 5,
        createdAt: now.subtract(const Duration(days: 5)),
      ),
    ];
  }

  @override
  Future<List<RepairComment>> fetchAllComments() async {
    final db = await _database.database;
    var rows = await db.query(
      'repair_comments',
      orderBy: 'created_at DESC, id DESC',
    );
    if (rows.isEmpty) {
      await db.transaction((txn) async {
        for (final seed in _starterComments()) {
          await txn.insert('repair_comments', seed.toMap());
        }
      });
      rows = await db.query(
        'repair_comments',
        orderBy: 'created_at DESC, id DESC',
      );
    }
    return rows.map(RepairComment.fromMap).toList();
  }

  @override
  Future<RepairComment> insertComment(RepairComment comment) async {
    final db = await _database.database;
    final insertedId = await db.insert('repair_comments', comment.toMap());
    return comment.copyWith(id: insertedId);
  }

  @override
  Future<void> updateComment(RepairComment comment) async {
    final id = comment.id;
    if (id == null) {
      return;
    }
    final db = await _database.database;
    await db.update(
      'repair_comments',
      comment.toMap(),
      where: 'id = ?',
      whereArgs: [id],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteComment(int id) async {
    final db = await _database.database;
    await db.delete(
      'repair_comments',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

class InMemoryCommentService implements CommentService {
  final List<RepairComment> _comments = [];
  int _nextId = 1;

  @override
  Future<List<RepairComment>> fetchAllComments() async {
    final list = List<RepairComment>.from(_comments)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<RepairComment> insertComment(RepairComment comment) async {
    final saved = comment.copyWith(id: _nextId++);
    _comments.add(saved);
    return saved;
  }

  @override
  Future<void> updateComment(RepairComment comment) async {
    final index = _comments.indexWhere((item) => item.id == comment.id);
    if (index >= 0) {
      _comments[index] = comment;
    }
  }

  @override
  Future<void> deleteComment(int id) async {
    _comments.removeWhere((item) => item.id == id);
  }
}
