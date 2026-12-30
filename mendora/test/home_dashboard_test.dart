import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/home/home_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('renders categories grid, top pick, and filters recommendations',
      (tester) async {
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
            RepairCategory(
              id: 'tech',
              name: 'Tech & Devices',
              description: 'Ports and cables.',
              icon: 'devices',
              colorHex: '#1D4ED8',
            ),
          ],
          guides: [
            RepairGuide(
              id: 'fix-faucet',
              categoryId: 'plumbing',
              title: 'Stop a Dripping Faucet',
              summary: 'Replace a worn washer.',
              difficulty: RepairDifficulty.easy,
              estimatedMinutes: 35,
              estimatedSavings: 95,
              isRecommended: true,
              safetyNote: 'Turn off water.',
              tools: ['Wrench'],
              materials: ['Washer'],
              steps: [],
            ),
            RepairGuide(
              id: 'clean-port',
              categoryId: 'tech',
              title: 'Clean Charging Port',
              summary: 'Clear pocket lint.',
              difficulty: RepairDifficulty.easy,
              estimatedMinutes: 10,
              estimatedSavings: 65,
              isRecommended: true,
              safetyNote: 'Power off first.',
              tools: ['Toothpick'],
              materials: [],
              steps: [],
            ),
          ],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: HomeScreen(
            onOpenTopicsTab: () {},
            onOpenTrackerTab: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Plumbing'), findsOneWidget);
    expect(find.text('Tech'), findsOneWidget);
    expect(find.text('TOP PICK FOR YOU'), findsOneWidget);
    expect(find.text('Clean Charging Port'), findsOneWidget);

    await tester.tap(find.text('Saved (0)'));
    await tester.pumpAndSettle();
    expect(find.text('No saved guides yet'), findsOneWidget);

    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(find.text('TOP PICK FOR YOU'), findsOneWidget);
  });
}
