import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../models/app_notification.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/metric_stat_card.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _broadcastTitleController =
      TextEditingController();
  final TextEditingController _broadcastBodyController =
      TextEditingController();

  @override
  void dispose() {
    _broadcastTitleController.dispose();
    _broadcastBodyController.dispose();
    super.dispose();
  }

  Future<void> _sendBroadcast(MendoraProvider provider) async {
    final title = _broadcastTitleController.text.trim();
    final body = _broadcastBodyController.text.trim();
    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter both a broadcast title and message.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await provider.pushLocalNotification(
      title: title,
      body: body,
      type: NotificationType.system,
    );
    _broadcastTitleController.clear();
    _broadcastBodyController.clear();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Announcement pushed to Notification Center.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MendoraProvider>();
    final role = provider.currentRole;

    // Strict client-side RBAC guard (server Firestore rules also enforce claims).
    if (!role.canAccessAdminPortal) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Console')),
        body: EmptyStateView(
          icon: Icons.gpp_bad_outlined,
          title: 'Access Denied',
          message:
              'Your account role (${role.label}) does not have permission to access the Admin Console.',
          actionLabel: 'Go Back',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    final places = provider.localRepairs;
    final unverifiedCount = places.where((p) => !p.verified).length;
    final comments = provider.allComments;

    return DefaultTabController(
      length: role.canBroadcastNotifications ? 3 : 2,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Text('Admin Console'),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  role.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              onPressed: () async {
                await provider.signOut();
                if (!context.mounted) {
                  return;
                }
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Local Pros (${places.length})'),
              Tab(text: 'Comments (${comments.length})'),
              if (role.canBroadcastNotifications) const Tab(text: 'Broadcast'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Local repair moderation tab
            ListView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MetricStatCard(
                        label: 'Unverified',
                        value: '$unverifiedCount',
                        icon: Icons.pending_actions_rounded,
                        accentColor: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricStatCard(
                        label: 'Total pros',
                        value: '${places.length}',
                        icon: Icons.storefront_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...places.map(
                  (place) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          place.verified
                              ? Icons.verified_rounded
                              : Icons.storefront_outlined,
                          color: place.verified
                              ? AppColors.success
                              : theme.textTheme.bodySmall?.color,
                        ),
                        title: Text(place.name),
                        subtitle: Text(
                          '${place.city} • ${place.verified ? 'Verified' : 'Pending review'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (role.canVerifyLocalRepairs)
                              IconButton(
                                tooltip: place.verified
                                    ? 'Remove verification'
                                    : 'Verify shop',
                                onPressed: () =>
                                    provider.adminTogglePlaceVerified(place.id),
                                icon: Icon(
                                  place.verified
                                      ? Icons.verified_user_rounded
                                      : Icons.check_circle_outline_rounded,
                                  color: place.verified
                                      ? AppColors.success
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            if (role.canDeleteRecommendations)
                              IconButton(
                                tooltip: 'Delete recommendation',
                                onPressed: () =>
                                    provider.adminDeleteLocalRepair(place.id),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.danger,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Comment moderation tab
            comments.isEmpty
                ? const EmptyStateView(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No comments to review',
                    message: 'All community comments are clear.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: comments.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final comment = comments[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            comment.authorName,
                            style: theme.textTheme.titleSmall,
                          ),
                          subtitle: Text(
                            '${comment.targetTitle}\n"${comment.body}"',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          isThreeLine: true,
                          trailing: role.canModerateComments
                              ? IconButton(
                                  tooltip: 'Remove comment',
                                  onPressed: () =>
                                      provider.adminDeleteComment(comment),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.danger,
                                  ),
                                )
                              : null,
                        ),
                      );
                    },
                  ),

            // Admin-only notification broadcast tab
            if (role.canBroadcastNotifications)
              ListView(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Broadcast announcement',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Admin-only action: sends an alert to the in-app Notification Center.',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _broadcastTitleController,
                            decoration: const InputDecoration(
                              labelText: 'Title',
                              hintText: 'e.g. Summer AC Maintenance Reminder',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _broadcastBodyController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Message',
                              hintText: 'Share an urgent tip or app update...',
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => _sendBroadcast(provider),
                            icon: const Icon(Icons.campaign_outlined),
                            label: const Text('Send Broadcast'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
