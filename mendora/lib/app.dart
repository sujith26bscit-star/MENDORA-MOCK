import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/mendora_provider.dart';
import 'screens/main_shell.dart';
import 'screens/splash/splash_screen.dart';

class MendoraApp extends StatelessWidget {
  const MendoraApp({
    super.key,
    required this.provider,
    this.showSplash = true,
  });

  final MendoraProvider provider;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MendoraProvider>.value(
      value: provider,
      child: Consumer<MendoraProvider>(
        builder: (context, state, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: state.themeMode,
            home: showSplash ? const SplashScreen() : const MainShell(),
          );
        },
      ),
    );
  }
}
