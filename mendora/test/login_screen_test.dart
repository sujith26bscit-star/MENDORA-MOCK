import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/models/user_profile.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/auth/login_screen.dart';
import 'package:mendora/services/auth_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

class _FakeAuthService implements AuthService {
  bool shouldFail = false;
  String? lastResetEmail;

  @override
  bool get isFirebaseConfigured => true;

  @override
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (shouldFail) {
      throw const AuthException(
        'Incorrect email or password. Please try again.',
      );
    }
    return UserProfile(
      name: 'Alex Morgan',
      email: email.trim().toLowerCase(),
      phone: '+1 555 234 5678',
      createdAt: DateTime(2026, 1, 1),
    );
  }

  @override
  Future<UserProfile> signInAsAdmin({
    required String email,
    required String password,
  }) async {
    throw const AuthException('Access denied');
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    return UserProfile(
      name: name,
      email: email,
      phone: phone,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    lastResetEmail = email;
  }

  @override
  Future<String> verifyPasswordResetCode(String code) async => 'alex@example.com';

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<void> signOut() async {}
}

void main() {
  Future<MendoraProvider> buildProvider(_FakeAuthService auth) async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(
          categories: [
            RepairCategory(
              id: 'plumbing',
              name: 'Plumbing',
              description: 'Leaks and faucets.',
              icon: 'plumbing',
              colorHex: '#1565C0',
            ),
          ],
          guides: [
            RepairGuide(
              id: 'fix-faucet',
              categoryId: 'plumbing',
              title: 'Stop a Dripping Faucet',
              summary: 'Replace a worn washer quickly.',
              difficulty: RepairDifficulty.easy,
              estimatedMinutes: 30,
              estimatedSavings: 95,
              isRecommended: true,
              safetyNote: 'Shut off water first.',
              tools: ['Wrench'],
              materials: ['Washer'],
              steps: [],
            ),
          ],
        ),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      authService: auth,
    );
    await provider.initialize();
    return provider;
  }

  testWidgets('shows Firebase error on invalid credentials then signs in',
      (tester) async {
    final auth = _FakeAuthService()..shouldFail = true;
    final provider = await buildProvider(auth);

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'alex@example.com');
    await tester.enterText(fields.at(1), 'wrongpass123');
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.text('Incorrect email or password. Please try again.'),
      findsOneWidget,
    );
    expect(provider.isRegistered, isFalse);

    auth.shouldFail = false;
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(provider.isRegistered, isTrue);
    expect(provider.userProfile?.email, 'alex@example.com');
    expect(find.text('Recommended for you'), findsOneWidget);
  });

  testWidgets('opens ForgotPasswordScreen and sends verification email',
      (tester) async {
    final auth = _FakeAuthService();
    final provider = await buildProvider(auth);

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      'alex@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Send Verification Email'), findsOneWidget);
    await tester.tap(find.text('Send Verification Email'));
    await tester.pumpAndSettle();

    expect(auth.lastResetEmail, 'alex@example.com');
    expect(find.text('Check your inbox'), findsOneWidget);
  });
}
