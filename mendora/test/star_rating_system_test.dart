import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_comment.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/widgets/common/star_rating_bar.dart';

class _RatingTestLocalService implements LocalRepairService {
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
          id: 'shop-a',
          name: 'Top Rated Mobile',
          categoryId: 'mobile',
          rating: 4.8,
          reviewCount: 4,
          distanceKm: 1.0,
          address: '1 Main St',
          city: 'Central',
          phone: '+1 555 111 2222',
          priceHint: 'From \$25',
          isOpenNow: true,
          hoursLabel: '9 AM – 7 PM',
        ),
        LocalRepairPlace(
          id: 'shop-b',
          name: 'Budget Fix',
          categoryId: 'mobile',
          rating: 3.9,
          reviewCount: 10,
          distanceKm: 2.0,
          address: '2 Side St',
          city: 'Central',
          phone: '+1 555 333 4444',
          priceHint: 'From \$15',
          isOpenNow: true,
          hoursLabel: '10 AM – 6 PM',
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
  test('blends user star rating and filters by minimum rating', () async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      localRepairService: _RatingTestLocalService(),
    );
    await provider.initialize();

    expect(provider.filterLocalRepairs(minRating: 4.5).length, 1);

    await provider.rateItem(
      targetType: CommentTargetType.localRepair,
      targetId: 'shop-a',
      stars: 2,
    );

    final updated = provider.effectiveRatingForPlace(
      provider.localRepairs.first,
    );
    expect(updated.count, 5);
    expect(updated.rating, closeTo((4.8 * 4 + 2) / 5, 0.01));

    await provider.clearRating(CommentTargetType.localRepair, 'shop-a');
    expect(
      provider.userRatingFor(CommentTargetType.localRepair, 'shop-a'),
      isNull,
    );
  });

  testWidgets('StarRatingBar handles interactive star selection and label',
      (tester) async {
    var selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return StarRatingBar(
                rating: selected.toDouble(),
                showLabel: true,
                onRatingChanged: (stars) => setState(() => selected = stars),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Rate 4 stars'));
    await tester.pumpAndSettle();

    expect(selected, 4);
    expect(find.text('Very good'), findsOneWidget);
  });
}
