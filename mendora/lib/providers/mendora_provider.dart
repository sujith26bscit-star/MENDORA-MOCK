import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/active_repair.dart';
import '../models/app_notification.dart';
import '../models/completed_work.dart';
import '../models/local_repair_place.dart';
import '../models/repair_category.dart';
import '../models/repair_comment.dart';
import '../models/repair_guide.dart';
import '../models/repair_tutorial.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import '../services/comment_service.dart';
import '../services/firebase_sync_service.dart';
import '../services/guide_repository.dart';
import '../services/local_repair_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/recommendation_service.dart';
import '../services/storage_service.dart';
import '../services/tutorial_repository.dart';
import '../services/work_log_service.dart';

class MendoraProvider extends ChangeNotifier {
  MendoraProvider({
    GuideRepository? guideRepository,
    WorkLogService? workLogService,
    RecommendationService? recommendationService,
    AuthService? authService,
    LocalRepairService? localRepairService,
    LocationService? locationService,
    CommentService? commentService,
    TutorialRepository? tutorialRepository,
    NotificationService? notificationService,
    StorageService? storageService,
    FirebaseSyncService? syncService,
  })  : _guideRepository = guideRepository ?? GuideRepository(),
        _workLogService = workLogService ?? SqliteWorkLogService(),
        _recommendationService =
            recommendationService ?? const RecommendationService(),
        _authService = authService ?? const UnconfiguredAuthService(),
        _localRepairService =
            localRepairService ?? const SampleLocalRepairService(),
        _locationService = locationService ?? const GeolocatorLocationService(),
        _commentService = commentService ?? SqliteCommentService(),
        _tutorialRepository = tutorialRepository ?? TutorialRepository(),
        _notificationService =
            notificationService ?? InMemoryNotificationService(),
        _storageService = storageService ?? const NoOpStorageService(),
        _syncService = syncService ?? const NoOpFirebaseSyncService();

  static const String _themeModeKey = 'theme_mode';
  static const String _onboardingKey = 'has_seen_onboarding';
  static const String _userProfileKey = 'user_profile';
  static const String _userLocalRepairsKey = 'user_submitted_local_repairs';
  static const String _favoriteLocalRepairsKey = 'favorite_local_repair_ids';
  static const String _userRatingsKey = 'user_ratings_json';
  static const String _completedTutorialsKey = 'completed_tutorial_ids';
  static const String _completedLessonsKey = 'completed_lesson_keys';
  static const String _quizResultsKey = 'tutorial_quiz_results';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _tipsTopicKey = 'topic_mendora_tips';

  final GuideRepository _guideRepository;
  final WorkLogService _workLogService;
  final RecommendationService _recommendationService;
  final AuthService _authService;
  final LocalRepairService _localRepairService;
  final LocationService _locationService;
  final CommentService _commentService;
  final TutorialRepository _tutorialRepository;
  final NotificationService _notificationService;
  final StorageService _storageService;
  final FirebaseSyncService _syncService;
  StreamSubscription<AppNotification>? _notificationSub;
  bool _isSyncing = false;
  DateTime? _lastSyncedAt;

  bool _isLoading = true;
  String? _errorMessage;

  List<RepairCategory> _categories = const [];
  Map<String, RepairCategory> _categoryByIdMap = const {};
  List<RepairGuide> _guides = const [];
  Map<String, RepairGuide> _guideByIdMap = const {};
  int _recommendationsVersion = 0;
  int _cachedRecommendationsVersion = -1;
  List<RepairGuide> _cachedRecommendations = const [];
  List<RepairTutorial> _tutorials = const [];
  final Set<String> _completedTutorialIds = {};
  final Set<String> _completedLessonKeys = {};
  final Map<String, bool> _quizPassedMap = {};
  List<AppNotification> _notifications = [];
  bool _notificationsEnabled = true;
  bool _tipsTopicSubscribed = true;
  final Map<String, ActiveRepair> _activeRepairs = {};
  List<CompletedWork> _completedWorks = [];
  final Set<String> _bookmarkedGuideIds = {};
  final Set<String> _favoriteLocalRepairIds = {};
  final Map<String, int> _userRatings = {};
  final Set<String> _focusTopics = {};
  ThemeMode _themeMode = ThemeMode.system;
  bool _hasSeenOnboarding = false;
  UserProfile? _userProfile;
  List<LocalRepairPlace> _localRepairs = const [];
  List<LocalRepairPlace> _userSubmittedRepairs = [];
  List<RepairComment> _comments = [];
  bool _isLocalRepairsLoading = false;
  bool _isLocalRepairsFromFirebase = false;
  String? _localRepairsNotice;
  UserCoordinates? _userLocation;
  bool _isLocating = false;
  String? _locationError;
  double? _maxRadiusKm;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<RepairCategory> get categories => _categories;
  List<RepairGuide> get guides => _guides;
  List<RepairTutorial> get tutorials => List.unmodifiable(_tutorials);
  Set<String> get completedTutorialIds =>
      Set.unmodifiable(_completedTutorialIds);
  int get completedTutorialsCount => _completedTutorialIds.length;
  int get completedLessonsCount => _completedLessonKeys.length;
  int get totalLessonsCount =>
      _tutorials.fold<int>(0, (sum, t) => sum + t.lessons.length);
  int get quizzesPassedCount =>
      _quizPassedMap.values.where((passed) => passed).length;
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationsCount =>
      _notifications.where((item) => !item.isRead).length;
  bool get isFirebaseMessagingActive =>
      _notificationService.isFirebaseMessagingActive;
  bool get isCloudSyncActive => _syncService.isCloudSyncActive;
  bool get isFirebaseStorageActive => _storageService.isFirebaseStorageActive;
  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get fcmDeviceToken => _notificationService.deviceToken;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get tipsTopicSubscribed => _tipsTopicSubscribed;

  double get overallProgressRatio {
    final total = _guides.length + _tutorials.length;
    if (total == 0) {
      return 0;
    }
    final uniqueCompletedGuides = _completedWorks
        .map((w) => w.guideId)
        .whereType<String>()
        .toSet()
        .length;
    final done = uniqueCompletedGuides + _completedTutorialIds.length;
    return (done / total).clamp(0.0, 1.0);
  }

  String get skillRank {
    final score = completedCount + completedTutorialsCount * 2;
    if (score >= 16) {
      return 'Master Mender';
    }
    if (score >= 8) {
      return 'Handy Pro';
    }
    if (score >= 3) {
      return 'Apprentice';
    }
    return 'New Fixer';
  }
  List<CompletedWork> get completedWorks => List.unmodifiable(_completedWorks);
  Set<String> get bookmarkedGuideIds => Set.unmodifiable(_bookmarkedGuideIds);
  Set<String> get favoriteLocalRepairIds =>
      Set.unmodifiable(_favoriteLocalRepairIds);
  int get totalFavoritesCount =>
      _bookmarkedGuideIds.length + _favoriteLocalRepairIds.length;
  List<RepairGuide> get bookmarkedGuides => _guides
      .where((guide) => _bookmarkedGuideIds.contains(guide.id))
      .toList();
  List<LocalRepairPlace> get favoriteLocalRepairs => _localRepairs
      .where((place) => _favoriteLocalRepairIds.contains(place.id))
      .toList();
  Set<String> get focusTopics => Set.unmodifiable(_focusTopics);
  ThemeMode get themeMode => _themeMode;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  UserProfile? get userProfile => _userProfile;
  UserRole get currentRole => _userProfile?.role ?? UserRole.user;
  bool get canAccessAdminPortal => currentRole.canAccessAdminPortal;
  bool get isRegistered => _userProfile != null;
  List<RepairComment> get allComments => List.unmodifiable(_comments);
  bool get isFirebaseConfigured => _authService.isFirebaseConfigured;
  List<LocalRepairPlace> get localRepairs => List.unmodifiable(_localRepairs);
  bool get isLocalRepairsLoading => _isLocalRepairsLoading;
  bool get isLocalRepairsFromFirebase => _isLocalRepairsFromFirebase;
  String? get localRepairsNotice => _localRepairsNotice;
  UserCoordinates? get userLocation => _userLocation;
  bool get isLocating => _isLocating;
  String? get locationError => _locationError;
  double? get maxRadiusKm => _maxRadiusKm;

  List<ActiveRepair> get activeRepairs {
    final items = _activeRepairs.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  int get completedCount => _completedWorks.length;
  int get activeCount => _activeRepairs.length;

  double get totalEstimatedSavings => _completedWorks.fold<double>(
        0,
        (sum, item) => sum + item.estimatedSavings,
      );

  int get totalMinutesLogged => _completedWorks.fold<int>(
        0,
        (sum, item) => sum + item.durationMinutes,
      );

  List<RepairGuide> get recommendedGuides {
    if (_cachedRecommendationsVersion != _recommendationsVersion) {
      _cachedRecommendations = _recommendationService.rankRecommendations(
        guides: _guides,
        focusTopics: _focusTopics,
        bookmarkedGuideIds: _bookmarkedGuideIds,
        activeRepairs: _activeRepairs,
        completedWorks: _completedWorks,
        limit: 5,
      );
      _cachedRecommendationsVersion = _recommendationsVersion;
    }
    return _cachedRecommendations;
  }

  Future<void>? _initFuture;

  Future<void> initialize() {
    final existing = _initFuture;
    if (existing != null && _isLoading) {
      return existing;
    }
    _initFuture = _performInitialize();
    return _initFuture!;
  }

  Future<void> _performInitialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final catalog = await _guideRepository.loadCatalog();
      _categories = catalog.categories;
      _categoryByIdMap = {
        for (final category in _categories) category.id: category,
      };
      _guides = catalog.guides;
      _guideByIdMap = {
        for (final guide in _guides) guide.id: guide,
      };
      _recommendationsVersion++;

      final active = await _workLogService.fetchActiveRepairs();
      _activeRepairs
        ..clear()
        ..addEntries(active.map((item) => MapEntry(item.guideId, item)));

      _completedWorks = await _workLogService.fetchCompletedWorks();

      final bookmarks = await _workLogService.fetchBookmarks();
      _bookmarkedGuideIds
        ..clear()
        ..addAll(bookmarks);

      final savedFavoritePlaces =
          await _workLogService.fetchPreference(_favoriteLocalRepairsKey);
      _favoriteLocalRepairIds.clear();
      if (savedFavoritePlaces != null && savedFavoritePlaces.isNotEmpty) {
        final decoded = jsonDecode(savedFavoritePlaces) as List<dynamic>;
        _favoriteLocalRepairIds.addAll(decoded.map((item) => item.toString()));
      }

      final topics = await _workLogService.fetchFocusTopics();
      _focusTopics
        ..clear()
        ..addAll(topics);

      final savedTheme = await _workLogService.fetchPreference(_themeModeKey);
      _themeMode = _parseThemeMode(savedTheme);

      final seenOnboarding =
          await _workLogService.fetchPreference(_onboardingKey);
      _hasSeenOnboarding = seenOnboarding == 'true';

      final savedProfile =
          await _workLogService.fetchPreference(_userProfileKey);
      if (savedProfile != null && savedProfile.isNotEmpty) {
        _userProfile = UserProfile.fromJsonString(savedProfile);
      } else {
        _userProfile = null;
      }

      final savedSubmitted =
          await _workLogService.fetchPreference(_userLocalRepairsKey);
      if (savedSubmitted != null && savedSubmitted.isNotEmpty) {
        final decoded = jsonDecode(savedSubmitted) as List<dynamic>;
        _userSubmittedRepairs = decoded
            .map(
              (item) => LocalRepairPlace.fromMap(
                (item as Map<String, dynamic>)['id'] as String? ?? 'local',
                item,
              ),
            )
            .toList();
      } else {
        _userSubmittedRepairs = [];
      }

      await refreshLocalRepairs();

      _comments = await _commentService.fetchAllComments();

      _tutorials = await _tutorialRepository.loadTutorials();
      final savedTutorials =
          await _workLogService.fetchPreference(_completedTutorialsKey);
      _completedTutorialIds.clear();
      if (savedTutorials != null && savedTutorials.isNotEmpty) {
        final decoded = jsonDecode(savedTutorials) as List<dynamic>;
        _completedTutorialIds.addAll(decoded.map((item) => item.toString()));
      }

      final savedLessons =
          await _workLogService.fetchPreference(_completedLessonsKey);
      _completedLessonKeys.clear();
      if (savedLessons != null && savedLessons.isNotEmpty) {
        final decoded = jsonDecode(savedLessons) as List<dynamic>;
        _completedLessonKeys.addAll(decoded.map((item) => item.toString()));
      }

      final savedQuizzes =
          await _workLogService.fetchPreference(_quizResultsKey);
      _quizPassedMap.clear();
      if (savedQuizzes != null && savedQuizzes.isNotEmpty) {
        final decoded = jsonDecode(savedQuizzes) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          if (value is bool) {
            _quizPassedMap[key] = value;
          }
        });
      }

      final notifPref =
          await _workLogService.fetchPreference(_notificationsEnabledKey);
      _notificationsEnabled = notifPref != 'false';
      final tipsPref = await _workLogService.fetchPreference(_tipsTopicKey);
      _tipsTopicSubscribed = tipsPref != 'false';

      await _notificationService.initialize();
      _notifications = await _notificationService.fetchStoredNotifications();
      await _notificationSub?.cancel();
      _notificationSub =
          _notificationService.onMessageReceived.listen((notification) {
        _notifications = [
          notification,
          ..._notifications.where((item) => item.id != notification.id),
        ];
        notifyListeners();
      });

      final savedRatings =
          await _workLogService.fetchPreference(_userRatingsKey);
      _userRatings.clear();
      if (savedRatings != null && savedRatings.isNotEmpty) {
        final decoded = jsonDecode(savedRatings) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          final parsed = (value as num).toInt();
          if (parsed >= 1 && parsed <= 5) {
            _userRatings[key] = parsed;
          }
        });
      }
    } catch (error) {
      _errorMessage = 'Could not load Mendora data: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  RepairCategory? categoryById(String id) => _categoryByIdMap[id];

  RepairGuide? guideById(String id) => _guideByIdMap[id];

  List<RepairGuide> guidesForCategory(String categoryId) {
    return _guides.where((guide) => guide.categoryId == categoryId).toList();
  }

  List<RepairGuide> searchGuides(String query) {
    return filterGuides(query: query);
  }

  List<RepairGuide> filterGuides({
    String query = '',
    String? categoryId,
    RepairDifficulty? difficulty,
    bool quickOnly = false,
    bool savedOnly = false,
  }) {
    final trimmed = query.trim().toLowerCase();
    return _guides.where((guide) {
      if (categoryId != null &&
          categoryId.isNotEmpty &&
          guide.categoryId != categoryId) {
        return false;
      }
      if (difficulty != null && guide.difficulty != difficulty) {
        return false;
      }
      if (quickOnly && guide.estimatedMinutes > 25) {
        return false;
      }
      if (savedOnly && !_bookmarkedGuideIds.contains(guide.id)) {
        return false;
      }
      if (trimmed.isEmpty) {
        return true;
      }
      final categoryName = categoryById(guide.categoryId)?.name ?? '';
      return guide.title.toLowerCase().contains(trimmed) ||
          guide.summary.toLowerCase().contains(trimmed) ||
          categoryName.toLowerCase().contains(trimmed) ||
          guide.tools.any((tool) => tool.toLowerCase().contains(trimmed)) ||
          guide.materials.any((mat) => mat.toLowerCase().contains(trimmed));
    }).toList();
  }

  List<LocalRepairPlace> filterLocalRepairs({
    String query = '',
    String? categoryId,
    bool openNowOnly = false,
    double? maxDistanceKm,
    double? minRating,
  }) {
    final trimmed = query.trim().toLowerCase();
    final radius = maxDistanceKm ?? _maxRadiusKm;
    return _localRepairs.where((place) {
      if (categoryId != null &&
          categoryId.isNotEmpty &&
          place.categoryId != categoryId) {
        return false;
      }
      if (openNowOnly && !place.isOpenNow) {
        return false;
      }
      if (radius != null && place.distanceKm > radius) {
        return false;
      }
      if (minRating != null &&
          effectiveRatingForPlace(place).rating < minRating) {
        return false;
      }
      if (trimmed.isEmpty) {
        return true;
      }
      final categoryName = categoryById(place.categoryId)?.name ?? '';
      return place.name.toLowerCase().contains(trimmed) ||
          place.city.toLowerCase().contains(trimmed) ||
          place.address.toLowerCase().contains(trimmed) ||
          categoryName.toLowerCase().contains(trimmed) ||
          place.summary.toLowerCase().contains(trimmed) ||
          place.specialties.any((s) => s.toLowerCase().contains(trimmed));
    }).toList();
  }

  ActiveRepair? activeRepairFor(String guideId) => _activeRepairs[guideId];

  bool isBookmarked(String guideId) => _bookmarkedGuideIds.contains(guideId);

  bool isFavoriteLocalRepair(String placeId) =>
      _favoriteLocalRepairIds.contains(placeId);

  Future<void> toggleFavoriteLocalRepair(String placeId) async {
    if (_favoriteLocalRepairIds.contains(placeId)) {
      _favoriteLocalRepairIds.remove(placeId);
    } else {
      _favoriteLocalRepairIds.add(placeId);
    }
    final sorted = _favoriteLocalRepairIds.toList()..sort();
    await _workLogService.savePreference(
      _favoriteLocalRepairsKey,
      jsonEncode(sorted),
    );
    notifyListeners();
  }

  bool isGuideCompleted(String guideId) =>
      _completedWorks.any((work) => work.guideId == guideId);

  Future<void> toggleStep(String guideId, int stepOrder) async {
    final current = _activeRepairs[guideId];
    final nextSteps = Set<int>.from(current?.completedSteps ?? const <int>{});
    if (nextSteps.contains(stepOrder)) {
      nextSteps.remove(stepOrder);
    } else {
      nextSteps.add(stepOrder);
    }

    if (nextSteps.isEmpty) {
      _activeRepairs.remove(guideId);
      await _workLogService.deleteActiveRepair(guideId);
      final uid = _userProfile?.uid;
      if (uid != null && uid.isNotEmpty) {
        await _syncService.deleteActiveRepair(uid, guideId);
      }
    } else {
      final updated = ActiveRepair(
        guideId: guideId,
        completedSteps: nextSteps,
        updatedAt: DateTime.now(),
      );
      _activeRepairs[guideId] = updated;
      await _workLogService.saveActiveRepair(updated);
      final uid = _userProfile?.uid;
      if (uid != null && uid.isNotEmpty) {
        await _syncService.syncActiveRepair(uid, updated);
      }
    }
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> discardActiveRepair(String guideId) async {
    _activeRepairs.remove(guideId);
    await _workLogService.deleteActiveRepair(guideId);
    final uid = _userProfile?.uid;
    if (uid != null && uid.isNotEmpty) {
      await _syncService.deleteActiveRepair(uid, guideId);
    }
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> completeGuide({
    required RepairGuide guide,
    required int durationMinutes,
    required double estimatedSavings,
    String notes = '',
  }) async {
    final work = CompletedWork(
      guideId: guide.id,
      title: guide.title,
      categoryId: guide.categoryId,
      durationMinutes: durationMinutes,
      estimatedSavings: estimatedSavings,
      completedAt: DateTime.now(),
      notes: notes.trim(),
    );

    final saved = await _workLogService.insertCompletedWork(work);
    _completedWorks = [saved, ..._completedWorks];
    final uid = _userProfile?.uid;
    if (uid != null && uid.isNotEmpty) {
      await _syncService.syncCompletedWork(uid, saved);
    }

    if (_activeRepairs.containsKey(guide.id)) {
      _activeRepairs.remove(guide.id);
      await _workLogService.deleteActiveRepair(guide.id);
      if (uid != null && uid.isNotEmpty) {
        await _syncService.deleteActiveRepair(uid, guide.id);
      }
    }
    await pushLocalNotification(
      title: 'Repair completed!',
      body: 'Logged "${guide.title}" (~\$${estimatedSavings.round()} saved).',
      type: NotificationType.milestone,
    );
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> addCustomCompletedWork({
    required String title,
    required String categoryId,
    required int durationMinutes,
    required double estimatedSavings,
    String notes = '',
  }) async {
    final work = CompletedWork(
      title: title.trim(),
      categoryId: categoryId,
      durationMinutes: durationMinutes,
      estimatedSavings: estimatedSavings,
      completedAt: DateTime.now(),
      notes: notes.trim(),
    );

    final saved = await _workLogService.insertCompletedWork(work);
    _completedWorks = [saved, ..._completedWorks];
    final uid = _userProfile?.uid;
    if (uid != null && uid.isNotEmpty) {
      await _syncService.syncCompletedWork(uid, saved);
    }
    notifyListeners();
  }

  Future<void> deleteCompletedWork(CompletedWork work) async {
    final id = work.id;
    if (id == null) {
      return;
    }
    _completedWorks = _completedWorks.where((item) => item.id != id).toList();
    await _workLogService.deleteCompletedWork(id);
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> restoreCompletedWork(CompletedWork work) async {
    final saved = await _workLogService.insertCompletedWork(
      work.copyWith(id: null),
    );
    _completedWorks = [saved, ..._completedWorks]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> toggleBookmark(String guideId) async {
    final next = !_bookmarkedGuideIds.contains(guideId);
    if (next) {
      _bookmarkedGuideIds.add(guideId);
    } else {
      _bookmarkedGuideIds.remove(guideId);
    }
    await _workLogService.setBookmarked(guideId, next);
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> toggleFocusTopic(String categoryId) async {
    if (_focusTopics.contains(categoryId)) {
      _focusTopics.remove(categoryId);
    } else {
      _focusTopics.add(categoryId);
    }
    await _workLogService.saveFocusTopics(_focusTopics);
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _workLogService.savePreference(_themeModeKey, mode.name);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _hasSeenOnboarding = true;
    await _workLogService.savePreference(_onboardingKey, 'true');
    notifyListeners();
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final profile = await _authService.signInWithEmail(
      email: email,
      password: password,
    );
    _userProfile = profile;
    _hasSeenOnboarding = true;
    await _workLogService.savePreference(_onboardingKey, 'true');
    await _workLogService.savePreference(
      _userProfileKey,
      profile.toJsonString(),
    );
    notifyListeners();
  }

  Future<void> signInAsAdmin({
    required String email,
    required String password,
  }) async {
    final profile = await _authService.signInAsAdmin(
      email: email,
      password: password,
    );
    if (!profile.role.canAccessAdminPortal) {
      throw const AuthException(
        'Access denied: insufficient role privileges.',
      );
    }
    _userProfile = profile;
    _hasSeenOnboarding = true;
    await _workLogService.savePreference(_onboardingKey, 'true');
    await _workLogService.savePreference(
      _userProfileKey,
      profile.toJsonString(),
    );
    notifyListeners();
  }

  Future<void> adminTogglePlaceVerified(String placeId) async {
    if (!currentRole.canVerifyLocalRepairs) {
      return;
    }
    bool? newVerifiedState;
    _localRepairs = _localRepairs.map((place) {
      if (place.id != placeId) {
        return place;
      }
      newVerifiedState = !place.verified;
      return LocalRepairPlace(
        id: place.id,
        name: place.name,
        categoryId: place.categoryId,
        rating: place.rating,
        reviewCount: place.reviewCount,
        distanceKm: place.distanceKm,
        address: place.address,
        city: place.city,
        phone: place.phone,
        priceHint: place.priceHint,
        isOpenNow: place.isOpenNow,
        hoursLabel: place.hoursLabel,
        verified: newVerifiedState!,
        specialties: place.specialties,
        summary: place.summary,
        latitude: place.latitude,
        longitude: place.longitude,
      );
    }).toList();
    if (newVerifiedState != null) {
      await _syncService.setLocalRepairVerified(placeId, newVerifiedState!);
    }
    notifyListeners();
  }

  Future<void> adminDeleteLocalRepair(String placeId) async {
    if (!currentRole.canDeleteRecommendations) {
      return;
    }
    _localRepairs =
        _localRepairs.where((place) => place.id != placeId).toList();
    _userSubmittedRepairs =
        _userSubmittedRepairs.where((place) => place.id != placeId).toList();
    if (_favoriteLocalRepairIds.remove(placeId)) {
      final sorted = _favoriteLocalRepairIds.toList()..sort();
      await _workLogService.savePreference(
        _favoriteLocalRepairsKey,
        jsonEncode(sorted),
      );
    }
    await _syncService.deleteLocalRepair(placeId);
    notifyListeners();
  }

  Future<void> adminDeleteComment(RepairComment comment) async {
    if (!currentRole.canModerateComments) {
      return;
    }
    await deleteComment(comment);
  }

  /// Computes aggregated user and recommendation metrics for the Admin Console.
  ({
    int totalUsers,
    int registeredProfileCount,
    int totalRecommendations,
    int verifiedRecommendations,
    int pendingRecommendations,
    int totalGuides,
    int totalComments,
    double averageRating,
    int topRatedCount,
    List<({RepairCategory category, int prosCount, int guidesCount})>
        categoryBreakdown,
    List<({String day, int count})> weeklyActivity,
  }) computeAdminStatistics() {
    // Count distinct community authors + current user profile.
    final uniqueUsers = <String>{
      for (final comment in _comments) comment.authorName.trim().toLowerCase(),
      if (_userProfile != null) _userProfile!.email.trim().toLowerCase(),
    }..removeWhere((item) => item.isEmpty);

    final totalPros = _localRepairs.length;
    final verifiedPros = _localRepairs.where((p) => p.verified).length;
    final pendingPros = totalPros - verifiedPros;

    double avgRating = 0;
    var topRated = 0;
    if (totalPros > 0) {
      var sum = 0.0;
      for (final place in _localRepairs) {
        final effective = effectiveRatingForPlace(place).rating;
        sum += effective;
        if (effective >= 4.5) {
          topRated++;
        }
      }
      avgRating = sum / totalPros;
    }

    final breakdown = _categories.map((category) {
      final prosCount =
          _localRepairs.where((p) => p.categoryId == category.id).length;
      final guidesCount = guidesForCategory(category.id).length;
      return (
        category: category,
        prosCount: prosCount,
        guidesCount: guidesCount,
      );
    }).where((row) => row.prosCount > 0 || row.guidesCount > 0).toList()
      ..sort(
        (a, b) => (b.prosCount + b.guidesCount)
            .compareTo(a.prosCount + a.guidesCount),
      );

    // 7-day rolling engagement counts derived from real completed repairs & comments.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final activity = <({String day, int count})>[];
    for (var offset = 6; offset >= 0; offset--) {
      final target = today.subtract(Duration(days: offset));
      final workCount = _completedWorks.where((w) {
        final d = DateTime(
          w.completedAt.year,
          w.completedAt.month,
          w.completedAt.day,
        );
        return d == target;
      }).length;
      final commentCount = _comments.where((c) {
        final d = DateTime(
          c.createdAt.year,
          c.createdAt.month,
          c.createdAt.day,
        );
        return d == target;
      }).length;
      activity.add((
        day: weekdayLabels[target.weekday - 1],
        count: workCount + commentCount,
      ));
    }

    return (
      totalUsers: uniqueUsers.length,
      registeredProfileCount: _userProfile != null ? 1 : 0,
      totalRecommendations: totalPros,
      verifiedRecommendations: verifiedPros,
      pendingRecommendations: pendingPros,
      totalGuides: _guides.length,
      totalComments: _comments.length,
      averageRating: avgRating,
      topRatedCount: topRated,
      categoryBreakdown: breakdown,
      weeklyActivity: activity,
    );
  }

  /// Registers a user via Firebase Auth when configured, or falls back to
  /// local profile-only storage (never storing plaintext passwords).
  Future<void> registerUser({
    required String name,
    required String email,
    required String phone,
    String password = '',
  }) async {
    final profile = await _authService.registerWithEmail(
      name: name,
      email: email,
      phone: phone,
      password: password,
    );
    _userProfile = profile;
    _hasSeenOnboarding = true;
    await _workLogService.savePreference(_onboardingKey, 'true');
    await _workLogService.savePreference(
      _userProfileKey,
      profile.toJsonString(),
    );
    notifyListeners();
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _authService.sendPasswordResetEmail(email);
  }

  Future<String> verifyPasswordResetCode(String code) {
    return _authService.verifyPasswordResetCode(code);
  }

  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) {
    return _authService.confirmPasswordReset(
      code: code,
      newPassword: newPassword,
    );
  }

  Future<void> updateUserProfile({
    required String name,
    required String email,
    required String phone,
    String? photoPath,
    bool clearPhoto = false,
    String bio = '',
    String location = '',
  }) async {
    final existing = _userProfile;
    final updated = UserProfile(
      uid: existing?.uid,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      createdAt: existing?.createdAt ?? DateTime.now(),
      photoPath: clearPhoto ? null : (photoPath ?? existing?.photoPath),
      photoUrl: clearPhoto ? null : existing?.photoUrl,
      bio: bio.trim(),
      location: location.trim(),
      // Never allow profile edits to escalate privileges.
      role: existing?.role ?? UserRole.user,
    );

    final uid = updated.uid;
    var finalProfile = updated;
    if (uid != null && uid.isNotEmpty) {
      if (clearPhoto) {
        await _storageService.deleteProfilePhoto(uid);
      } else if (photoPath != null && photoPath.isNotEmpty) {
        final uploadedUrl = await _storageService.uploadProfilePhoto(
          uid: uid,
          localFilePath: photoPath,
        );
        if (uploadedUrl != null) {
          finalProfile = updated.copyWith(photoUrl: uploadedUrl);
        }
      }
      await _syncService.syncUserProfile(uid, finalProfile);
    }

    _userProfile = finalProfile;
    await _workLogService.savePreference(
      _userProfileKey,
      finalProfile.toJsonString(),
    );
    notifyListeners();
  }

  /// Syncs all user preferences, favourites, ratings, and learning progress
  /// to Cloud Firestore when authenticated with Firebase.
  Future<bool> syncAllToCloud() async {
    final uid = _userProfile?.uid;
    if (!_syncService.isCloudSyncActive || uid == null || uid.isEmpty) {
      return false;
    }
    _isSyncing = true;
    notifyListeners();
    try {
      await _syncService.syncUserProfile(uid, _userProfile!);
      await _syncService.syncPreferences(
        uid: uid,
        focusTopics: _focusTopics,
        bookmarkedGuideIds: _bookmarkedGuideIds,
        favoriteLocalRepairIds: _favoriteLocalRepairIds,
        userRatings: _userRatings,
        completedTutorialIds: _completedTutorialIds,
        completedLessonKeys: _completedLessonKeys,
        quizResults: _quizPassedMap,
      );
      _lastSyncedAt = DateTime.now();
      return true;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _userProfile = null;
    await _workLogService.savePreference(_userProfileKey, '');
    notifyListeners();
  }

  Future<void> clearWorkHistory() async {
    _activeRepairs.clear();
    _completedWorks = [];
    await _workLogService.clearWorkHistory();
    _recommendationsVersion++;
    notifyListeners();
  }

  Future<bool> setNotificationsEnabled(bool enabled) async {
    if (enabled) {
      final granted = await _notificationService.requestPermission();
      _notificationsEnabled = granted;
    } else {
      _notificationsEnabled = false;
    }
    await _workLogService.savePreference(
      _notificationsEnabledKey,
      _notificationsEnabled ? 'true' : 'false',
    );
    notifyListeners();
    return _notificationsEnabled;
  }

  Future<void> setTipsTopicSubscribed(bool subscribed) async {
    _tipsTopicSubscribed = subscribed;
    await _notificationService.setTopicSubscribed('mendora_tips', subscribed);
    await _workLogService.savePreference(
      _tipsTopicKey,
      subscribed ? 'true' : 'false',
    );
    notifyListeners();
  }

  Future<void> pushLocalNotification({
    required String title,
    required String body,
    String type = NotificationType.system,
  }) async {
    final item = AppNotification(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
      isRead: false,
    );
    await _notificationService.saveNotification(item);
    _notifications = [item, ..._notifications];
    if (currentRole.canBroadcastNotifications) {
      await _syncService.publishBroadcastNotification(
        id: item.id,
        title: title,
        body: body,
        type: type,
      );
    }
    notifyListeners();
  }

  Future<void> markNotificationRead(String id) async {
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index >= 0 && !_notifications[index].isRead) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      await _notificationService.markAsRead(id);
      notifyListeners();
    }
  }

  Future<void> markAllNotificationsRead() async {
    _notifications =
        _notifications.map((item) => item.copyWith(isRead: true)).toList();
    await _notificationService.markAllAsRead();
    notifyListeners();
  }

  Future<void> deleteNotification(String id) async {
    _notifications = _notifications.where((item) => item.id != id).toList();
    await _notificationService.deleteNotification(id);
    notifyListeners();
  }

  Future<void> clearNotifications() async {
    _notifications = [];
    await _notificationService.clearAll();
    notifyListeners();
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    super.dispose();
  }

  Future<void> refreshLocalRepairs({String? categoryId}) async {
    _isLocalRepairsLoading = true;
    notifyListeners();

    try {
      final result = await _localRepairService.fetchLocalRepairs(
        categoryId: categoryId,
        city: _userProfile?.location,
      );
      final remoteIds = result.places.map((p) => p.id).toSet();
      final localOnly = _userSubmittedRepairs
          .where((p) => !remoteIds.contains(p.id))
          .where((p) => categoryId == null || p.categoryId == categoryId)
          .toList();
      _localRepairs = _recomputeDistancesAndSort([...localOnly, ...result.places]);
      _isLocalRepairsFromFirebase = result.isFromFirebase;
      _localRepairsNotice = result.fallbackReason;
    } catch (_) {
      _localRepairsNotice = 'Unable to refresh local recommendations.';
    } finally {
      _isLocalRepairsLoading = false;
      notifyListeners();
    }
  }

  /// Requests current device GPS coordinates, recalculates real Haversine
  /// distances for all local repair shops with coordinates, and sorts nearest first.
  Future<void> locateAndSortNearby() async {
    _isLocating = true;
    _locationError = null;
    notifyListeners();

    try {
      final result = await _locationService.getCurrentLocation();
      if (!result.isSuccess) {
        _locationError = result.errorMessage ?? 'Unable to fetch GPS location.';
        return;
      }
      _userLocation = result.coordinates;
      _localRepairs = _recomputeDistancesAndSort(_localRepairs);
    } finally {
      _isLocating = false;
      notifyListeners();
    }
  }

  void setRadiusFilter(double? maxKm) {
    _maxRadiusKm = maxKm;
    notifyListeners();
  }

  void clearLocationFilter() {
    _userLocation = null;
    _maxRadiusKm = null;
    _locationError = null;
    notifyListeners();
  }

  Future<LocationResult> fetchCurrentCoordinates() {
    return _locationService.getCurrentLocation();
  }

  List<RepairComment> commentsFor(String targetType, String targetId) {
    return _comments
        .where(
          (comment) =>
              comment.targetType == targetType && comment.targetId == targetId,
        )
        .toList();
  }

  int commentCountFor(String targetType, String targetId) =>
      commentsFor(targetType, targetId).length;

  double averageRatingFor(String targetType, String targetId) {
    final list = commentsFor(targetType, targetId);
    if (list.isEmpty) {
      return 0;
    }
    final total = list.fold<int>(0, (sum, item) => sum + item.rating);
    return total / list.length;
  }

  Future<void> addComment({
    required String targetType,
    required String targetId,
    required String targetTitle,
    required String body,
    required int rating,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final comment = RepairComment(
      targetType: targetType,
      targetId: targetId,
      targetTitle: targetTitle,
      authorName: _userProfile?.name ?? 'Guest Fixer',
      body: trimmed,
      rating: rating.clamp(1, 5),
      createdAt: DateTime.now(),
      isMine: true,
    );
    final saved = await _commentService.insertComment(comment);
    _comments = [saved, ..._comments];
    await _syncService.syncComment(saved, uid: _userProfile?.uid);
    notifyListeners();
  }

  Future<void> toggleCommentHelpful(RepairComment comment) async {
    final nextHelpful = !comment.isHelpfulByMe;
    final nextCount =
        (comment.helpfulCount + (nextHelpful ? 1 : -1)).clamp(0, 999999);
    final updated = comment.copyWith(
      isHelpfulByMe: nextHelpful,
      helpfulCount: nextCount,
    );
    final index = _comments.indexWhere((item) => item.id == comment.id);
    if (index >= 0) {
      _comments[index] = updated;
    }
    await _commentService.updateComment(updated);
    await _syncService.updateCommentHelpful(updated);
    notifyListeners();
  }

  Future<void> deleteComment(RepairComment comment) async {
    final id = comment.id;
    if (id == null) {
      return;
    }
    _comments = _comments.where((item) => item.id != id).toList();
    await _commentService.deleteComment(id);
    await _syncService.deleteComment(comment);
    notifyListeners();
  }

  Future<void> restoreComment(RepairComment comment) async {
    final saved = await _commentService.insertComment(
      comment.copyWith(id: null),
    );
    _comments = [saved, ..._comments]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  String _ratingKey(String targetType, String targetId) =>
      '$targetType:$targetId';

  int? userRatingFor(String targetType, String targetId) =>
      _userRatings[_ratingKey(targetType, targetId)];

  ({double rating, int count}) effectiveRatingForPlace(
    LocalRepairPlace place,
  ) {
    final userStars =
        userRatingFor(CommentTargetType.localRepair, place.id);
    if (userStars == null) {
      return (rating: place.rating, count: place.reviewCount);
    }
    final nextCount = place.reviewCount + 1;
    final blended =
        ((place.rating * place.reviewCount) + userStars) / nextCount;
    return (rating: blended, count: nextCount);
  }

  ({double rating, int count}) effectiveRatingForGuide(String guideId) {
    final guideComments = commentsFor(CommentTargetType.guide, guideId);
    final userStars = userRatingFor(CommentTargetType.guide, guideId);
    var total = guideComments.fold<int>(0, (sum, item) => sum + item.rating);
    var count = guideComments.length;
    if (userStars != null) {
      total += userStars;
      count += 1;
    }
    if (count == 0) {
      return (rating: 0, count: 0);
    }
    return (rating: total / count, count: count);
  }

  Future<void> rateItem({
    required String targetType,
    required String targetId,
    required int stars,
  }) async {
    final clamped = stars.clamp(1, 5);
    _userRatings[_ratingKey(targetType, targetId)] = clamped;
    await _workLogService.savePreference(
      _userRatingsKey,
      jsonEncode(_userRatings),
    );
    notifyListeners();
  }

  Future<void> clearRating(String targetType, String targetId) async {
    _userRatings.remove(_ratingKey(targetType, targetId));
    await _workLogService.savePreference(
      _userRatingsKey,
      jsonEncode(_userRatings),
    );
    notifyListeners();
  }

  bool isTutorialCompleted(String tutorialId) =>
      _completedTutorialIds.contains(tutorialId);

  String _lessonKey(String tutorialId, int lessonOrder) =>
      '$tutorialId:$lessonOrder';

  bool isLessonCompleted(String tutorialId, int lessonOrder) =>
      _completedLessonKeys.contains(_lessonKey(tutorialId, lessonOrder));

  ({int done, int total, double ratio}) lessonProgressFor(
    RepairTutorial tutorial,
  ) {
    final total = tutorial.lessons.length;
    if (total == 0) {
      return (done: 0, total: 0, ratio: 0);
    }
    var done = 0;
    for (final lesson in tutorial.lessons) {
      if (isLessonCompleted(tutorial.id, lesson.order)) {
        done++;
      }
    }
    return (done: done, total: total, ratio: (done / total).clamp(0.0, 1.0));
  }

  bool didPassQuiz(String tutorialId) => _quizPassedMap[tutorialId] ?? false;

  Future<void> toggleLessonCompleted(
    RepairTutorial tutorial,
    int lessonOrder,
  ) async {
    final key = _lessonKey(tutorial.id, lessonOrder);
    if (_completedLessonKeys.contains(key)) {
      _completedLessonKeys.remove(key);
    } else {
      _completedLessonKeys.add(key);
    }

    final sortedLessons = _completedLessonKeys.toList()..sort();
    await _workLogService.savePreference(
      _completedLessonsKey,
      jsonEncode(sortedLessons),
    );

    final progress = lessonProgressFor(tutorial);
    if (progress.total > 0 &&
        progress.done == progress.total &&
        !_completedTutorialIds.contains(tutorial.id)) {
      _completedTutorialIds.add(tutorial.id);
      final sortedTuts = _completedTutorialIds.toList()..sort();
      await _workLogService.savePreference(
        _completedTutorialsKey,
        jsonEncode(sortedTuts),
      );
    }
    notifyListeners();
  }

  Future<void> recordQuizResult(String tutorialId, bool passed) async {
    _quizPassedMap[tutorialId] = passed;
    await _workLogService.savePreference(
      _quizResultsKey,
      jsonEncode(_quizPassedMap),
    );
    notifyListeners();
  }

  Future<void> toggleTutorialCompleted(String tutorialId) async {
    final adding = !_completedTutorialIds.contains(tutorialId);
    if (adding) {
      _completedTutorialIds.add(tutorialId);
      // Mark all lessons in this tutorial completed as well for consistent metrics.
      for (final tutorial in _tutorials) {
        if (tutorial.id == tutorialId) {
          for (final lesson in tutorial.lessons) {
            _completedLessonKeys.add(_lessonKey(tutorialId, lesson.order));
          }
          break;
        }
      }
    } else {
      _completedTutorialIds.remove(tutorialId);
    }
    final sorted = _completedTutorialIds.toList()..sort();
    await _workLogService.savePreference(
      _completedTutorialsKey,
      jsonEncode(sorted),
    );
    final sortedLessons = _completedLessonKeys.toList()..sort();
    await _workLogService.savePreference(
      _completedLessonsKey,
      jsonEncode(sortedLessons),
    );
    notifyListeners();
  }

  List<({RepairCategory category, int guidesDone, int guidesTotal, bool tutorialDone, double ratio})>
      topicMasterySummary() {
    final completedGuideIds = _completedWorks
        .map((item) => item.guideId)
        .whereType<String>()
        .toSet();

    return _categories.map((category) {
      final catGuides = guidesForCategory(category.id);
      final guidesDone =
          catGuides.where((g) => completedGuideIds.contains(g.id)).length;
      final catTutorials =
          _tutorials.where((t) => t.categoryId == category.id).toList();
      final tutorialDone = catTutorials.isNotEmpty &&
          catTutorials.every((t) => isTutorialCompleted(t.id));

      final totalUnits = catGuides.length + catTutorials.length;
      final doneUnits = guidesDone +
          catTutorials.where((t) => isTutorialCompleted(t.id)).length;
      final ratio = totalUnits == 0 ? 0.0 : (doneUnits / totalUnits).clamp(0.0, 1.0);

      return (
        category: category,
        guidesDone: guidesDone,
        guidesTotal: catGuides.length,
        tutorialDone: tutorialDone,
        ratio: ratio,
      );
    }).toList();
  }

  List<LocalRepairPlace> _recomputeDistancesAndSort(
    List<LocalRepairPlace> places,
  ) {
    final userLoc = _userLocation;
    if (userLoc == null) {
      return places;
    }
    final updated = places.map((place) {
      if (!place.hasCoordinates) {
        return place;
      }
      final km = LocationService.distanceKmBetween(
        startLat: userLoc.latitude,
        startLng: userLoc.longitude,
        endLat: place.latitude!,
        endLng: place.longitude!,
      );
      return place.copyWith(distanceKm: km);
    }).toList();

    updated.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return updated;
  }

  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place,
  ) async {
    final result = await _localRepairService.submitLocalRepair(
      place,
      submittedBy: _userProfile?.email ?? _userProfile?.name,
    );

    final savedPlace = result.place;
    _userSubmittedRepairs = [
      savedPlace,
      ..._userSubmittedRepairs.where((item) => item.id != savedPlace.id),
    ];
    _localRepairs = _recomputeDistancesAndSort([
      savedPlace,
      ..._localRepairs.where((item) => item.id != savedPlace.id),
    ]);

    final serialized = _userSubmittedRepairs
        .map((item) => <String, dynamic>{'id': item.id, ...item.toMap()})
        .toList();
    await _workLogService.savePreference(
      _userLocalRepairsKey,
      jsonEncode(serialized),
    );
    notifyListeners();
    return result;
  }

  ThemeMode _parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}
