import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/models/active_repair.dart';
import 'package:mendora/models/completed_work.dart';
import 'package:mendora/models/repair_comment.dart';
import 'package:mendora/models/user_profile.dart';
import 'package:mendora/models/user_role.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/services/auth_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/firebase_sync_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/storage_service.dart';
import 'package:mendora/services/work_log_service.dart';

class _FakeAuthWithUid implements AuthService {
  @override
  bool get isFirebaseConfigured => true;

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return UserProfile(
      uid: 'uid-123',
      name: 'Alex Morgan',
      email: email,
      phone: '+1 555 000 1111',
      createdAt: DateTime(2026, 1, 1),
      role: UserRole.user,
    );
  }

  @override
  Future<UserProfile> signInAsAdmin({
    required String email,
    required String password,
  }) async {
    throw const AuthException('Not used');
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    throw const AuthException('Not used');
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<String> verifyPasswordResetCode(String code) async => '';

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<void> signOut() async {}
}

class _FakeStorage implements StorageService {
  String? lastUploadedUid;

  @override
  bool get isFirebaseStorageActive => true;

  @override
  Future<String?> uploadProfilePhoto({
    required String uid,
    required String localFilePath,
  }) async {
    lastUploadedUid = uid;
    return 'https://example.com/avatars/$uid.jpg';
  }

  @override
  Future<void> deleteProfilePhoto(String uid) async {}

  @override
  Future<String?> uploadRecommendationPhoto({
    required String placeId,
    required String localFilePath,
  }) async =>
      null;
}

class _FakeSync implements FirebaseSyncService {
  bool profileSynced = false;
  bool prefsSynced = false;
  bool commentSynced = false;

  @override
  bool get isCloudSyncActive => true;

  @override
  Future<void> syncUserProfile(String uid, UserProfile profile) async {
    profileSynced = true;
  }

  @override
  Future<void> syncPreferences({
    required String uid,
    required Set<String> focusTopics,
    required Set<String> bookmarkedGuideIds,
    required Set<String> favoriteLocalRepairIds,
    required Map<String, int> userRatings,
    required Set<String> completedTutorialIds,
    required Set<String> completedLessonKeys,
    required Map<String, bool> quizResults,
  }) async {
    prefsSynced = true;
  }

  @override
  Future<void> syncActiveRepair(String uid, ActiveRepair repair) async {}

  @override
  Future<void> deleteActiveRepair(String uid, String guideId) async {}

  @override
  Future<void> syncCompletedWork(String uid, CompletedWork work) async {}

  @override
  Future<void> syncComment(RepairComment comment, {String? uid}) async {
    commentSynced = true;
  }

  @override
  Future<void> updateCommentHelpful(RepairComment comment) async {}

  @override
  Future<void> deleteComment(RepairComment comment) async {}

  @override
  Future<void> setLocalRepairVerified(String placeId, bool verified) async {}

  @override
  Future<void> deleteLocalRepair(String placeId) async {}

  @override
  Future<void> publishBroadcastNotification({
    required String id,
    required String title,
    required String body,
    required String type,
  }) async {}

  @override
  Future<CloudSyncSnapshot?> pullUserData(String uid) async => null;
}

void main() {
  test('syncs profile photo to Storage and preferences/comments to Firestore',
      () async {
    final storage = _FakeStorage();
    final sync = _FakeSync();
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      authService: _FakeAuthWithUid(),
      storageService: storage,
      syncService: sync,
    );
    await provider.initialize();

    await provider.signInWithEmail(
      email: 'alex@example.com',
      password: 'Password1!',
    );

    await provider.updateUserProfile(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      phone: '+1 555 000 1111',
      photoPath: '/tmp/avatar.jpg',
    );

    expect(storage.lastUploadedUid, 'uid-123');
    expect(
      provider.userProfile?.photoUrl,
      'https://example.com/avatars/uid-123.jpg',
    );
    expect(sync.profileSynced, isTrue);

    await provider.addComment(
      targetType: CommentTargetType.guide,
      targetId: 'g1',
      targetTitle: 'Guide 1',
      body: 'Super helpful!',
      rating: 5,
    );
    expect(sync.commentSynced, isTrue);

    final syncedAll = await provider.syncAllToCloud();
    expect(syncedAll, isTrue);
    expect(sync.prefsSynced, isTrue);
    expect(provider.lastSyncedAt, isNotNull);
  });
}
