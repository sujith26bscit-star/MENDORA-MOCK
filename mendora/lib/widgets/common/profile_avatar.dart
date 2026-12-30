import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Displays the user's selected profile picture with a crisp royal-blue
/// initials avatar fallback when no valid image file is available.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoPath,
    this.size = 50,
    this.showBorder = false,
    this.borderColor = Colors.white,
    this.borderWidth = 2.5,
  });

  final String initials;
  final String? photoPath;
  final double size;
  final bool showBorder;
  final Color borderColor;
  final double borderWidth;

  File? _resolveValidFile() {
    final path = photoPath;
    if (path == null || path.trim().isEmpty) {
      return null;
    }
    try {
      final file = File(path);
      return file.existsSync() ? file : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _resolveValidFile();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: file == null
            ? (isDark ? AppColors.heroGradientDark : AppColors.heroGradient)
            : null,
        border: showBorder
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
        boxShadow: showBorder
            ? [
                BoxShadow(
                  color: const Color(0xFF0A244E).withAlpha(55),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: file != null
            ? Image.file(
                file,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _InitialsFallback(
                  initials: initials,
                  size: size,
                ),
              )
            : _InitialsFallback(initials: initials, size: size),
      ),
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback({
    required this.initials,
    required this.size,
  });

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
      ),
      child: Text(
        initials.isEmpty ? 'M' : initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
