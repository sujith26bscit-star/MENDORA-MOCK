import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand palette — workshop slate teal & warm amber accent
  static const Color primary = Color(0xFF1B4D4C);
  static const Color primaryLight = Color(0xFF2D7371);
  static const Color primaryContainerLight = Color(0xFFD6EAE8);
  static const Color primaryContainerDark = Color(0xFF1F4241);

  static const Color accent = Color(0xFFD9772B);
  static const Color accentContainerLight = Color(0xFFFCE5D2);
  static const Color accentContainerDark = Color(0xFF4A2B14);

  // Neutrals
  static const Color backgroundLight = Color(0xFFF7F5F0);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFEDEAE2);
  static const Color textPrimaryLight = Color(0xFF1B2322);
  static const Color textSecondaryLight = Color(0xFF5A6765);
  static const Color outlineLight = Color(0xFFD8D4C9);

  static const Color backgroundDark = Color(0xFF121717);
  static const Color surfaceDark = Color(0xFF1B2221);
  static const Color surfaceMutedDark = Color(0xFF252E2D);
  static const Color textPrimaryDark = Color(0xFFF2F1EC);
  static const Color textSecondaryDark = Color(0xFFA5B3B0);
  static const Color outlineDark = Color(0xFF333F3D);

  // Semantic colors
  static const Color success = Color(0xFF2E7D5B);
  static const Color warning = Color(0xFFC97B1E);
  static const Color danger = Color(0xFFB5413C);

  static Color fromHex(String hex, {Color fallback = primary}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) {
        return Color(value);
      }
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) {
        return Color(value);
      }
    }
    return fallback;
  }
}
