import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/favourites/favourites_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _TestLocalService implements LocalRepairService {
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
          id: 'shop-1',
          name: 'Pulse Mobile Lab',
          categoryId: 'mobile',
          rating: 4.9,
          reviewCount: 200,
          distanceKm: 0.8,
          address: '42 Market St',
          city: 'Downtown',
          phone: '+1 555 204 8810',
          priceHint: 'From \$25',
          isOpenNow: true,
          hoursLabel: '9 AM – 8 PM',
          verified: true,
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
  testWidgets('displays saved guides and local repair pros and supports undo',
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
          ],
          guides: [
            RepairGuide(
              id: 'g1',
              categoryId: 'mobile',
              title: 'Clean Charging Port',
              summary: 'Fix loose cable.',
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
      localRepairService: _TestLocalService(),
    );
    await provider.initialize();
    await provider.toggleBookmark('g1');
    await provider.toggleFavoriteLocalRepair('shop-1');

    expect(provider.totalFavoritesCount, 2);

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FavouritesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guides (1)'), findsOneWidget);
    expect(find.text('Local Pros (1)'), findsOneWidget);
    expect(find.text('Clean Charging Port'), findsOneWidget);

    await tester.tap(find.text('Local Pros (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Pulse Mobile Lab'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove from favourites'));
    await tester.pumpAndSettle();
    expect(provider.isFavoriteLocalRepair('shop-1'), isFalse);
    expect(find.text('No favourite repair pros yet'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(provider.isFavoriteLocalRepair('shop-1'), isTrue);
    expect(find.text('Pulse Mobile Lab'), findsOneWidget);
  });
}
