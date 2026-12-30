import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_category.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/auth/register_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

void main() {
  Future<MendoraProvider> buildProvider() async {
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
    );
    await provider.initialize();
    return provider;
  }

  testWidgets('validates fields and registers user profile', (tester) async {
    final provider = await buildProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Submit empty form to trigger validation errors.
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
    expect(find.text('Please create a password'), findsOneWidget);

    // Fill valid registration fields.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Morgan');
    await tester.enterText(fields.at(1), 'alex@example.com');
    await tester.enterText(fields.at(2), '+1 555 234 5678');
    await tester.enterText(fields.at(3), 'Mendora2026!');
    await tester.pumpAndSettle();

    expect(find.text('Strong'), findsOneWidget);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(provider.isRegistered, isTrue);
    expect(provider.userProfile?.name, 'Alex Morgan');
    expect(provider.userProfile?.email, 'alex@example.com');
    expect(provider.userProfile?.phone, '+1 555 234 5678');
    expect(find.text('Recommended for you'), findsOneWidget);
  });
}
