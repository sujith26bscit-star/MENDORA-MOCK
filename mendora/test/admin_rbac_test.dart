import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/user_profile.dart';
import 'package:mendora/models/user_role.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/admin/admin_dashboard_screen.dart';
import 'package:mendora/screens/admin/admin_login_screen.dart';
import 'package:mendora/services/auth_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:provider/provider.dart';

class _FakeRoleAuthService implements AuthService {
  _FakeRoleAuthService(this.roleToReturn);

  UserRole roleToReturn;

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
    if (!roleToReturn.canAccessAdminPortal) {
      throw const AuthException(
        'Access denied: this account does not have admin or moderator privileges.',
      );
    }
    return UserProfile(
      name: 'Portal Lead',
      email: email,
      phone: '',
      createdAt: DateTime(2026, 1, 1),
      role: roleToReturn,
    );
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

void main() {
  testWidgets('denies standard user, grants admin, and gates moderator tabs',
      (tester) async {
    final auth = _FakeRoleAuthService(UserRole.user);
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
          home: const AdminLoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'member@mendora.app');
    await tester.enterText(fields.at(1), 'SecretPass1');
    await tester.tap(find.text('Verify Role & Sign In'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Access denied: this account does not have'),
      findsOneWidget,
    );
    expect(provider.canAccessAdminPortal, isFalse);

    // Elevate server claim to moderator: should NOT see Broadcast tab.
    auth.roleToReturn = UserRole.moderator;
    await tester.tap(find.text('Verify Role & Sign In'));
    await tester.pumpAndSettle();

    expect(provider.currentRole, UserRole.moderator);
    expect(find.text('MODERATOR'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Users & Recommendations'), findsOneWidget);
    expect(find.text('Broadcast'), findsNothing);
  });

  testWidgets('Admin Overview tab renders user and recommendation statistics',
      (tester) async {
    final auth = _FakeRoleAuthService(UserRole.admin);
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      authService: auth,
    );
    await provider.initialize();
    await provider.signInAsAdmin(
      email: 'admin@mendora.app',
      password: 'AdminPassword1!',
    );

    final stats = provider.computeAdminStatistics();
    expect(stats.totalRecommendations, provider.localRepairs.length);
    expect(stats.weeklyActivity.length, 7);

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ADMIN'), findsOneWidget);
    expect(find.text('Users & Recommendations'), findsOneWidget);
    expect(find.text('Broadcast'), findsOneWidget);
    expect(find.text('7-Day Activity'), findsOneWidget);
    expect(find.text('Verification Health'), findsOneWidget);
  });

  testWidgets('AdminDashboardScreen blocks direct access for non-admin role',
      (tester) async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
    );
    await provider.initialize();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Access Denied'), findsOneWidget);
  });
}
