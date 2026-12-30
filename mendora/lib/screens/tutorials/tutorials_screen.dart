import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/repair_tutorial.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import 'tutorial_detail_screen.dart';

class TutorialsScreen extends StatefulWidget {
  const TutorialsScreen({super.key});

  @override
  State<TutorialsScreen> createState() => _TutorialsScreenState();
}

class _TutorialsScreenState extends State<TutorialsScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final tutorials = provider.tutorials;
    final completedCount = provider.completedTutorialsCount;
    final progress =
        tutorials.isEmpty ? 0.0 : (completedCount / tutorials.length).clamp(0.0, 1.0);

    final filtered = _selectedCategory == null
        ? tutorials
        : tutorials.where((t) => t.categoryId == _selectedCategory).toList();

    final availableCategories = <String>{
      for (final item in tutorials) item.categoryId,
    }.toList();

    String labelForCategory(String id) {
      if (id == 'basics') {
        return 'Basics';
      }
      final cat = provider.categoryById(id);
      if (cat != null) {
        return cat.name.split(' ').first;
      }
      return id[0].toUpperCase() + id.substring(1);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tutorials & Learning'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          // Blue gradient Learning Hub progress hero card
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(36),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.school_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'MENDORA LEARNING HUB',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Build real repair skills',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Short visual lessons with safety tips and quick knowledge checks.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withAlpha(220),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: Colors.white.withAlpha(55),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$completedCount/${tutorials.length} done',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (availableCategories.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = null),
                  ),
                  const SizedBox(width: 8),
                  ...availableCategories.map(
                    (id) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(labelForCategory(id)),
                        selected: _selectedCategory == id,
                        onSelected: (selected) => setState(
                          () => _selectedCategory = selected ? id : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: EmptyStateView(
                icon: Icons.menu_book_outlined,
                title: 'No tutorials found',
                message: 'Pick another category filter to view all lessons.',
              ),
            )
          else
            ...filtered.map(
              (tutorial) {
                final lp = provider.lessonProgressFor(tutorial);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TutorialCard(
                    tutorial: tutorial,
                    isCompleted: provider.isTutorialCompleted(tutorial.id),
                    lessonsDone: lp.done,
                    lessonRatio: lp.ratio,
                    quizPassed: provider.didPassQuiz(tutorial.id),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TutorialDetailScreen(tutorial: tutorial),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _TutorialCard extends StatelessWidget {
  const _TutorialCard({
    required this.tutorial,
    required this.isCompleted,
    required this.lessonsDone,
    required this.lessonRatio,
    required this.quizPassed,
    required this.onTap,
  });

  final RepairTutorial tutorial;
  final bool isCompleted;
  final int lessonsDone;
  final double lessonRatio;
  final bool quizPassed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AppColors.fromHex(tutorial.colorHex);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? AppColors.success.withAlpha(140)
              : theme.colorScheme.outline,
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
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withAlpha(isDark ? 60 : 22),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withAlpha(42)),
                  ),
                  child: Icon(
                    IconMapper.fromName(tutorial.icon),
                    color: isDark ? Colors.white : accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withAlpha(isDark ? 45 : 18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tutorial.level,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFF93C5FD)
                                    : accent,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success.withAlpha(22),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: AppColors.success,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Completed',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tutorial.title,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tutorial.summary,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${tutorial.durationMinutes} min read',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.menu_book_outlined,
                            size: 14,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${tutorial.lessons.length} lessons • Quiz',
                            style: theme.textTheme.bodySmall,
                          ),
                          if (quizPassed) ...[
                            const Spacer(),
                            Text(
                              'Quiz ✓',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (lessonsDone > 0 && !isCompleted) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: lessonRatio,
                                  minHeight: 6,
                                  backgroundColor:
                                      theme.colorScheme.primaryContainer,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$lessonsDone/${tutorial.lessons.length}',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
