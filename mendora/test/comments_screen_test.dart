import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/models/repair_comment.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/comments/repair_comments_screen.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('posts comment, toggles helpful, deletes and undoes',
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
      phone: '+1 555 234 5678',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const RepairCommentsScreen(
            targetType: CommentTargetType.guide,
            targetId: 'fix-dripping-faucet',
            targetTitle: 'Stop a Dripping Kitchen Faucet',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No comments yet'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Shutting both valves first made this super easy!',
    );
    await tester.tap(find.byTooltip('Post comment'));
    await tester.pumpAndSettle();

    expect(
      find.text('Shutting both valves first made this super easy!'),
      findsOneWidget,
    );
    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('Helpful (0)'), findsOneWidget);

    await tester.tap(find.text('Helpful (0)'));
    await tester.pumpAndSettle();
    expect(find.text('Helpful (1)'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete comment'));
    await tester.pumpAndSettle();
    expect(find.text('No comments yet'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(
      find.text('Shutting both valves first made this super easy!'),
      findsOneWidget,
    );
  });
}
