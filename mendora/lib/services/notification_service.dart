import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/app_notification.dart';

/// Top-level background handler required by Firebase Cloud Messaging.
@pragma('vm:entry-point')
Future<void> mendoraFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Safe guard when invoked without native config.
  }
}

abstract class NotificationService {
  bool get isFirebaseMessagingActive;
  String? get deviceToken;
  Stream<AppNotification> get onMessageReceived;

  Future<void> initialize();
  Future<bool> requestPermission();
  Future<void> setTopicSubscribed(String topic, bool subscribed);

  Future<List<AppNotification>> fetchStoredNotifications();
  Future<void> saveNotification(AppNotification notification);
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> deleteNotification(String id);
  Future<void> clearAll();
  Future<void> dispose();
}

/// Real Firebase Cloud Messaging implementation paired with SQLite inbox storage.
class FirebaseNotificationService implements NotificationService {
  FirebaseNotificationService({
    FirebaseMessaging? messaging,
    AppDatabase? database,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _database = database ?? AppDatabase.instance;

  final FirebaseMessaging _messaging;
  final AppDatabase _database;
  final StreamController<AppNotification> _incomingController =
      StreamController<AppNotification>.broadcast();

  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  String? _deviceToken;
  bool _isActive = false;

  @override
  bool get isFirebaseMessagingActive => _isActive;

  @override
  String? get deviceToken => _deviceToken;

  @override
  Stream<AppNotification> get onMessageReceived => _incomingController.stream;

  @override
  Future<void> initialize() async {
    try {
      FirebaseMessaging.onBackgroundMessage(mendoraFirebaseBackgroundHandler);
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      final settings = await _messaging.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        _deviceToken = await _messaging.getToken();
      }

      _foregroundSub = FirebaseMessaging.onMessage.listen((message) async {
        final item = _mapRemoteMessage(message);
        await saveNotification(item);
        if (!_incomingController.isClosed) {
          _incomingController.add(item);
        }
      });

      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) async {
        final item = _mapRemoteMessage(message);
        await saveNotification(item);
        if (!_incomingController.isClosed) {
          _incomingController.add(item);
        }
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        await saveNotification(_mapRemoteMessage(initialMessage));
      }

      _isActive = true;
    } catch (_) {
      _isActive = false;
    }
  }

  AppNotification _mapRemoteMessage(RemoteMessage message) {
    final data = message.data;
    return AppNotification(
      id: message.messageId ?? 'fcm-${DateTime.now().millisecondsSinceEpoch}',
      title: message.notification?.title ??
          data['title']?.toString() ??
          'Mendora Alert',
      body: message.notification?.body ?? data['body']?.toString() ?? '',
      type: data['type']?.toString() ?? NotificationType.system,
      createdAt: message.sentTime ?? DateTime.now(),
      isRead: false,
    );
  }

  @override
  Future<bool> requestPermission() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final granted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
      if (granted) {
        _deviceToken = await _messaging.getToken();
        await setTopicSubscribed('mendora_tips', true);
      }
      return granted;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setTopicSubscribed(String topic, bool subscribed) async {
    try {
      if (subscribed) {
        await _messaging.subscribeToTopic(topic);
      } else {
        await _messaging.unsubscribeFromTopic(topic);
      }
    } catch (_) {
      // Safe no-op when network or token is unavailable.
    }
  }

  @override
  Future<List<AppNotification>> fetchStoredNotifications() async {
    final db = await _database.database;
    var rows = await db.query(
      'app_notifications',
      orderBy: 'created_at DESC',
    );
    if (rows.isEmpty) {
      await _seedStarterNotifications(db);
      rows = await db.query(
        'app_notifications',
        orderBy: 'created_at DESC',
      );
    }
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<void> _seedStarterNotifications(Database db) async {
    final now = DateTime.now();
    final seeds = [
      AppNotification(
        id: 'seed-welcome',
        title: 'Welcome to Mendora!',
        body:
            'Explore Mobile, Laptop, Electrical, Plumbing, and Vehicle guides anytime offline.',
        type: NotificationType.system,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: 'seed-tip-1',
        title: 'Quick Tip: Save Your Battery',
        body:
            'Keep smartphone charges between 20% and 80% to slow lithium-ion wear.',
        type: NotificationType.tip,
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
    ];
    await db.transaction((txn) async {
      for (final item in seeds) {
        await txn.insert(
          'app_notifications',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  @override
  Future<void> saveNotification(AppNotification notification) async {
    final db = await _database.database;
    await db.insert(
      'app_notifications',
      notification.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> markAsRead(String id) async {
    final db = await _database.database;
    await db.update(
      'app_notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> markAllAsRead() async {
    final db = await _database.database;
    await db.update('app_notifications', {'is_read': 1});
  }

  @override
  Future<void> deleteNotification(String id) async {
    final db = await _database.database;
    await db.delete(
      'app_notifications',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> clearAll() async {
    final db = await _database.database;
    await db.delete('app_notifications');
  }

  @override
  Future<void> dispose() async {
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
    await _incomingController.close();
  }
}

/// Safe fallback notification service used before Firebase is configured
/// or during unit/widget tests.
class InMemoryNotificationService implements NotificationService {
  InMemoryNotificationService({bool seedDefaults = false}) {
    if (seedDefaults) {
      final now = DateTime.now();
      _items.addAll([
        AppNotification(
          id: 'seed-welcome',
          title: 'Welcome to Mendora!',
          body:
              'Connect Firebase Cloud Messaging to receive real-time repair alerts and tips.',
          type: NotificationType.system,
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
        AppNotification(
          id: 'seed-tip-1',
          title: 'Weekly Maintenance Tip',
          body:
              'Clean your laptop exhaust vents every 3 months to prevent overheating.',
          type: NotificationType.tip,
          createdAt: now.subtract(const Duration(hours: 5)),
        ),
      ]);
    }
  }

  final List<AppNotification> _items = [];
  final StreamController<AppNotification> _controller =
      StreamController<AppNotification>.broadcast();

  @override
  bool get isFirebaseMessagingActive => false;

  @override
  String? get deviceToken => null;

  @override
  Stream<AppNotification> get onMessageReceived => _controller.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> setTopicSubscribed(String topic, bool subscribed) async {}

  @override
  Future<List<AppNotification>> fetchStoredNotifications() async {
    final list = List<AppNotification>.from(_items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> saveNotification(AppNotification notification) async {
    _items.removeWhere((item) => item.id == notification.id);
    _items.insert(0, notification);
  }

  @override
  Future<void> markAsRead(String id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _items[index] = _items[index].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    _items.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
