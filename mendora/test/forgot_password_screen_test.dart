import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/user_profile.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/auth/forgot_password_screen.dart';
import 'package:mendora/services/auth_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _FakeResetAuthService implements AuthService {
  String? sentEmail;
  String? verifiedCode;
  String? confirmedPassword;

  @override
  bool get isFirebaseConfigured => true;

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw const AuthException('Not used');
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
  Future<void> sendPasswordResetEmail(String email) async {
    sentEmail = email;
  }

  @override
  Future<String> verifyPasswordResetCode(String code) async {
    if (code != 'VALID-CODE') {
      throw const AuthException(
        'Invalid verification code. Please check and try again.',
      );
    }
    verifiedCode = code;
    return 'alex@example.com';
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    confirmedPassword = newPassword;
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('completes email verification reset flow with code confirmation',
      (tester) async {
    final auth = _FakeResetAuthService();
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      authService: auth,
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ForgotPasswordScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Validation on empty submit.
    await tester.tap(find.text('Send Verification Email'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your email address'), findsOneWidget);

    // Send verification email.
    await tester.enterText(find.byType(TextFormField), 'alex@example.com');
    await tester.tap(find.text('Send Verification Email'));
    await tester.pumpAndSettle();

    expect(auth.sentEmail, 'alex@example.com');
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.text('Resend in 60s'), findsOneWidget);

    // Expand in-app reset code verification and submit new password.
    await tester.ensureVisible(find.text('Have a verification reset code?'));
    await tester.tap(find.text('Have a verification reset code?'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'VALID-CODE');
    await tester.enterText(fields.at(1), 'NewPass123');
    await tester.enterText(fields.at(2), 'NewPass123');

    await tester.ensureVisible(find.text('Verify & Update Password'));
    await tester.tap(find.text('Verify & Update Password'));
    await tester.pumpAndSettle();

    expect(auth.verifiedCode, 'VALID-CODE');
    expect(auth.confirmedPassword, 'NewPass123');
    expect(find.text('Password reset complete!'), findsOneWidget);
  });
}
