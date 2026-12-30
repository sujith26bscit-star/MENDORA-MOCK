import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

abstract class StorageService {
  bool get isFirebaseStorageActive;

  /// Uploads a user profile photo to Firebase Storage and returns its HTTPS URL,
  /// or `null` if Firebase Storage is not configured or upload fails.
  Future<String?> uploadProfilePhoto({
    required String uid,
    required String localFilePath,
  });

  Future<void> deleteProfilePhoto(String uid);

  /// Uploads a photo attached to a local repair recommendation.
  Future<String?> uploadRecommendationPhoto({
    required String placeId,
    required String localFilePath,
  });
}

/// Real Firebase Storage implementation storing user avatars under
/// `avatars/{uid}.jpg` and recommendation photos under `recommendations/`.
class FirebaseStorageService implements StorageService {
  FirebaseStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  bool get isFirebaseStorageActive => true;

  @override
  Future<String?> uploadProfilePhoto({
    required String uid,
    required String localFilePath,
  }) async {
    try {
      final file = File(localFilePath);
      if (!file.existsSync()) {
        return null;
      }
      final ref = _storage.ref().child('avatars').child('$uid.jpg');
      final task = await ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      return await task.ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteProfilePhoto(String uid) async {
    try {
      final ref = _storage.ref().child('avatars').child('$uid.jpg');
      await ref.delete();
    } catch (_) {
      // Safe no-op if object does not exist or offline.
    }
  }

  @override
  Future<String?> uploadRecommendationPhoto({
    required String placeId,
    required String localFilePath,
  }) async {
    try {
      final file = File(localFilePath);
      if (!file.existsSync()) {
        return null;
      }
      final ref = _storage.ref().child('recommendations').child('$placeId.jpg');
      final task = await ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      return await task.ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }
}

/// Safe fallback used when Firebase Storage is not configured or in tests.
class NoOpStorageService implements StorageService {
  const NoOpStorageService();

  @override
  bool get isFirebaseStorageActive => false;

  @override
  Future<String?> uploadProfilePhoto({
    required String uid,
    required String localFilePath,
  }) async =>
      null;

  @override
  Future<void> deleteProfilePhoto(String uid) async {}

  @override
  Future<String?> uploadRecommendationPhoto({
    required String placeId,
    required String localFilePath,
  }) async =>
      null;
}
