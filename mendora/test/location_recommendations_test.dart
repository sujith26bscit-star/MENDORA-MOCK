import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/local_repairs/local_repairs_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/location_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _FakeLocationService implements LocationService {
  @override
  Future<LocationResult> getCurrentLocation() async {
    return const LocationResult(
      coordinates: UserCoordinates(latitude: 30.2680, longitude: -97.7430),
    );
  }
}

class _CoordsRepairService implements LocalRepairService {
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
          id: 'far',
          name: 'Far Auto Shop',
          categoryId: 'vehicle',
          rating: 4.9,
          reviewCount: 90,
          distanceKm: 12.0,
          address: '99 Highway Rd',
          city: 'Northside',
          phone: '+1 555 000 9999',
          priceHint: 'From \$45',
          isOpenNow: true,
          hoursLabel: '8 AM – 7 PM',
          latitude: 30.3500,
          longitude: -97.7430,
        ),
        LocalRepairPlace(
          id: 'near',
          name: 'Close Mobile Lab',
          categoryId: 'mobile',
          rating: 4.7,
          reviewCount: 60,
          distanceKm: 5.0,
          address: '10 Center St',
          city: 'Downtown',
          phone: '+1 555 111 2222',
          priceHint: 'From \$25',
          isOpenNow: true,
          hoursLabel: '9 AM – 8 PM',
          latitude: 30.2700,
          longitude: -97.7430,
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
  test('Haversine distance computes accurate great-circle kilometers', () {
    final km = LocationService.distanceKmBetween(
      startLat: 30.2680,
      startLng: -97.7430,
      endLat: 30.2770,
      endLng: -97.7430,
    );
    expect(km, closeTo(1.0, 0.05));
  });

  testWidgets('GPS button sorts nearest shops first and filters by radius',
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
      localRepairService: _CoordsRepairService(),
      locationService: _FakeLocationService(),
    );
    await provider.initialize();

    expect(provider.localRepairs.first.name, 'Far Auto Shop');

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

    await tester.tap(find.text('Use GPS'));
    await tester.pumpAndSettle();

    expect(provider.localRepairs.first.name, 'Close Mobile Lab');
    expect(provider.localRepairs.first.distanceKm, lessThan(1.0));
    expect(find.textContaining('Sorted nearest first'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '2 km'));
    await tester.pumpAndSettle();

    expect(find.text('Close Mobile Lab'), findsOneWidget);
    expect(find.text('Far Auto Shop'), findsNothing);
  });
}
