import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/local_repairs/submit_recommendation_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _FakeSubmitService implements LocalRepairService {
  LocalRepairPlace? lastSubmitted;

  @override
  bool get isFirebaseBacked => true;

  @override
  Future<LocalRepairResult> fetchLocalRepairs({
    String? categoryId,
    String? city,
  }) async {
    return const LocalRepairResult(places: [], isFromFirebase: true);
  }

  @override
  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place, {
    String? submittedBy,
  }) async {
    lastSubmitted = place;
    return SubmitLocalRepairResult(
      place: place,
      savedToFirebase: true,
    );
  }
}

void main() {
  testWidgets('validates and submits new repair recommendation',
      (tester) async {
    final service = _FakeSubmitService();
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(
          categories: [
            RepairCategory(
              id: 'mobile',
              name: 'Mobile Repair',
              description: 'Phones',
              icon: 'smartphone',
              colorHex: '#1565C0',
            ),
            RepairCategory(
              id: 'laptop',
              name: 'Laptop Repair',
              description: 'Laptops',
              icon: 'laptop',
              colorHex: '#1D4ED8',
            ),
          ],
          guides: [],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      localRepairService: service,
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const SubmitRecommendationScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Empty submit shows validation errors.
    await tester.ensureVisible(find.text('Submit Recommendation'));
    await tester.tap(find.text('Submit Recommendation'));
    await tester.pumpAndSettle();

    expect(
      find.text('Please enter the shop or technician name'),
      findsOneWidget,
    );
    expect(find.text('Please enter the street address'), findsOneWidget);

    // Fill valid recommendation details.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Nova Mobile Repair');
    await tester.enterText(fields.at(1), '74 Elm Street');
    await tester.enterText(fields.at(2), 'Downtown');
    await tester.enterText(fields.at(3), 'From \$25');
    await tester.enterText(fields.at(6), 'Screen swap, Battery');
    await tester.pumpAndSettle();

    expect(find.text('Screen swap'), findsOneWidget);
    expect(find.text('Battery'), findsOneWidget);

    await tester.ensureVisible(find.text('Submit Recommendation'));
    await tester.tap(find.text('Submit Recommendation'));
    await tester.pumpAndSettle();

    expect(service.lastSubmitted?.name, 'Nova Mobile Repair');
    expect(service.lastSubmitted?.city, 'Downtown');
    expect(service.lastSubmitted?.specialties, ['Screen swap', 'Battery']);
    expect(provider.localRepairs.first.name, 'Nova Mobile Repair');
  });
}
