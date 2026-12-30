import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/models/app_notification.dart';
import 'package:mendora/models/local_repair_place.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_comment.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/models/repair_step.dart';
import 'package:mendora/models/repair_tutorial.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/local_repair_service.dart';
import 'package:mendora/services/notification_service.dart';
import 'package:mendora/services/tutorial_repository.dart';
import 'package:mendora/services/work_log_service.dart';

void main() {
  test('end-to-end Mendora feature smoke test', () async {
    const mobile = RepairCategory(
      id: 'mobile',
      name: 'Mobile Repair',
      description: 'Phones',
      icon: 'smartphone',
      colorHex: '#1565C0',
    );
    const guide = RepairGuide(
      id: 'clean-port',
      categoryId: 'mobile',
      title: 'Clean Charging Port',
      summary: 'Remove pocket lint safely.',
      difficulty: RepairDifficulty.easy,
      estimatedMinutes: 10,
      estimatedSavings: 65,
      isRecommended: true,
      safetyNote: 'Power off first.',
      tools: ['Toothpick'],
      materials: [],
      steps: [
        RepairStep(order: 1, title: 'Power off', instruction: 'Shut down.'),
        RepairStep(order: 2, title: 'Clean', instruction: 'Scrape gently.'),
      ],
    );
    const tutorial = RepairTutorial(
      id: 'mob-101',
      categoryId: 'mobile',
      title: 'Phone Care Basics',
      summary: 'Battery & port care.',
      level: 'Beginner',
      durationMinutes: 5,
      icon: 'smartphone',
      colorHex: '#1565C0',
      learningOutcomes: ['Avoid lint buildup'],
      lessons: [
        TutorialLesson(order: 1, title: 'Lint check', content: 'Use wood.'),
      ],
      quizQuestion: 'Safe tool?',
      quizOptions: ['Wooden toothpick', 'Metal pin'],
      correctOptionIndex: 0,
      quizExplanation: 'Non-conductive tools protect pins.',
    );

    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [mobile], guides: [guide]),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      tutorialRepository: TutorialRepository(preloaded: const [tutorial]),
      notificationService: InMemoryNotificationService(seedDefaults: true),
      localRepairService: const SampleLocalRepairService(),
    );

    await provider.initialize();

    // O(1) lookup maps & memoized recommendation cache
    expect(provider.categoryById('mobile')?.name, 'Mobile Repair');
    expect(provider.guideById('clean-port')?.title, 'Clean Charging Port');
    expect(provider.recommendedGuides.single.id, 'clean-port');

    // Onboarding & registration
    await provider.completeOnboarding();
    await provider.registerUser(
      name: 'Alex Morgan',
      email: 'alex@mendora.app',
      phone: '+1 555 010 2020',
    );
    expect(provider.hasSeenOnboarding, isTrue);
    expect(provider.isRegistered, isTrue);

    // Search & filter
    expect(provider.filterGuides(query: 'toothpick').length, 1);
    expect(provider.filterLocalRepairs(categoryId: 'mobile').length, 2);

    // Submit recommendation
    await provider.submitLocalRepair(
      const LocalRepairPlace(
        id: 'new-shop',
        name: 'Quick Mobile Studio',
        categoryId: 'mobile',
        rating: 5.0,
        reviewCount: 1,
        distanceKm: 0.9,
        address: '101 Center Ave',
        city: 'Downtown',
        phone: '+1 555 999 0000',
        priceHint: 'From \$20',
        isOpenNow: true,
        hoursLabel: '9 AM – 8 PM',
      ),
    );
    expect(provider.localRepairs.first.name, 'Quick Mobile Studio');

    // Favourites, ratings & comments
    await provider.toggleBookmark('clean-port');
    await provider.toggleFavoriteLocalRepair('new-shop');
    expect(provider.totalFavoritesCount, 2);

    await provider.rateItem(
      targetType: CommentTargetType.guide,
      targetId: 'clean-port',
      stars: 5,
    );
    await provider.addComment(
      targetType: CommentTargetType.guide,
      targetId: 'clean-port',
      targetTitle: 'Clean Charging Port',
      body: 'Worked instantly!',
      rating: 5,
    );
    expect(provider.effectiveRatingForGuide('clean-port').rating, 5.0);

    // Learning progress & repair completion
    await provider.toggleLessonCompleted(tutorial, 1);
    await provider.recordQuizResult('mob-101', true);
    expect(provider.isTutorialCompleted('mob-101'), isTrue);

    await provider.toggleStep('clean-port', 1);
    expect(provider.activeCount, 1);
    await provider.completeGuide(
      guide: guide,
      durationMinutes: 12,
      estimatedSavings: 65,
    );
    expect(provider.activeCount, 0);
    expect(provider.completedCount, 1);
    expect(provider.skillRank, 'Apprentice');

    // Notifications & admin analytics
    await provider.pushLocalNotification(
      title: 'Test Milestone',
      body: 'Everything verified!',
      type: NotificationType.milestone,
    );
    expect(provider.unreadNotificationsCount, greaterThan(0));
    await provider.markAllNotificationsRead();
    expect(provider.unreadNotificationsCount, 0);

    final stats = provider.computeAdminStatistics();
    expect(stats.totalRecommendations, provider.localRepairs.length);
    expect(stats.totalComments, 1);
  });
}
