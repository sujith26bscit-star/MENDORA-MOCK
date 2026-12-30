import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/app_notification.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';

enum _NotificationFilter { all, unread, tips, milestones }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  _NotificationFilter _filter = _NotificationFilter.all;

  IconData _iconFor(String type) => switch (type) {
        NotificationType.tip => Icons.tips_and_updates_outlined,
        NotificationType.repair => Icons.handyman_outlined,
        NotificationType.comment => Icons.chat_bubble_outline_rounded,
        NotificationType.milestone => Icons.workspace_premium_rounded,
        _ => Icons.notifications_outlined,
      };

  Color _colorFor(String type) => switch (type) {
        NotificationType.tip => AppColors.accent,
        NotificationType.repair => AppColors.primary,
        NotificationType.comment => const Color(0xFF4338CA),
        NotificationType.milestone => AppColors.success,
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final fcmActive = provider.isFirebaseMessagingActive;
    final token = provider.fcmDeviceToken;

    final filtered = provider.notifications.where((item) {
      return switch (_filter) {
        _NotificationFilter.all => true,
        _NotificationFilter.unread => !item.isRead,
        _NotificationFilter.tips => item.type == NotificationType.tip,
        _NotificationFilter.milestones =>
          item.type == NotificationType.milestone ||
              item.type == NotificationType.repair,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (provider.unreadNotificationsCount > 0)
            TextButton(
              onPressed: provider.markAllNotificationsRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: Column(
        children: [
          // FCM Live Status & Filter Chips
          Container(
            width: double.infinity,
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              10,
              AppConstants.spacingMd,
              10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (fcmActive
                                ? AppColors.success
                                : AppColors.warning)
                            .withAlpha(24),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            fcmActive
                                ? Icons.cloud_done_rounded
                                : Icons.notifications_paused_outlined,
                            size: 13,
                            color: fcmActive
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            fcmActive ? 'FCM Live' : 'Local Preview',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: fcmActive
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        await provider.pushLocalNotification(
                          title: 'Live Repair Alert',
                          body:
                              'New mobile & laptop maintenance tips are ready to explore!',
                          type: NotificationType.tip,
                        );
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Test notification delivered.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.bolt_rounded, size: 16),
                      label: const Text('Test alert'),
                    ),
                  ],
                ),
                if (token != null && token.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: token));
                      if (!context.mounted) {
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('FCM token copied to clipboard.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.vpn_key_outlined,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'FCM Token: ${token.length > 28 ? '${token.substring(0, 28)}...' : token}',
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.copy_rounded, size: 13),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All'),
                        selected: _filter == _NotificationFilter.all,
                        onSelected: (_) =>
                            setState(() => _filter = _NotificationFilter.all),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Unread (${provider.unreadNotificationsCount})',
                        ),
                        selected: _filter == _NotificationFilter.unread,
                        onSelected: (_) => setState(
                          () => _filter = _NotificationFilter.unread,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Tips'),
                        selected: _filter == _NotificationFilter.tips,
                        onSelected: (_) =>
                            setState(() => _filter = _NotificationFilter.tips),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Milestones'),
                        selected: _filter == _NotificationFilter.milestones,
                        onSelected: (_) => setState(
                          () => _filter = _NotificationFilter.milestones,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: theme.colorScheme.outline, height: 1),

          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.notifications_none_rounded,
                    title: 'All caught up!',
                    message:
                        'Real-time Firebase notifications, repair tips, and milestone alerts will appear here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final color = _colorFor(item.type);

                      return Dismissible(
                        key: ValueKey('notif-${item.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.white,
                          ),
                        ),
                        onDismissed: (_) =>
                            provider.deleteNotification(item.id),
                        child: Container(
                          decoration: BoxDecoration(
                            color: item.isRead
                                ? theme.colorScheme.surface
                                : theme.colorScheme.primaryContainer.withAlpha(
                                    isDark ? 95 : 130,
                                  ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: item.isRead
                                  ? theme.colorScheme.outline
                                  : theme.colorScheme.primary.withAlpha(85),
                            ),
                            boxShadow:
                                isDark ? null : AppColors.cardShadowLight,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () =>
                                  provider.markNotificationRead(item.id),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color:
                                            color.withAlpha(isDark ? 55 : 22),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Icon(
                                        _iconFor(item.type),
                                        color: isDark ? Colors.white : color,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title,
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: item.isRead
                                                        ? FontWeight.w600
                                                        : FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              if (!item.isRead)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: theme
                                                        .colorScheme.primary,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            item.body,
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            DateFormatter.formatRelative(
                                              item.createdAt,
                                            ),
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
