import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/profile/edit_profile_screen.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('edits and persists user profile fields and photo modal',
      (tester) async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
    );
    await provider.initialize();
    await provider.registerUser(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      phone: '+1 555 111 2222',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const EditProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);

    // Open photo picker options modal sheet.
    await tester.tap(find.text('Change photo'));
    await tester.pumpAndSettle();
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);

    // Close modal sheet.
    Navigator.of(tester.element(find.text('Choose from gallery'))).pop();
    await tester.pumpAndSettle();

    // Update name, location, and bio, then save.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Rivera');
    await tester.enterText(fields.at(3), 'Austin, TX');
    await tester.enterText(fields.at(4), 'Weekend plumbing & bike DIYer');

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(provider.userProfile?.name, 'Alex Rivera');
    expect(provider.userProfile?.initials, 'AR');
    expect(provider.userProfile?.location, 'Austin, TX');
    expect(provider.userProfile?.bio, 'Weekend plumbing & bike DIYer');
  });
}
