import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'providers/mendora_provider.dart';
import 'services/auth_service.dart';
import 'services/firebase_sync_service.dart';
import 'services/local_repair_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService = const UnconfiguredAuthService();
  LocalRepairService localRepairService = const SampleLocalRepairService();
  NotificationService notificationService =
      InMemoryNotificationService(seedDefaults: true);
  StorageService storageService = const NoOpStorageService();
  FirebaseSyncService syncService = const NoOpFirebaseSyncService();

  try {
    await Firebase.initializeApp();
    authService = FirebaseAuthService();
    localRepairService = FirestoreLocalRepairService();
    notificationService = FirebaseNotificationService();
    storageService = FirebaseStorageService();
    syncService = FirestoreSyncService();
  } catch (_) {
    // Firebase is not yet configured (missing google-services.json /
    // firebase_options.dart). App runs smoothly with local/sample services.
  }

  final provider = MendoraProvider(
    authService: authService,
    localRepairService: localRepairService,
    notificationService: notificationService,
    storageService: storageService,
    syncService: syncService,
  );
  unawaited(provider.initialize());
  runApp(MendoraApp(provider: provider));
}
