import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Reusable star rating widget supporting both read-only display (full, half,
/// and empty stars) and interactive 1–5 star selection.
class StarRatingBar extends StatelessWidget {
  const StarRatingBar({
    super.key,
    required this.rating,
    this.size = 18,
    this.activeColor = AppColors.warning,
    this.inactiveColor,
    this.onRatingChanged,
    this.showLabel = false,
    this.reviewCount,
    this.spacing = 2,
  });

  final double rating;
  final double size;
  final Color activeColor;
  final Color? inactiveColor;
  final ValueChanged<int>? onRatingChanged;
  final bool showLabel;
  final int? reviewCount;
  final double spacing;

  bool get _isInteractive => onRatingChanged != null;

  static String labelFor(int stars) => switch (stars) {
        5 => 'Excellent',
        4 => 'Very good',
        3 => 'Good',
        2 => 'Fair',
        _ => 'Poor',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted =
        inactiveColor ?? theme.textTheme.bodySmall?.color?.withAlpha(115);

    final stars = Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starNumber = index + 1;
        final IconData icon;
        final Color? color;

        if (_isInteractive) {
          final selected = starNumber <= rating.round();
          icon = selected ? Icons.star_rounded : Icons.star_outline_rounded;
          color = selected ? activeColor : muted;
        } else if (rating >= starNumber - 0.25) {
          icon = Icons.star_rounded;
          color = activeColor;
        } else if (rating >= starNumber - 0.75) {
          icon = Icons.star_half_rounded;
          color = activeColor;
        } else {
          icon = Icons.star_outline_rounded;
          color = muted;
        }

        final starWidget = Padding(
          padding: EdgeInsets.only(right: index < 4 ? spacing : 0),
          child: Icon(icon, size: size, color: color),
        );

        if (!_isInteractive) {
          return starWidget;
        }

        return Semantics(
          button: true,
          label: 'Rate $starNumber ${starNumber == 1 ? 'star' : 'stars'}',
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => onRatingChanged!(starNumber),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(icon, size: size, color: color),
            ),
          ),
        );
      }),
    );

    if (!showLabel) {
      return stars;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        stars,
        const SizedBox(width: 6),
        if (_isInteractive && rating >= 1)
          Text(
            labelFor(rating.round()),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          )
        else ...[
          Text(
            rating.toStringAsFixed(1),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (reviewCount != null)
            Text(
              ' ($reviewCount)',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ],
    );
  }
}
