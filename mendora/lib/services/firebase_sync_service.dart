import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/active_repair.dart';
import '../models/completed_work.dart';
import '../models/repair_comment.dart';
import '../models/user_profile.dart';

class CloudSyncSnapshot {
  const CloudSyncSnapshot({
    this.profile,
    this.bookmarkedGuideIds,
    this.favoriteLocalRepairIds,
    this.userRatings,
    this.completedTutorialIds,
    this.completedLessonKeys,
    this.quizResults,
    this.focusTopics,
    this.completedWorks,
    this.comments,
  });

  final UserProfile? profile;
  final Set<String>? bookmarkedGuideIds;
  final Set<String>? favoriteLocalRepairIds;
  final Map<String, int>? userRatings;
  final Set<String>? completedTutorialIds;
  final Set<String>? completedLessonKeys;
  final Map<String, bool>? quizResults;
  final Set<String>? focusTopics;
  final List<CompletedWork>? completedWorks;
  final List<RepairComment>? comments;
}

abstract class FirebaseSyncService {
  bool get isCloudSyncActive;

  Future<void> syncUserProfile(String uid, UserProfile profile);
  Future<void> syncPreferences({
    required String uid,
    required Set<String> focusTopics,
    required Set<String> bookmarkedGuideIds,
    required Set<String> favoriteLocalRepairIds,
    required Map<String, int> userRatings,
    required Set<String> completedTutorialIds,
    required Set<String> completedLessonKeys,
    required Map<String, bool> quizResults,
  });

  Future<void> syncActiveRepair(String uid, ActiveRepair repair);
  Future<void> deleteActiveRepair(String uid, String guideId);

  Future<void> syncCompletedWork(String uid, CompletedWork work);
  Future<void> syncComment(RepairComment comment, {String? uid});
  Future<void> updateCommentHelpful(RepairComment comment);
  Future<void> deleteComment(RepairComment comment);

  Future<void> setLocalRepairVerified(String placeId, bool verified);
  Future<void> deleteLocalRepair(String placeId);

  Future<void> publishBroadcastNotification({
    required String id,
    required String title,
    required String body,
    required String type,
  });

  Future<CloudSyncSnapshot?> pullUserData(String uid);
}

/// Real Cloud Firestore sync layer connecting user profiles, favourites,
/// ratings, learning progress, work logs, comments, and admin moderation.
class FirestoreSyncService implements FirebaseSyncService {
  FirestoreSyncService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  bool get isCloudSyncActive => true;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Future<void> syncUserProfile(String uid, UserProfile profile) async {
    try {
      await _userDoc(uid).set(
        {
          'name': profile.name,
          'email': profile.email,
          'phone': profile.phone,
          'location': profile.location,
          'bio': profile.bio,
          if (profile.photoUrl != null) 'photoUrl': profile.photoUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {
      // Offline writes queue safely or retry on next manual sync.
    }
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
    try {
      await _userDoc(uid).collection('meta').doc('state').set(
        {
          'focusTopics': focusTopics.toList(),
          'bookmarkedGuideIds': bookmarkedGuideIds.toList(),
          'favoriteLocalRepairIds': favoriteLocalRepairIds.toList(),
          'userRatings': userRatings,
          'completedTutorialIds': completedTutorialIds.toList(),
          'completedLessonKeys': completedLessonKeys.toList(),
          'quizResults': quizResults,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  @override
  Future<void> syncActiveRepair(String uid, ActiveRepair repair) async {
    try {
      await _userDoc(uid)
          .collection('active_repairs')
          .doc(repair.guideId)
          .set({
        'guideId': repair.guideId,
        'completedSteps': repair.completedSteps.toList()..sort(),
        'updatedAt': repair.updatedAt.toIso8601String(),
      });
    } catch (_) {}
  }

  @override
  Future<void> deleteActiveRepair(String uid, String guideId) async {
    try {
      await _userDoc(uid).collection('active_repairs').doc(guideId).delete();
    } catch (_) {}
  }

  @override
  Future<void> syncCompletedWork(String uid, CompletedWork work) async {
    try {
      final docId = '${work.completedAt.millisecondsSinceEpoch}-${work.id ?? 0}';
      await _userDoc(uid).collection('completed_works').doc(docId).set({
        'guideId': work.guideId,
        'title': work.title,
        'categoryId': work.categoryId,
        'durationMinutes': work.durationMinutes,
        'estimatedSavings': work.estimatedSavings,
        'completedAt': work.completedAt.toIso8601String(),
        'notes': work.notes,
      });
    } catch (_) {}
  }

  @override
  Future<void> syncComment(RepairComment comment, {String? uid}) async {
    try {
      final docId = '${comment.targetType}_${comment.targetId}_${comment.id ?? DateTime.now().millisecondsSinceEpoch}';
      await _firestore.collection('comments').doc(docId).set({
        'targetType': comment.targetType,
        'targetId': comment.targetId,
        'targetTitle': comment.targetTitle,
        'authorName': comment.authorName,
        if (uid != null) 'authorUid': uid,
        'body': comment.body,
        'rating': comment.rating,
        'helpfulCount': comment.helpfulCount,
        'createdAt': comment.createdAt.toIso8601String(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  @override
  Future<void> updateCommentHelpful(RepairComment comment) async {
    try {
      final docId = '${comment.targetType}_${comment.targetId}_${comment.id}';
      await _firestore.collection('comments').doc(docId).set(
        {'helpfulCount': comment.helpfulCount},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  @override
  Future<void> deleteComment(RepairComment comment) async {
    try {
      final docId = '${comment.targetType}_${comment.targetId}_${comment.id}';
      await _firestore.collection('comments').doc(docId).delete();
    } catch (_) {}
  }

  @override
  Future<void> setLocalRepairVerified(String placeId, bool verified) async {
    try {
      await _firestore
          .collection('local_repairs')
          .doc(placeId)
          .update({'verified': verified});
    } catch (_) {}
  }

  @override
  Future<void> deleteLocalRepair(String placeId) async {
    try {
      await _firestore.collection('local_repairs').doc(placeId).delete();
    } catch (_) {}
  }

  @override
  Future<void> publishBroadcastNotification({
    required String id,
    required String title,
    required String body,
    required String type,
  }) async {
    try {
      await _firestore.collection('notifications').doc(id).set({
        'title': title,
        'body': body,
        'type': type,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  @override
  Future<CloudSyncSnapshot?> pullUserData(String uid) async {
    try {
      final metaSnap = await _userDoc(uid)
          .collection('meta')
          .doc('state')
          .get()
          .timeout(const Duration(seconds: 6));

      final data = metaSnap.data();
      if (data == null) {
        return const CloudSyncSnapshot();
      }

      Set<String> readSet(String key) {
        final raw = data[key] as List<dynamic>? ?? const [];
        return raw.map((e) => e.toString()).toSet();
      }

      final rawRatings = data['userRatings'] as Map<String, dynamic>? ?? const {};
      final ratings = <String, int>{};
      rawRatings.forEach((k, v) {
        if (v is num) {
          ratings[k] = v.toInt().clamp(1, 5);
        }
      });

      final rawQuizzes = data['quizResults'] as Map<String, dynamic>? ?? const {};
      final quizzes = <String, bool>{};
      rawQuizzes.forEach((k, v) {
        if (v is bool) {
          quizzes[k] = v;
        }
      });

      return CloudSyncSnapshot(
        focusTopics: readSet('focusTopics'),
        bookmarkedGuideIds: readSet('bookmarkedGuideIds'),
        favoriteLocalRepairIds: readSet('favoriteLocalRepairIds'),
        userRatings: ratings,
        completedTutorialIds: readSet('completedTutorialIds'),
        completedLessonKeys: readSet('completedLessonKeys'),
        quizResults: quizzes,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Safe no-op sync layer used when Firebase is unconfigured or in tests.
class NoOpFirebaseSyncService implements FirebaseSyncService {
  const NoOpFirebaseSyncService();

  @override
  bool get isCloudSyncActive => false;

  @override
  Future<void> syncUserProfile(String uid, UserProfile profile) async {}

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
  }) async {}

  @override
  Future<void> syncActiveRepair(String uid, ActiveRepair repair) async {}

  @override
  Future<void> deleteActiveRepair(String uid, String guideId) async {}

  @override
  Future<void> syncCompletedWork(String uid, CompletedWork work) async {}

  @override
  Future<void> syncComment(RepairComment comment, {String? uid}) async {}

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
