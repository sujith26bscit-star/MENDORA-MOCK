import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Displays the user's profile picture from local cache or Firebase Storage URL,
/// falling back cleanly to a royal-blue gradient initials avatar.
///
/// Checks local file existence asynchronously to avoid blocking UI frames
/// with synchronous disk I/O during scrolling.
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoPath,
    this.photoUrl,
    this.size = 50,
    this.showBorder = false,
    this.borderColor = Colors.white,
    this.borderWidth = 2.5,
  });

  final String initials;
  final String? photoPath;
  final String? photoUrl;
  final double size;
  final bool showBorder;
  final Color borderColor;
  final double borderWidth;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  File? _validatedFile;

  @override
  void initState() {
    super.initState();
    _checkFile(widget.photoPath);
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoPath != widget.photoPath) {
      _checkFile(widget.photoPath);
    }
  }

  Future<void> _checkFile(String? path) async {
    if (path == null || path.trim().isEmpty) {
      if (_validatedFile != null && mounted) {
        setState(() => _validatedFile = null);
      }
      return;
    }
    try {
      final candidate = File(path);
      final exists = await candidate.exists();
      if (!mounted) {
        return;
      }
      final nextFile = exists ? candidate : null;
      if (_validatedFile?.path != nextFile?.path) {
        setState(() => _validatedFile = nextFile);
      }
    } catch (_) {
      if (_validatedFile != null && mounted) {
        setState(() => _validatedFile = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _validatedFile;
    final url = widget.photoUrl?.trim();
    final hasUrl = url != null && url.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget content;
    if (file != null) {
      content = Image.file(
        file,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        cacheWidth: (widget.size * 3).round(),
        errorBuilder: (_, __, ___) => _InitialsFallback(
          initials: widget.initials,
          size: widget.size,
        ),
      );
    } else if (hasUrl) {
      content = Image.network(
        url,
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        cacheWidth: (widget.size * 3).round(),
        errorBuilder: (_, __, ___) => _InitialsFallback(
          initials: widget.initials,
          size: widget.size,
        ),
      );
    } else {
      content = _InitialsFallback(
        initials: widget.initials,
        size: widget.size,
      );
    }

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: (file == null && !hasUrl)
            ? (isDark ? AppColors.heroGradientDark : AppColors.heroGradient)
            : null,
        border: widget.showBorder
            ? Border.all(
                color: widget.borderColor,
                width: widget.borderWidth,
              )
            : null,
        boxShadow: widget.showBorder
            ? [
                BoxShadow(
                  color: const Color(0xFF0A244E).withAlpha(55),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipOval(child: content),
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
