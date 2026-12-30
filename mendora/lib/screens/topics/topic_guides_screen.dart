import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/repair_category.dart';
import '../../models/repair_guide.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/guide_card.dart';
import '../guide_detail/guide_detail_screen.dart';

class TopicGuidesScreen extends StatefulWidget {
  const TopicGuidesScreen({
    super.key,
    required this.category,
  });

  final RepairCategory category;

  @override
  State<TopicGuidesScreen> createState() => _TopicGuidesScreenState();
}

class _TopicGuidesScreenState extends State<TopicGuidesScreen> {
  RepairDifficulty? _selectedDifficulty;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MendoraProvider>();
    final theme = Theme.of(context);
    final accentColor = AppColors.fromHex(widget.category.colorHex);
    final isFocused = provider.focusTopics.contains(widget.category.id);

    final allGuides = provider.guidesForCategory(widget.category.id);
    final filtered = _selectedDifficulty == null
        ? allGuides
        : allGuides
            .where((guide) => guide.difficulty == _selectedDifficulty)
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category.name),
        actions: [
          IconButton(
            onPressed: () => provider.toggleFocusTopic(widget.category.id),
            tooltip: isFocused ? 'Remove focus topic' : 'Prioritize on Home',
            icon: Icon(
              isFocused ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFocused ? accentColor : null,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              12,
              AppConstants.spacingMd,
              12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.category.description,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All'),
                        selected: _selectedDifficulty == null,
                        onSelected: (_) =>
                            setState(() => _selectedDifficulty = null),
                      ),
                      const SizedBox(width: 8),
                      ...RepairDifficulty.values.map(
                        (difficulty) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(difficulty.label),
                            selected: _selectedDifficulty == difficulty,
                            onSelected: (selected) => setState(
                              () => _selectedDifficulty =
                                  selected ? difficulty : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: theme.colorScheme.outline, height: 1),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.filter_alt_off_rounded,
                    title: 'No guides at this level',
                    message:
                        'Switch the difficulty filter to view all repair guides in this topic.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final guide = filtered[index];
                      return GuideCard(
                        guide: guide,
                        category: widget.category,
                        activeRepair: provider.activeRepairFor(guide.id),
                        isBookmarked: provider.isBookmarked(guide.id),
                        isCompleted: provider.isGuideCompleted(guide.id),
                        onToggleBookmark: () =>
                            provider.toggleBookmark(guide.id),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  GuideDetailScreen(guideId: guide.id),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
