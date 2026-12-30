import 'package:flutter/material.dart';
import 'app.dart';
import 'providers/mendora_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = MendoraProvider();
  await provider.initialize();
  runApp(MendoraApp(provider: provider));
}
