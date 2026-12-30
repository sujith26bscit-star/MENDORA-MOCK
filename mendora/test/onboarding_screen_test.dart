import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/onboarding/onboarding_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

void main() {
  Future<MendoraProvider> buildProvider() async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(
          categories: [
            RepairCategory(
              id: 'plumbing',
              name: 'Plumbing',
              description: 'Leaks and faucets.',
              icon: 'plumbing',
              colorHex: '#1565C0',
            ),
          ],
          guides: [
            RepairGuide(
              id: 'fix-faucet',
              categoryId: 'plumbing',
              title: 'Stop a Dripping Faucet',
              summary: 'Replace a worn washer quickly.',
              difficulty: RepairDifficulty.easy,
              estimatedMinutes: 30,
              estimatedSavings: 95,
              isRecommended: true,
              safetyNote: 'Shut off water first.',
              tools: ['Wrench'],
              materials: ['Washer'],
              steps: [],
            ),
          ],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
    );
    await provider.initialize();
    return provider;
  }

  testWidgets('navigates all three onboarding screens and finishes',
      (tester) async {
    final provider = await buildProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Smart Repair\nRecommendations'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step-by-Step\nTopic Guidance'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Track Every\nCompleted Fix'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(provider.hasSeenOnboarding, isTrue);
    expect(find.text('Create your account'), findsOneWidget);
  });
}
