import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/models/active_repair.dart';
import 'package:mendora/models/completed_work.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/services/recommendation_service.dart';

RepairGuide _makeGuide({
  required String id,
  required String categoryId,
  bool isRecommended = false,
  RepairDifficulty difficulty = RepairDifficulty.easy,
  int estimatedMinutes = 20,
  double estimatedSavings = 50,
}) {
  return RepairGuide(
    id: id,
    categoryId: categoryId,
    title: id,
    summary: 'Summary for $id',
    difficulty: difficulty,
    estimatedMinutes: estimatedMinutes,
    estimatedSavings: estimatedSavings,
    isRecommended: isRecommended,
    safetyNote: '',
    tools: const [],
    materials: const [],
    steps: const [],
  );
}

void main() {
  const service = RecommendationService();

  test('prioritizes focus topics and excludes in-progress guides', () {
    final guides = [
      _makeGuide(id: 'a', categoryId: 'plumbing', isRecommended: true),
      _makeGuide(id: 'b', categoryId: 'bikes', isRecommended: false),
      _makeGuide(id: 'c', categoryId: 'tech', isRecommended: true),
    ];

    final ranked = service.rankRecommendations(
      guides: guides,
      focusTopics: {'bikes'},
      bookmarkedGuideIds: const {},
      activeRepairs: {
        'a': ActiveRepair(
          guideId: 'a',
          completedSteps: const {1},
          updatedAt: DateTime(2026, 3, 1),
        ),
      },
      completedWorks: const [],
    );

    expect(ranked.map((g) => g.id).toList(), ['b', 'c']);
  });

  test('deprioritizes completed guides below fresh ones', () {
    final guides = [
      _makeGuide(id: 'done', categoryId: 'plumbing', isRecommended: true),
      _makeGuide(id: 'fresh', categoryId: 'walls', isRecommended: false),
    ];

    final ranked = service.rankRecommendations(
      guides: guides,
      focusTopics: {'plumbing'},
      bookmarkedGuideIds: const {},
      activeRepairs: const {},
      completedWorks: [
        CompletedWork(
          id: 1,
          guideId: 'done',
          title: 'done',
          categoryId: 'plumbing',
          durationMinutes: 20,
          estimatedSavings: 50,
          completedAt: DateTime(2026, 3, 2),
        ),
      ],
    );

    expect(ranked.first.id, 'fresh');
  });
}
