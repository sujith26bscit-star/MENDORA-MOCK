import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'providers/mendora_provider.dart';
import 'services/auth_service.dart';
import 'services/local_repair_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService = const UnconfiguredAuthService();
  LocalRepairService localRepairService = const SampleLocalRepairService();

  try {
    await Firebase.initializeApp();
    authService = FirebaseAuthService();
    localRepairService = FirestoreLocalRepairService();
  } catch (_) {
    // Firebase is not yet configured (missing google-services.json /
    // firebase_options.dart). App runs smoothly with guest + sample local pros.
  }

  final provider = MendoraProvider(
    authService: authService,
    localRepairService: localRepairService,
  );
  unawaited(provider.initialize());
  runApp(MendoraApp(provider: provider));
}
