import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthService {
  bool get isFirebaseConfigured;

  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  });

  /// Authenticates an admin or moderator strictly by verifying the server-set
  /// Firebase custom claim `role` on a freshly refreshed ID token.
  Future<UserProfile> signInAsAdmin({
    required String email,
    required String password,
  });

  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  Future<void> sendPasswordResetEmail(String email);

  Future<String> verifyPasswordResetCode(String code);

  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  });

  Future<void> signOut();
}

/// Real Firebase Authentication implementation.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  bool get isFirebaseConfigured => true;

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Sign in failed. Please try again.');
      }
      final tokenResult = await user.getIdTokenResult();
      final role = UserRole.fromClaim(tokenResult.claims?['role']);
      final fallbackName = (user.email ?? email).split('@').first;
      return UserProfile(
        uid: user.uid,
        name: (user.displayName?.trim().isNotEmpty ?? false)
            ? user.displayName!.trim()
            : fallbackName,
        email: user.email ?? email.trim().toLowerCase(),
        phone: user.phoneNumber ?? '',
        photoUrl: user.photoURL,
        createdAt: user.metadata.creationTime ?? DateTime.now(),
        role: role,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthException(
        'Unable to sign in right now. Check your connection and try again.',
      );
    }
  }

  @override
  Future<UserProfile> signInAsAdmin({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Sign in failed. Please try again.');
      }

      // Force token refresh so revoked or newly granted role claims take effect immediately.
      final tokenResult = await user.getIdTokenResult(true);
      final role = UserRole.fromClaim(tokenResult.claims?['role']);
      if (!role.canAccessAdminPortal) {
        await _auth.signOut();
        throw const AuthException(
          'Access denied: this account does not have admin or moderator privileges.',
        );
      }

      final fallbackName = (user.email ?? email).split('@').first;
      return UserProfile(
        uid: user.uid,
        name: (user.displayName?.trim().isNotEmpty ?? false)
            ? user.displayName!.trim()
            : fallbackName,
        email: user.email ?? email.trim().toLowerCase(),
        phone: user.phoneNumber ?? '',
        photoUrl: user.photoURL,
        createdAt: user.metadata.creationTime ?? DateTime.now(),
        role: role,
      );
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthException(
        'Unable to verify admin credentials. Please try again.',
      );
    }
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Registration failed. Please try again.');
      }
      await user.updateDisplayName(name.trim());
      return UserProfile(
        uid: user.uid,
        name: name.trim(),
        email: user.email ?? email.trim().toLowerCase(),
        phone: phone.trim(),
        createdAt: user.metadata.creationTime ?? DateTime.now(),
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthException(
        'Unable to create your account right now. Please try again.',
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthException(
        'Could not send password reset email. Please try again.',
      );
    }
  }

  @override
  Future<String> verifyPasswordResetCode(String code) async {
    try {
      return await _auth.verifyPasswordResetCode(code.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthException(
        'Could not verify the reset code. Please try again.',
      );
    }
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    try {
      await _auth.confirmPasswordReset(
        code: code.trim(),
        newPassword: newPassword,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthException(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthException(
        'Could not update your password. Please try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _mapFirebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6–8 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase Console.';
      case 'expired-action-code':
        return 'This verification link or code has expired. Request a new one.';
      case 'invalid-action-code':
        return 'Invalid verification code. Please check and try again.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }
}

/// Safe fallback used when Firebase has not yet been configured in the project.
/// Keeps the app runnable without crashing before `flutterfire configure`.
class UnconfiguredAuthService implements AuthService {
  const UnconfiguredAuthService();

  static const String _setupMessage =
      'Firebase is not configured yet. Add android/app/google-services.json '
      'or run `flutterfire configure` to enable live authentication.';

  @override
  bool get isFirebaseConfigured => false;

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw const AuthException(_setupMessage);
  }

  @override
  Future<UserProfile> signInAsAdmin({
    required String email,
    required String password,
  }) async {
    throw const AuthException(
      'Admin login requires Firebase Auth with server-assigned role custom '
      'claims (`role: "admin"` or `"moderator"`). Connect Firebase first.',
    );
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    // Allow local-only profile registration before Firebase is connected.
    return UserProfile(
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    throw const AuthException(_setupMessage);
  }

  @override
  Future<String> verifyPasswordResetCode(String code) async {
    throw const AuthException(_setupMessage);
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    throw const AuthException(_setupMessage);
  }

  @override
  Future<void> signOut() async {}
}
