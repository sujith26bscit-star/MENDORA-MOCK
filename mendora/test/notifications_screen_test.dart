import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/core/theme/app_theme.dart';
import 'package:mendora/providers/mendora_provider.dart';
import 'package:mendora/screens/notifications/notifications_screen.dart';
import 'package:mendora/services/comment_service.dart';
import 'package:mendora/services/guide_repository.dart';
import 'package:mendora/services/notification_service.dart';
import 'package:mendora/services/work_log_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('delivers test alert, marks read, and filters unread',
      (tester) async {
    final provider = MendoraProvider(
      guideRepository: GuideRepository(
        preloaded: const GuideCatalog(categories: [], guides: []),
      ),
      workLogService: InMemoryWorkLogService(),
      commentService: InMemoryCommentService(),
      notificationService: InMemoryNotificationService(seedDefaults: true),
    );
    await provider.initialize();

    expect(provider.unreadNotificationsCount, 2);

    await tester.pumpWidget(
      ChangeNotifierProvider<MendoraProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NotificationsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Local Preview'), findsOneWidget);
    expect(find.text('Welcome to Mendora!'), findsOneWidget);

    await tester.tap(find.text('Test alert'));
    await tester.pumpAndSettle();
    expect(find.text('Live Repair Alert'), findsOneWidget);
    expect(provider.unreadNotificationsCount, 3);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(provider.unreadNotificationsCount, 0);

    await tester.tap(find.widgetWithText(FilterChip, 'Unread (0)'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up!'), findsOneWidget);
  });
}
