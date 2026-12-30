import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'providers/mendora_provider.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AuthService authService = const UnconfiguredAuthService();
  try {
    await Firebase.initializeApp();
    authService = FirebaseAuthService();
  } catch (_) {
    // Firebase is not yet configured (missing google-services.json /
    // firebase_options.dart). App remains usable with guest/local mode.
  }

  final provider = MendoraProvider(authService: authService);
  unawaited(provider.initialize());
  runApp(MendoraApp(provider: provider));
}
