import 'dart:async';
import 'package:flutter/material.dart';
import 'app.dart';
import 'providers/mendora_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = MendoraProvider();
  unawaited(provider.initialize());
  runApp(MendoraApp(provider: provider));
}
