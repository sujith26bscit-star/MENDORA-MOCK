import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/icon_mapper.dart';
import '../models/repair_category.dart';

class TopicChipCard extends StatelessWidget {
  const TopicChipCard({
    super.key,
    required this.category,
    required this.guideCount,
    required this.onTap,
    this.isFocused = false,
  });

  final RepairCategory category;
  final int guideCount;
  final bool isFocused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = AppColors.fromHex(category.colorHex);

    return Container(
      decoration: BoxDecoration(
        color: isFocused
            ? (isDark ? AppColors.primaryContainerDark : AppColors.primaryContainerLight)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFocused ? theme.colorScheme.primary : theme.colorScheme.outline,
          width: isFocused ? 1.5 : 1,
        ),
        boxShadow: isDark ? null : AppColors.cardShadowLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: isFocused
                            ? theme.colorScheme.primary
                            : color.withAlpha(isDark ? 55 : 22),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        IconMapper.fromName(category.icon),
                        color: isFocused
                            ? (isDark ? const Color(0xFF0A1D3B) : Colors.white)
                            : (isDark ? Colors.white : color),
                        size: 20,
                      ),
                    ),
                    if (isFocused)
                      Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  category.name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '$guideCount ${guideCount == 1 ? 'guide' : 'guides'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isFocused ? theme.colorScheme.primary : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
