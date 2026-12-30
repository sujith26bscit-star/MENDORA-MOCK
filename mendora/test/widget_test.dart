import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/app.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/models/repair_step.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';

void main() {
  testWidgets('renders Mendora shell and navigates across tabs', (tester) async {
    final catalog = GuideCatalog(
      categories: const [
        RepairCategory(
          id: 'plumbing',
          name: 'Plumbing',
          description: 'Leaks, clogs, and faucets.',
          icon: 'plumbing',
          colorHex: '#1F6F8B',
        ),
      ],
      guides: const [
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
          steps: [
            RepairStep(
              order: 1,
              title: 'Shut off valve',
              instruction: 'Turn supply valves clockwise.',
            ),
          ],
        ),
      ],
    );

    final provider = MendoraProvider(
      guideRepository: GuideRepository(preloaded: catalog),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
    );
    await provider.initialize();

    await tester.pumpWidget(
      MendoraApp(provider: provider, showSplash: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mendora'), findsOneWidget);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.text('Stop a Dripping Faucet'), findsOneWidget);

    await tester.tap(find.text('Topics'));
    await tester.pumpAndSettle();
    expect(find.text('Repair Topics'), findsOneWidget);

    await tester.tap(find.text('Work Log'));
    await tester.pumpAndSettle();
    expect(find.text('No repairs in progress'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Theme mode'), findsOneWidget);
  });
}
