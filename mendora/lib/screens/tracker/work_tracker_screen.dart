import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/repair_category.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/metric_stat_card.dart';
import '../../widgets/completed_work_tile.dart';
import '../../widgets/guide_card.dart';
import '../guide_detail/guide_detail_screen.dart';
import '../tutorials/tutorial_detail_screen.dart';
import '../tutorials/tutorials_screen.dart';

class WorkTrackerScreen extends StatefulWidget {
  const WorkTrackerScreen({super.key});

  @override
  State<WorkTrackerScreen> createState() => _WorkTrackerScreenState();
}

class _WorkTrackerScreenState extends State<WorkTrackerScreen> {
  String? _selectedCategoryFilter;

  Future<void> _showAddCustomWorkSheet(
    BuildContext context,
    MendoraProvider provider,
  ) async {
    if (provider.categories.isEmpty) {
      return;
    }

    final result = await showModalBottomSheet<_CustomWorkInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CustomWorkSheet(categories: provider.categories),
    );

    if (result != null) {
      await provider.addCustomCompletedWork(
        title: result.title,
        categoryId: result.categoryId,
        durationMinutes: result.durationMinutes,
        estimatedSavings: result.estimatedSavings,
        notes: result.notes,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Repair added to your Work Log.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MendoraProvider>();
    final activeRepairs = provider.activeRepairs;
    final allCompleted = provider.completedWorks;
    final completed = _selectedCategoryFilter == null
        ? allCompleted
        : allCompleted
            .where((item) => item.categoryId == _selectedCategoryFilter)
            .toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.trackerTitle),
          bottom: TabBar(
            tabs: [
              Tab(
                text: '${AppStrings.tabInProgress} (${activeRepairs.length})',
              ),
              Tab(
                text: '${AppStrings.tabCompleted} (${allCompleted.length})',
              ),
              Tab(
                text: 'Learning (${provider.completedTutorialsCount})',
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddCustomWorkSheet(context, provider),
          icon: const Icon(Icons.add_rounded),
          label: const Text(AppStrings.logCustomWork),
        ),
        body: TabBarView(
          children: [
            // In Progress tab
            activeRepairs.isEmpty
                ? const EmptyStateView(
                    icon: Icons.build_circle_outlined,
                    title: 'No repairs in progress',
                    message:
                        'Open any repair guide and check off a step to track your progress here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingMd,
                      AppConstants.spacingMd,
                      AppConstants.spacingMd,
                      96,
                    ),
                    itemCount: activeRepairs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final active = activeRepairs[index];
                      final guide = provider.guideById(active.guideId);
                      if (guide == null) {
                        return const SizedBox.shrink();
                      }
                      return Dismissible(
                        key: ValueKey('active-${guide.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusMd),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.white,
                          ),
                        ),
                        onDismissed: (_) =>
                            provider.discardActiveRepair(guide.id),
                        child: GuideCard(
                          guide: guide,
                          category: provider.categoryById(guide.categoryId),
                          activeRepair: active,
                          isBookmarked: provider.isBookmarked(guide.id),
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
                        ),
                      );
                    },
                  ),

            // Completed tab
            ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingMd,
                AppConstants.spacingMd,
                AppConstants.spacingMd,
                96,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MetricStatCard(
                        label: 'Time invested',
                        value: DateFormatter.formatDurationMinutes(
                          provider.totalMinutesLogged,
                        ),
                        icon: Icons.timer_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricStatCard(
                        label: 'Total est. saved',
                        value: '\$${provider.totalEstimatedSavings.round()}',
                        icon: Icons.savings_outlined,
                        accentColor: AppColors.success,
                      ),
                    ),
                  ],
                ),
                if (allCompleted.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: _selectedCategoryFilter == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategoryFilter = null),
                        ),
                        const SizedBox(width: 8),
                        ...provider.categories.map(
                          (category) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(category.name),
                              selected: _selectedCategoryFilter == category.id,
                              onSelected: (selected) => setState(
                                () => _selectedCategoryFilter =
                                    selected ? category.id : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (completed.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 32),
                    child: EmptyStateView(
                      icon: Icons.task_alt_rounded,
                      title: 'No completed work yet',
                      message:
                          'Finish a repair guide or tap "Log repair" to start building your maintenance record.',
                    ),
                  )
                else
                  ...completed.map(
                    (work) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: CompletedWorkTile(
                        work: work,
                        category: provider.categoryById(work.categoryId),
                        onTap: work.guideId == null
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => GuideDetailScreen(
                                      guideId: work.guideId!,
                                    ),
                                  ),
                                );
                              },
                        onDelete: () async {
                          await provider.deleteCompletedWork(work);
                          if (!context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Removed "${work.title}".'),
                              behavior: SnackBarBehavior.floating,
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () =>
                                    provider.restoreCompletedWork(work),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),

            // Learning & Topic Mastery tab
            _LearningProgressTab(provider: provider),
          ],
        ),
      ),
    );
  }
}

class _LearningProgressTab extends StatelessWidget {
  const _LearningProgressTab({required this.provider});

  final MendoraProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mastery = provider.topicMasterySummary();
    final tutorials = provider.tutorials;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingMd,
        AppConstants.spacingMd,
        AppConstants.spacingMd,
        96,
      ),
      children: [
        // Skill Rank & Overall Progress Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient:
                isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(isDark ? 65 : 55),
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
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(38),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CURRENT RANK',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: Colors.white.withAlpha(205),
                          ),
                        ),
                        Text(
                          provider.skillRank,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${(provider.overallProgressRatio * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: provider.overallProgressRatio,
                  minHeight: 7,
                  backgroundColor: Colors.white.withAlpha(55),
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ProgressMiniMetric(
                      value:
                          '${provider.completedTutorialsCount}/${tutorials.length}',
                      label: 'Tutorials',
                    ),
                  ),
                  Expanded(
                    child: _ProgressMiniMetric(
                      value:
                          '${provider.completedLessonsCount}/${provider.totalLessonsCount}',
                      label: 'Lessons',
                    ),
                  ),
                  Expanded(
                    child: _ProgressMiniMetric(
                      value: '${provider.quizzesPassedCount}',
                      label: 'Quizzes passed',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (mastery.isNotEmpty) ...[
          const SizedBox(height: AppConstants.spacingLg),
          Text('Topic mastery', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          ...mastery.map((item) {
            final color = AppColors.fromHex(item.category.colorHex);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: color.withAlpha(isDark ? 55 : 22),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            IconMapper.fromName(item.category.icon),
                            size: 18,
                            color: isDark ? Colors.white : color,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.category.name,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        if (item.tutorialDone)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withAlpha(22),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Tutorial ✓',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                        Text(
                          '${item.guidesDone}/${item.guidesTotal}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: item.ratio,
                        minHeight: 6,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        color: item.ratio >= 1.0 ? AppColors.success : color,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],

        const SizedBox(height: AppConstants.spacingMd),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Learning tutorials', style: theme.textTheme.titleLarge),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TutorialsScreen(),
                  ),
                );
              },
              child: const Text('Explore all'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (tutorials.isEmpty)
          const EmptyStateView(
            icon: Icons.school_outlined,
            title: 'No tutorials available',
            message: 'Open the Learning Hub to start building repair skills.',
          )
        else
          ...tutorials.map((tutorial) {
            final lp = provider.lessonProgressFor(tutorial);
            final done = provider.isTutorialCompleted(tutorial.id);
            final quizOk = provider.didPassQuiz(tutorial.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            TutorialDetailScreen(tutorial: tutorial),
                      ),
                    );
                  },
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (done
                              ? AppColors.success
                              : theme.colorScheme.primary)
                          .withAlpha(24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      done ? Icons.check_circle_rounded : Icons.school_outlined,
                      color: done
                          ? AppColors.success
                          : theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    tutorial.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${lp.done}/${lp.total} lessons'
                    '${quizOk ? ' • Quiz passed' : ''}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ProgressMiniMetric extends StatelessWidget {
  const _ProgressMiniMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withAlpha(210),
          ),
        ),
      ],
    );
  }
}

class _CustomWorkInput {
  const _CustomWorkInput({
    required this.title,
    required this.categoryId,
    required this.durationMinutes,
    required this.estimatedSavings,
    required this.notes,
  });

  final String title;
  final String categoryId;
  final int durationMinutes;
  final double estimatedSavings;
  final String notes;
}

class _CustomWorkSheet extends StatefulWidget {
  const _CustomWorkSheet({required this.categories});

  final List<RepairCategory> categories;

  @override
  State<_CustomWorkSheet> createState() => _CustomWorkSheetState();
}

class _CustomWorkSheetState extends State<_CustomWorkSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _minutesController =
      TextEditingController(text: '30');
  final TextEditingController _savingsController =
      TextEditingController(text: '50');
  final TextEditingController _notesController = TextEditingController();
  late String _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.categories.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _minutesController.dispose();
    _savingsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      return;
    }
    final duration = int.tryParse(_minutesController.text.trim()) ?? 30;
    final savings = double.tryParse(_savingsController.text.trim()) ?? 0;

    Navigator.of(context).pop(
      _CustomWorkInput(
        title: title,
        categoryId: _selectedCategoryId,
        durationMinutes: duration <= 0 ? 15 : duration,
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
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What did you fix?',
                hintText: 'e.g. Replaced patio latch screw',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedCategoryId,
              decoration: const InputDecoration(labelText: 'Topic'),
              items: widget.categories
                  .map(
                    (category) => DropdownMenuItem<String>(
                      value: category.id,
                      child: Text(category.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategoryId = value);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Duration',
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
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            FilledButton(
              onPressed: _submit,
              child: const Text('Save repair'),
            ),
          ],
        ),
      ),
    );
  }
}
