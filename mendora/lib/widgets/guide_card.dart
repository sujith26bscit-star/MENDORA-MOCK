import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/icon_mapper.dart';
import '../models/active_repair.dart';
import '../models/repair_category.dart';
import '../models/repair_guide.dart';
import 'common/difficulty_badge.dart';

class GuideCard extends StatelessWidget {
  const GuideCard({
    super.key,
    required this.guide,
    required this.category,
    required this.onTap,
    this.activeRepair,
    this.isBookmarked = false,
    this.isCompleted = false,
    this.onToggleBookmark,
  });

  final RepairGuide guide;
  final RepairCategory? category;
  final ActiveRepair? activeRepair;
  final bool isBookmarked;
  final bool isCompleted;
  final VoidCallback onTap;
  final VoidCallback? onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoryColor = category != null
        ? AppColors.fromHex(category!.colorHex)
        : theme.colorScheme.primary;
    final progress = activeRepair?.progressFor(guide.steps.length) ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline),
        boxShadow: isDark ? null : AppColors.cardShadowLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            categoryColor.withAlpha(isDark ? 65 : 32),
                            categoryColor.withAlpha(isDark ? 35 : 14),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: categoryColor.withAlpha(isDark ? 70 : 38),
                        ),
                      ),
                      child: Icon(
                        IconMapper.fromName(category?.icon ?? 'handyman'),
                        color: isDark ? Colors.white : categoryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: categoryColor.withAlpha(isDark ? 45 : 18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              category?.name ?? 'Repair',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11,
                                color: isDark
                                    ? const Color(0xFF93C5FD)
                                    : categoryColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            guide.title,
                            style: theme.textTheme.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (onToggleBookmark != null)
                      IconButton(
                        onPressed: onToggleBookmark,
                        visualDensity: VisualDensity.compact,
                        tooltip:
                            isBookmarked ? 'Remove bookmark' : 'Save guide',
                        icon: Icon(
                          isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_outline_rounded,
                          color: isBookmarked
                              ? theme.colorScheme.primary
                              : theme.textTheme.bodySmall?.color,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  guide.summary,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          DifficultyBadge(difficulty: guide.difficulty),
                          _MetaPill(
                            icon: Icons.schedule_rounded,
                            text: DateFormatter.formatDurationMinutes(
                              guide.estimatedMinutes,
                            ),
                          ),
                          _MetaPill(
                            icon: Icons.savings_outlined,
                            text: '~\$${guide.estimatedSavings.round()} saved',
                          ),
                          if (isCompleted)
                            const _MetaPill(
                              icon: Icons.check_circle_rounded,
                              text: 'Done',
                              tint: AppColors.success,
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: theme.textTheme.bodySmall?.color?.withAlpha(160),
                      size: 20,
                    ),
                  ],
                ),
                if (activeRepair != null && progress > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor:
                                theme.colorScheme.primaryContainer,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${activeRepair!.completedSteps.length}/${guide.steps.length} steps',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.text,
    this.tint,
  });

  final IconData icon;
  final String text;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tint ?? theme.textTheme.bodySmall?.color ?? Colors.grey;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: tint != null ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
