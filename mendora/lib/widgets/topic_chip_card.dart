import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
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
    final color = AppColors.fromHex(category.colorHex);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        side: BorderSide(
          color: isFocused ? color : theme.colorScheme.outline,
          width: isFocused ? 1.5 : 1,
        ),
      ),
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
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withAlpha(28),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      IconMapper.fromName(category.icon),
                      color: color,
                      size: 20,
                    ),
                  ),
                  if (isFocused)
                    Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: color,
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
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
