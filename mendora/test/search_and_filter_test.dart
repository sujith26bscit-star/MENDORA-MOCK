import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/topics/topics_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _TestLocalRepairService implements LocalRepairService {
  @override
  bool get isFirebaseBacked => false;

  @override
  Future<LocalRepairResult> fetchLocalRepairs({
    String? categoryId,
    String? city,
  }) async {
    return const LocalRepairResult(
      isFromFirebase: false,
      places: [
        LocalRepairPlace(
          id: 'p1',
          name: 'Apex Phone Care',
          categoryId: 'mobile',
          rating: 4.9,
          reviewCount: 100,
          distanceKm: 1.0,
          address: '1 Main St',
          city: 'Downtown',
          phone: '+1 555 111 2222',
          priceHint: 'From \$25',
          isOpenNow: true,
          hoursLabel: '9 AM – 7 PM',
          specialties: ['Charging port'],
        ),
        LocalRepairPlace(
          id: 'p2',
          name: 'Night Owl Auto',
          categoryId: 'vehicle',
          rating: 4.6,
          reviewCount: 55,
          distanceKm: 2.5,
          address: '9 Road Ave',
          city: 'Eastside',
          phone: '+1 555 333 4444',
          priceHint: 'From \$40',
          isOpenNow: false,
          hoursLabel: '8 AM – 5 PM',
          specialties: ['Battery jump'],
        ),
      ],
    );
  }

  @override
  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place, {
    String? submittedBy,
  }) async {
    return SubmitLocalRepairResult(place: place, savedToFirebase: false);
  }
}

void main() {
  Future<MendoraProvider> buildProvider() async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(
          categories: [
            RepairCategory(
              id: 'mobile',
              name: 'Mobile Repair',
              description: 'Phone fixes',
              icon: 'smartphone',
              colorHex: '#1565C0',
            ),
            RepairCategory(
              id: 'vehicle',
              name: 'Vehicle Repair',
              description: 'Car fixes',
              icon: 'directions_car',
              colorHex: '#334155',
            ),
          ],
          guides: [
            RepairGuide(
              id: 'g1',
              categoryId: 'mobile',
              title: 'Clean Charging Port',
              summary: 'Fix loose phone cable.',
              difficulty: RepairDifficulty.easy,
              estimatedMinutes: 10,
              estimatedSavings: 65,
              isRecommended: true,
              safetyNote: 'Power off first.',
              tools: ['Toothpick'],
              materials: [],
              steps: [],
            ),
            RepairGuide(
              id: 'g2',
              categoryId: 'vehicle',
              title: 'Jump-Start Car Battery',
              summary: 'Safely boost a dead battery.',
              difficulty: RepairDifficulty.medium,
              estimatedMinutes: 20,
              estimatedSavings: 85,
              isRecommended: true,
              safetyNote: 'Wear gloves.',
              tools: ['Jumper cables'],
              materials: [],
              steps: [],
            ),
          ],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      localRepairService: _TestLocalRepairService(),
    );
    await provider.initialize();
    return provider;
  }

  test('filters guides and local repairs across query and flags', () async {
    final provider = await buildProvider();

    expect(provider.filterGuides(query: 'toothpick').length, 1);
    expect(provider.filterGuides(categoryId: 'vehicle').single.id, 'g2');
    expect(
      provider.filterGuides(difficulty: RepairDifficulty.easy).single.id,
      'g1',
    );
    expect(
      provider.filterLocalRepairs(openNowOnly: true).single.name,
      'Apex Phone Care',
    );
    expect(
      provider.filterLocalRepairs(query: 'battery').single.name,
      'Night Owl Auto',
    );
  });

  testWidgets('TopicsScreen filters guides by search query and category chip',
      (tester) async {
    final provider = await buildProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TopicsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mobile Repair'), findsOneWidget);
    expect(find.text('Vehicle Repair'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Vehicle'));
    await tester.pumpAndSettle();

    expect(find.text('Jump-Start Car Battery'), findsOneWidget);
    expect(find.text('Clean Charging Port'), findsNothing);

    await tester.enterText(find.byType(TextField), 'no-match-xyz');
    await tester.pumpAndSettle();
    expect(find.text('No matching guides'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile Repair'), findsOneWidget);
  });
}
