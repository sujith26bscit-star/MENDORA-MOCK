import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/models/repair_tutorial.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/tracker/work_tracker_screen.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/tutorial_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('tracks lesson progress, quiz results, mastery, and skill rank',
      (tester) async {
    final tutorial = const RepairTutorial(
      id: 'mobile-diagnostics',
      categoryId: 'mobile',
      title: 'Smartphone Troubleshooting',
      summary: 'Learn mobile diagnostics.',
      level: 'Beginner',
      durationMinutes: 8,
      icon: 'smartphone',
      colorHex: '#1565C0',
      learningOutcomes: ['Rule out lint'],
      lessons: [
        TutorialLesson(
          order: 1,
          title: 'Check cable',
          content: 'Try another cable first.',
        ),
        TutorialLesson(
          order: 2,
          title: 'Manage heat',
          content: 'Avoid charging under pillows.',
        ),
      ],
      quizQuestion: 'First check?',
      quizOptions: ['Cable & lint', 'Motherboard'],
      correctOptionIndex: 0,
      quizExplanation: 'Always check simple causes first.',
    );

    const guide = RepairGuide(
      id: 'g1',
      categoryId: 'mobile',
      title: 'Clean Charging Port',
      summary: 'Clear lint.',
      difficulty: RepairDifficulty.easy,
      estimatedMinutes: 10,
      estimatedSavings: 65,
      isRecommended: true,
      safetyNote: 'Power off.',
      tools: ['Toothpick'],
      materials: [],
      steps: [],
    );

    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(
          categories: [
            RepairCategory(
              id: 'mobile',
              name: 'Mobile Repair',
              description: 'Phone fixes.',
              icon: 'smartphone',
              colorHex: '#1565C0',
            ),
          ],
          guides: [guide],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      tutorialRepository: TutorialRepository(preloaded: [tutorial]),
    );
    await provider.initialize();

    expect(provider.skillRank, 'New Fixer');
    await provider.toggleLessonCompleted(tutorial, 1);
    expect(provider.lessonProgressFor(tutorial).done, 1);
    expect(provider.isTutorialCompleted(tutorial.id), isFalse);

    await provider.toggleLessonCompleted(tutorial, 2);
    expect(provider.isTutorialCompleted(tutorial.id), isTrue);

    await provider.recordQuizResult(tutorial.id, true);
    await provider.completeGuide(
      guide: guide,
      durationMinutes: 10,
      estimatedSavings: 65,
    );

    expect(provider.skillRank, 'Apprentice');
    expect(provider.quizzesPassedCount, 1);
    expect(provider.overallProgressRatio, 1.0);

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const WorkTrackerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Learning (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Apprentice'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Topic mastery'), findsOneWidget);
    expect(find.text('Tutorial ✓'), findsOneWidget);
  });
}
