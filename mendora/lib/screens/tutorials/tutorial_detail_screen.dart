import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/repair_tutorial.dart';
import '../../providers/mendora_provider.dart';
import '../guide_detail/guide_detail_screen.dart';

class TutorialDetailScreen extends StatefulWidget {
  const TutorialDetailScreen({
    super.key,
    required this.tutorial,
  });

  final RepairTutorial tutorial;

  @override
  State<TutorialDetailScreen> createState() => _TutorialDetailScreenState();
}

class _TutorialDetailScreenState extends State<TutorialDetailScreen> {
  int? _selectedOptionIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final tutorial = widget.tutorial;
    final isCompleted = provider.isTutorialCompleted(tutorial.id);
    final lessonProgress = provider.lessonProgressFor(tutorial);
    final quizPassed = provider.didPassQuiz(tutorial.id);
    final relatedGuides = provider.guidesForCategory(tutorial.categoryId);

    final answeredCorrectly =
        _selectedOptionIndex != null &&
        _selectedOptionIndex == tutorial.correctOptionIndex;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tutorial'),
        actions: [
          if (isCompleted)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(
                Icons.verified_rounded,
                color: AppColors.success,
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
          // Header banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient:
                  isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
              borderRadius: BorderRadius.circular(20),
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
                        IconMapper.fromName(tutorial.icon),
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(42),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${tutorial.level} • ${tutorial.durationMinutes} min',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  tutorial.title,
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
                  tutorial.summary,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.white.withAlpha(225),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: lessonProgress.ratio,
                          minHeight: 7,
                          backgroundColor: Colors.white.withAlpha(55),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${lessonProgress.done}/${lessonProgress.total} lessons'
                      '${quizPassed ? ' • Quiz ✓' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (tutorial.learningOutcomes.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What you\'ll learn',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    ...tutorial.learningOutcomes.map(
                      (outcome) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 17,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                outcome,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: AppConstants.spacingLg),
          Text('Lessons', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),

          ...tutorial.lessons.map(
            (lesson) {
              final lessonDone =
                  provider.isLessonCompleted(tutorial.id, lesson.order);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () =>
                      provider.toggleLessonCompleted(tutorial, lesson.order),
                  child: Container(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    decoration: BoxDecoration(
                      color: lessonDone
                          ? AppColors.success.withAlpha(isDark ? 24 : 10)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: lessonDone
                            ? AppColors.success.withAlpha(140)
                            : theme.colorScheme.outline,
                      ),
                      boxShadow: (isDark || lessonDone)
                          ? null
                          : AppColors.cardShadowLight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: lessonDone
                                    ? AppColors.success
                                    : theme.colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: lessonDone
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      '${lesson.order}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                lesson.title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  decoration: lessonDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          lesson.content,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            height: 1.5,
                          ),
                        ),
                        if (lesson.keyTakeaway != null &&
                            lesson.keyTakeaway!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer
                                  .withAlpha(isDark ? 150 : 190),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.tips_and_updates_outlined,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    lesson.keyTakeaway!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (lesson.warning != null &&
                            lesson.warning!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withAlpha(24),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.warning.withAlpha(90),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.health_and_safety_outlined,
                                  size: 16,
                                  color: AppColors.warning,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    lesson.warning!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          if (tutorial.quizQuestion.isNotEmpty &&
              tutorial.quizOptions.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Text('Quick Knowledge Check', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _selectedOptionIndex == null
                      ? theme.colorScheme.outline
                      : (answeredCorrectly
                          ? AppColors.success
                          : AppColors.danger),
                  width: _selectedOptionIndex == null ? 1 : 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tutorial.quizQuestion,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(tutorial.quizOptions.length, (index) {
                    final selected = _selectedOptionIndex == index;
                    final isRight = index == tutorial.correctOptionIndex;
                    Color borderColor = theme.colorScheme.outline;
                    Color bgColor = theme.colorScheme.surface;

                    if (_selectedOptionIndex != null) {
                      if (isRight) {
                        borderColor = AppColors.success;
                        bgColor = AppColors.success.withAlpha(22);
                      } else if (selected) {
                        borderColor = AppColors.danger;
                        bgColor = AppColors.danger.withAlpha(18);
                      }
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() => _selectedOptionIndex = index);
                          provider.recordQuizResult(
                            tutorial.id,
                            index == tutorial.correctOptionIndex,
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tutorial.quizOptions[index],
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (_selectedOptionIndex != null && isRight)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 19,
                                  color: AppColors.success,
                                )
                              else if (selected && !isRight)
                                const Icon(
                                  Icons.cancel_rounded,
                                  size: 19,
                                  color: AppColors.danger,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  if (_selectedOptionIndex != null &&
                      tutorial.quizExplanation.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      answeredCorrectly
                          ? 'Correct! ${tutorial.quizExplanation}'
                          : 'Not quite — ${tutorial.quizExplanation}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: answeredCorrectly
                            ? AppColors.success
                            : AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (relatedGuides.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingLg),
            Text('Practice with a guide', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.handyman_rounded,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                title: Text(relatedGuides.first.title),
                subtitle: Text(
                  '${relatedGuides.first.difficulty.label} • '
                  '${relatedGuides.first.estimatedMinutes} min',
                ),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          GuideDetailScreen(guideId: relatedGuides.first.id),
                    ),
                  );
                },
              ),
            ),
          ],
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
          ),
          child: FilledButton.icon(
            onPressed: () async {
              await provider.toggleTutorialCompleted(tutorial.id);
              if (!context.mounted) {
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isCompleted
                        ? 'Tutorial marked incomplete.'
                        : 'Great work! Completed "${tutorial.title}".',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: isCompleted
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                  )
                : null,
            icon: Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.school_outlined,
            ),
            label: Text(
              isCompleted ? 'Completed (Tap to Undo)' : 'Mark Tutorial Complete',
            ),
          ),
        ),
      ),
    );
  }
}
