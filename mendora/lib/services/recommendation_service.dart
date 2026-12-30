import '../models/active_repair.dart';
import '../models/completed_work.dart';
import '../models/repair_guide.dart';

class RecommendationService {
  const RecommendationService();

  /// Ranks repair guides for the Home recommendations feed based on:
  /// - user focus topics
  /// - bookmarked status
  /// - curated quick-win / recommended flag
  /// - easy difficulty & shorter duration
  /// - deprioritizing already-completed guides unless no others remain
  List<RepairGuide> rankRecommendations({
    required List<RepairGuide> guides,
    required Set<String> focusTopics,
    required Set<String> bookmarkedGuideIds,
    required Map<String, ActiveRepair> activeRepairs,
    required List<CompletedWork> completedWorks,
    int limit = 5,
  }) {
    final completedIds = completedWorks
        .map((item) => item.guideId)
        .whereType<String>()
        .toSet();

    final scored = <_ScoredGuide>[];
    for (final guide in guides) {
      // Guides already in progress appear in the dedicated "Continue" section.
      if (activeRepairs.containsKey(guide.id)) {
        continue;
      }

      var score = 0;
      if (focusTopics.contains(guide.categoryId)) {
        score += 40;
      }
      if (bookmarkedGuideIds.contains(guide.id)) {
        score += 30;
      }
      if (guide.isRecommended) {
        score += 20;
      }
      if (guide.difficulty == RepairDifficulty.easy) {
        score += 12;
      } else if (guide.difficulty == RepairDifficulty.medium) {
        score += 6;
      }
      if (guide.estimatedMinutes <= 25) {
        score += 8;
      }
      if (guide.estimatedSavings >= 80) {
        score += 6;
      }
      if (completedIds.contains(guide.id)) {
        score -= 50;
      }

      scored.add(_ScoredGuide(guide: guide, score: score));
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) {
        return byScore;
      }
      return a.guide.estimatedMinutes.compareTo(b.guide.estimatedMinutes);
    });

    return scored.take(limit).map((entry) => entry.guide).toList();
  }
}

class _ScoredGuide {
  const _ScoredGuide({required this.guide, required this.score});

  final RepairGuide guide;
  final int score;
}
