import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_tutorial.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/tutorials/tutorials_screen.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/tutorial_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('opens tutorial, answers quiz, and marks complete',
      (tester) async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      tutorialRepository: TutorialRepository(
        preloaded: const [
          RepairTutorial(
            id: 'basics-toolkit',
            categoryId: 'basics',
            title: 'Essential Repair Toolkit',
            summary: 'Learn the core hand tools.',
            level: 'Beginner',
            durationMinutes: 6,
            icon: 'handyman',
            colorHex: '#1565C0',
            learningOutcomes: ['Choose the right screwdriver'],
            lessons: [
              TutorialLesson(
                order: 1,
                title: 'Match driver tip',
                content: 'Always seat the driver straight down.',
                keyTakeaway: 'Use PH2 for most household screws.',
              ),
            ],
            quizQuestion: 'Why do screws strip?',
            quizOptions: ['Wrong tip size', 'Turning slowly'],
            correctOptionIndex: 0,
            quizExplanation: 'A poor fit shears the edges.',
          ),
        ],
      ),
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TutorialsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0/1 done'), findsOneWidget);
    expect(find.text('Essential Repair Toolkit'), findsOneWidget);

    await tester.tap(find.text('Essential Repair Toolkit'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Wrong tip size'));
    await tester.tap(find.text('Wrong tip size'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Correct!'), findsOneWidget);

    await tester.tap(find.text('Mark Tutorial Complete'));
    await tester.pumpAndSettle();
    expect(provider.isTutorialCompleted('basics-toolkit'), isTrue);
    expect(find.text('Completed (Tap to Undo)'), findsOneWidget);
  });
}
