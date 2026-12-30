import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/app.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/widgets/common/mendora_logo.dart';

void main() {
  testWidgets('displays animated splash screen and transitions to home shell',
      (tester) async {
    final catalog = GuideCatalog(
      categories: const [
        RepairCategory(
          id: 'plumbing',
          name: 'Plumbing',
          description: 'Leaks and faucets.',
          icon: 'plumbing',
          colorHex: '#1565C0',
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
          steps: [],
        ),
      ],
    );

    final provider = MendoraProvider(
      guideRepository: GuideRepository(preloaded: catalog),
      workLogService: InMemoryWorkLogService(),
    );
    await provider.initialize();

    await tester.pumpWidget(MendoraApp(provider: provider, showSplash: true));
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.byType(MendoraLogo), findsOneWidget);
    expect(find.text('Mendora'), findsOneWidget);
    expect(
      find.text('Smart repair guidance & progress tracker'),
      findsOneWidget,
    );

    // Finish splash duration and route fade transition.
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.text('Stop a Dripping Faucet'), findsOneWidget);
  });
}
