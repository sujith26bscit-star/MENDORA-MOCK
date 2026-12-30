import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/local_repairs/local_repairs_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _FakeFirestoreRepairService implements LocalRepairService {
  @override
  bool get isFirebaseBacked => true;

  @override
  Future<LocalRepairResult> fetchLocalRepairs({
    String? categoryId,
    String? city,
  }) async {
    return const LocalRepairResult(
      isFromFirebase: true,
      places: [
        LocalRepairPlace(
          id: 'doc-1',
          name: 'Metro Phone Care',
          categoryId: 'mobile',
          rating: 4.9,
          reviewCount: 120,
          distanceKm: 0.6,
          address: '10 Main Street',
          city: 'Central',
          phone: '+1 555 000 1111',
          priceHint: 'From \$29',
          isOpenNow: true,
          hoursLabel: '9 AM – 8 PM',
          verified: true,
          specialties: ['Screen fix', 'Battery'],
        ),
        LocalRepairPlace(
          id: 'doc-2',
          name: 'Prime Auto Works',
          categoryId: 'vehicle',
          rating: 4.7,
          reviewCount: 84,
          distanceKm: 2.3,
          address: '88 Harbor Rd',
          city: 'Westside',
          phone: '+1 555 222 3333',
          priceHint: 'From \$40',
          isOpenNow: true,
          hoursLabel: '8 AM – 7 PM',
          verified: false,
          specialties: ['Battery jump', 'Brakes'],
        ),
      ],
    );
  }

  @override
  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place, {
    String? submittedBy,
  }) async {
    return SubmitLocalRepairResult(place: place, savedToFirebase: true);
  }
}

void main() {
  test('LocalRepairPlace round-trips map serialization and formats distance',
      () {
    final place = LocalRepairPlace.fromMap('id-1', {
      'name': 'Spark Electric',
      'categoryId': 'electrical',
      'rating': 4.8,
      'reviewCount': 50,
      'distanceKm': 0.55,
      'address': '12 Oak St',
      'city': 'Midtown',
      'phone': '+1 555 444 5555',
      'priceHint': 'From \$45',
      'isOpenNow': true,
      'hoursLabel': '8 AM – 6 PM',
      'verified': true,
      'specialties': ['Outlets'],
    });

    expect(place.distanceLabel, '550 m');
    expect(place.toMap()['categoryId'], 'electrical');
  });

  testWidgets('LocalRepairsScreen displays live Firebase badge and filters',
      (tester) async {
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
              id: 'vehicle',
              name: 'Vehicle Repair',
              description: 'Cars',
              icon: 'directions_car',
              colorHex: '#334155',
            ),
          ],
          guides: [],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      localRepairService: _FakeFirestoreRepairService(),
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const LocalRepairsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Firebase'), findsOneWidget);
    expect(find.text('Metro Phone Care'), findsOneWidget);
    expect(find.text('Prime Auto Works'), findsOneWidget);

    await tester.tap(find.text('Vehicle'));
    await tester.pumpAndSettle();

    expect(find.text('Metro Phone Care'), findsNothing);
    expect(find.text('Prime Auto Works'), findsOneWidget);
  });
}
