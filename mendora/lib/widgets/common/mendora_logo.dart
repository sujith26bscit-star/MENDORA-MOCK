import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Custom vector brand mark for Mendora:
/// a crisp geometric "M" integrated with a precision wrench silhouette.
class MendoraLogo extends StatelessWidget {
  const MendoraLogo({
    super.key,
    this.size = 96,
    this.inverted = false,
    this.showShadow = true,
  });

  final double size;

  /// When `true`, draws a white badge with blue emblem (ideal on blue splash).
  /// When `false`, draws a blue gradient badge with white emblem.
  final bool inverted;

  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.27);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: inverted ? Colors.white : null,
        gradient: inverted ? null : AppColors.heroGradient,
        borderRadius: radius,
        boxShadow: !showShadow
            ? null
            : [
                BoxShadow(
                  color: inverted
                      ? const Color(0xFF0A244E).withAlpha(75)
                      : AppColors.primary.withAlpha(70),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.1),
                ),
                if (inverted)
                  BoxShadow(
                    color: Colors.white.withAlpha(90),
                    blurRadius: size * 0.22,
                    spreadRadius: 1,
                  ),
              ],
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _MendoraMarkPainter(
          primaryColor: inverted ? AppColors.primary : Colors.white,
          accentColor: inverted ? AppColors.accent : const Color(0xFFBFDBFE),
        ),
      ),
    );
  }
}

class _MendoraMarkPainter extends CustomPainter {
  const _MendoraMarkPainter({
    required this.primaryColor,
    required this.accentColor,
  });

  final Color primaryColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle geometric inner blueprint arc for depth
    final arcPaint = Paint()
      ..color = accentColor.withAlpha(55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.032
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(w * 0.5, h * 0.5),
        radius: w * 0.38,
      ),
      -math.pi * 0.78,
      math.pi * 0.42,
      false,
      arcPaint,
    );

    // Bold precision "M" monogram with crisp rounded joints
    final mPath = Path()
      ..moveTo(w * 0.24, h * 0.72)
      ..lineTo(w * 0.24, h * 0.34)
      ..lineTo(w * 0.50, h * 0.58)
      ..lineTo(w * 0.76, h * 0.34)
      ..lineTo(w * 0.76, h * 0.72);

    final mPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(mPath, mPaint);

    // Accent precision diamond / bolt node at the heart of the "M"
    final nodePath = Path()
      ..moveTo(w * 0.50, h * 0.23)
      ..lineTo(w * 0.585, h * 0.315)
      ..lineTo(w * 0.50, h * 0.40)
      ..lineTo(w * 0.415, h * 0.315)
      ..close();

    final nodePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(nodePath, nodePaint);
  }

  @override
  bool shouldRepaint(covariant _MendoraMarkPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}
