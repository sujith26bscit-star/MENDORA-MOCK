import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Modern blue & white professional palette
  static const Color primary = Color(0xFF1565C0);
  static const Color primaryBright = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF0D47A1);
  static const Color primarySoft = Color(0xFF1E88E5);
  static const Color primaryContainerLight = Color(0xFFE8F1FD);
  static const Color primaryContainerDark = Color(0xFF183156);

  static const Color accent = Color(0xFF0284C7);
  static const Color accentContainerLight = Color(0xFFE0F2FE);
  static const Color accentContainerDark = Color(0xFF12344D);

  // Clean white & cool slate neutrals (Light)
  static const Color backgroundLight = Color(0xFFF4F7FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceMutedLight = Color(0xFFEDF2F8);
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF52637A);
  static const Color outlineLight = Color(0xFFDDE6F2);

  // Deep navy professional neutrals (Dark)
  static const Color backgroundDark = Color(0xFF0B1220);
  static const Color surfaceDark = Color(0xFF111B2E);
  static const Color surfaceMutedDark = Color(0xFF1A2740);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color outlineDark = Color(0xFF22324F);

  // Semantic colors
  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);

  // Signature hero gradient
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1565C0),
      Color(0xFF1E88E5),
      Color(0xFF0D47A1),
    ],
  );

  static const LinearGradient heroGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1E3A8A),
      Color(0xFF1565C0),
      Color(0xFF0F2952),
    ],
  );

  // Soft elevation shadows for clean white cards on ice-white canvas
  static List<BoxShadow> get cardShadowLight => [
        BoxShadow(
          color: const Color(0xFF0F172A).withAlpha(10),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: const Color(0xFF1565C0).withAlpha(6),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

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
