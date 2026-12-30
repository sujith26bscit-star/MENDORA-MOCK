import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/repair_comment.dart';
import '../../models/repair_guide.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/comment_tile.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/star_rating_bar.dart';
import '../../widgets/step_tile.dart';
import '../comments/repair_comments_screen.dart';

class GuideDetailScreen extends StatelessWidget {
  const GuideDetailScreen({
    super.key,
    required this.guideId,
  });

  final String guideId;

  Future<void> _showCompletionSheet(
    BuildContext context,
    MendoraProvider provider,
    RepairGuide guide,
  ) async {
    final result = await showModalBottomSheet<_CompletionInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CompleteRepairSheet(guide: guide),
    );

    if (result != null) {
      await provider.completeGuide(
        guide: guide,
        durationMinutes: result.durationMinutes,
        estimatedSavings: result.estimatedSavings,
        notes: result.notes,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logged "${guide.title}" in your Work Log.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MendoraProvider>();
    final theme = Theme.of(context);
    final guide = provider.guideById(guideId);

    if (guide == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Guide not found',
          message: 'This repair guide could not be loaded from the catalog.',
        ),
      );
    }

    final category = provider.categoryById(guide.categoryId);
    final isDark = theme.brightness == Brightness.dark;
    final categoryColor = category != null
        ? AppColors.fromHex(category.colorHex)
        : theme.colorScheme.primary;
    final activeRepair = provider.activeRepairFor(guide.id);
    final completedSteps = activeRepair?.completedSteps ?? const <int>{};
    final progress = activeRepair?.progressFor(guide.steps.length) ?? 0;
    final isBookmarked = provider.isBookmarked(guide.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(category?.name ?? 'Guide'),
        actions: [
          IconButton(
            onPressed: () => provider.toggleBookmark(guide.id),
            tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark guide',
            icon: Icon(
              isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              color: isBookmarked ? theme.colorScheme.primary : null,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.spacingMd,
          AppConstants.spacingMd,
          AppConstants.spacingMd,
          104,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient:
                  isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(isDark ? 70 : 58),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        IconMapper.fromName(category?.icon ?? 'handyman'),
                        color: categoryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              guide.difficulty.label,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Text(
                            DateFormatter.formatDurationMinutes(
                              guide.estimatedMinutes,
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withAlpha(235),
                            ),
                          ),
                          Text(
                            '~\$${guide.estimatedSavings.round()} saved',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withAlpha(245),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  guide.title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  guide.summary,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.white.withAlpha(225),
                    height: 1.4,
                  ),
                ),
                if (activeRepair != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: Colors.white.withAlpha(55),
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${completedSteps.length}/${guide.steps.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (guide.safetyNote.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warning.withAlpha(24),
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(color: AppColors.warning.withAlpha(110)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.health_and_safety_outlined,
                    color: AppColors.warning,
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Safety first',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          guide.safetyNote,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (guide.tools.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingLg),
            Text('Tools needed', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: guide.tools
                  .map(
                    (tool) => Chip(
                      avatar: const Icon(Icons.build_outlined, size: 16),
                      label: Text(tool),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (guide.materials.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Text('Materials', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: guide.materials
                  .map(
                    (material) => Chip(
                      avatar: const Icon(Icons.inventory_2_outlined, size: 16),
                      label: Text(material),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Step-by-step guide', style: theme.textTheme.titleLarge),
              Text(
                'Tap to check off',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...guide.steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: StepTile(
                step: step,
                accentColor: categoryColor,
                isCompleted: completedSteps.contains(step.order),
                onToggle: () => provider.toggleStep(guide.id, step.order),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Builder(
            builder: (context) {
              final effective = provider.effectiveRatingForGuide(guide.id);
              final myStars = provider.userRatingFor(
                CommentTargetType.guide,
                guide.id,
              );
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          myStars == null
                              ? 'Rate this repair guide'
                              : 'You rated this $myStars★',
                          style: theme.textTheme.titleSmall,
                        ),
                        if (effective.count > 0)
                          Text(
                            '${effective.rating.toStringAsFixed(1)} (${effective.count})',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        StarRatingBar(
                          rating: (myStars ?? 0).toDouble(),
                          size: 28,
                          showLabel: myStars != null,
                          onRatingChanged: (stars) async {
                            await provider.rateItem(
                              targetType: CommentTargetType.guide,
                              targetId: guide.id,
                              stars: stars,
                            );
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Rated "${guide.title}" $stars★ — thanks!',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                        const Spacer(),
                        if (myStars != null)
                          TextButton(
                            onPressed: () => provider.clearRating(
                              CommentTargetType.guide,
                              guide.id,
                            ),
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Community comments (${provider.commentCountFor(CommentTargetType.guide, guide.id)})',
                style: theme.textTheme.titleLarge,
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RepairCommentsScreen(
                        targetType: CommentTargetType.guide,
                        targetId: guide.id,
                        targetTitle: guide.title,
                      ),
                    ),
                  );
                },
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...provider
              .commentsFor(CommentTargetType.guide, guide.id)
              .take(2)
              .map(
                (comment) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CommentTile(
                    comment: comment,
                    onToggleHelpful: () =>
                        provider.toggleCommentHelpful(comment),
                  ),
                ),
              ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RepairCommentsScreen(
                    targetType: CommentTargetType.guide,
                    targetId: guide.id,
                    targetTitle: guide.title,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: const Text('Write a comment or tip'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingMd,
            10,
            AppConstants.spacingMd,
            12,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outline),
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withAlpha(12),
                      blurRadius: 12,
                      offset: const Offset(0, -3),
                    ),
                  ],
          ),
          child: FilledButton.icon(
            onPressed: () => _showCompletionSheet(context, provider, guide),
            icon: Icon(
              progress >= 1.0
                  ? Icons.celebration_rounded
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(
              progress >= 1.0
                  ? 'All steps done — Complete repair'
                  : 'Mark repair complete',
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionInput {
  const _CompletionInput({
    required this.durationMinutes,
    required this.estimatedSavings,
    required this.notes,
  });

  final int durationMinutes;
  final double estimatedSavings;
  final String notes;
}

class _CompleteRepairSheet extends StatefulWidget {
  const _CompleteRepairSheet({required this.guide});

  final RepairGuide guide;

  @override
  State<_CompleteRepairSheet> createState() => _CompleteRepairSheetState();
}

class _CompleteRepairSheetState extends State<_CompleteRepairSheet> {
  late final TextEditingController _minutesController;
  late final TextEditingController _savingsController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _minutesController = TextEditingController(
      text: '${widget.guide.estimatedMinutes}',
    );
    _savingsController = TextEditingController(
      text: '${widget.guide.estimatedSavings.round()}',
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _minutesController.dispose();
    _savingsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final duration = int.tryParse(_minutesController.text.trim()) ??
        widget.guide.estimatedMinutes;
    final savings = double.tryParse(_savingsController.text.trim()) ??
        widget.guide.estimatedSavings;

    Navigator.of(context).pop(
      _CompletionInput(
        durationMinutes: duration <= 0 ? widget.guide.estimatedMinutes : duration,
        estimatedSavings: savings < 0 ? 0 : savings,
        notes: _notesController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppConstants.spacingMd,
        0,
        AppConstants.spacingMd,
        MediaQuery.of(context).viewInsets.bottom + AppConstants.spacingLg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Log completed repair',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              widget.guide.title,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Actual minutes',
                      suffixText: 'min',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _savingsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Est. savings',
                      prefixText: '\$',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Replacement part model, tips for next time...',
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Save to Work Log'),
            ),
          ],
        ),
      ),
    );
  }
}
