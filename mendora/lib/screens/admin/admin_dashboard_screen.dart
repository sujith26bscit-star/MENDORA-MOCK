import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/icon_mapper.dart';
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
      length: role.canBroadcastNotifications ? 4 : 3,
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
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              const Tab(text: 'Overview'),
              Tab(text: 'Local Pros (${places.length})'),
              Tab(text: 'Comments (${comments.length})'),
              if (role.canBroadcastNotifications) const Tab(text: 'Broadcast'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Executive analytics & statistics overview
            _OverviewStatsTab(provider: provider),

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

class _OverviewStatsTab extends StatelessWidget {
  const _OverviewStatsTab({required this.provider});

  final MendoraProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final stats = provider.computeAdminStatistics();
    final verifiedRatio = stats.totalRecommendations == 0
        ? 0.0
        : (stats.verifiedRecommendations / stats.totalRecommendations)
            .clamp(0.0, 1.0);
    final maxBarValue = stats.weeklyActivity
        .fold<int>(1, (maxVal, entry) => entry.count > maxVal ? entry.count : maxVal);
    final maxCatValue = stats.categoryBreakdown.fold<int>(
      1,
      (maxVal, row) {
        final total = row.prosCount + row.guidesCount;
        return total > maxVal ? total : maxVal;
      },
    );

    return ListView(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      children: [
        // Executive summary hero card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient:
                isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(isDark ? 65 : 55),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(36),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.insights_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'ANALYTICS OVERVIEW',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    provider.isLocalRepairsFromFirebase
                        ? 'Live Firestore'
                        : 'Local Snapshot',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withAlpha(220),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Users & Recommendations',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${(verifiedRatio * 100).round()}% of local repair pros verified • '
                '${stats.averageRating.toStringAsFixed(1)}★ avg rating',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withAlpha(225),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _HeroStat(
                      value: '${stats.totalUsers}',
                      label: 'Active users',
                    ),
                  ),
                  Expanded(
                    child: _HeroStat(
                      value: '${stats.totalRecommendations}',
                      label: 'Local pros',
                    ),
                  ),
                  Expanded(
                    child: _HeroStat(
                      value: '${stats.totalGuides}',
                      label: 'DIY guides',
                    ),
                  ),
                  Expanded(
                    child: _HeroStat(
                      value: '${stats.totalComments}',
                      label: 'Comments',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spacingMd),

        // 2x2 KPI metrics grid
        Row(
          children: [
            Expanded(
              child: MetricStatCard(
                label: 'Verified pros',
                value: '${stats.verifiedRecommendations}',
                icon: Icons.verified_rounded,
                accentColor: AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MetricStatCard(
                label: 'Pending review',
                value: '${stats.pendingRecommendations}',
                icon: Icons.pending_actions_rounded,
                accentColor: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: MetricStatCard(
                label: 'Top rated (4.5+★)',
                value: '${stats.topRatedCount}',
                icon: Icons.star_rounded,
                accentColor: AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MetricStatCard(
                label: 'Avg rating',
                value: stats.totalRecommendations == 0
                    ? '—'
                    : '${stats.averageRating.toStringAsFixed(1)}★',
                icon: Icons.analytics_outlined,
              ),
            ),
          ],
        ),

        // Weekly Activity Bar Chart
        const SizedBox(height: AppConstants.spacingLg),
        Text('7-Day Activity', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Completed repairs & community comments per day',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 120,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: stats.weeklyActivity.map((entry) {
                      final ratio = entry.count / maxBarValue;
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${entry.count}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              width: 18,
                              height: (ratio * 72).clamp(6.0, 72.0),
                              decoration: BoxDecoration(
                                color: entry.count > 0
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              entry.day,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Verification health bar
        const SizedBox(height: AppConstants.spacingLg),
        Text('Verification Health', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${stats.verifiedRecommendations} verified • '
                      '${stats.pendingRecommendations} pending',
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      '${(verifiedRatio * 100).round()}%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: verifiedRatio,
                    minHeight: 8,
                    backgroundColor: AppColors.warning.withAlpha(45),
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Recommendations by Category Breakdown
        if (stats.categoryBreakdown.isNotEmpty) ...[
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            'Recommendations by Category',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Column(
                children: stats.categoryBreakdown.map((row) {
                  final total = row.prosCount + row.guidesCount;
                  final ratio = (total / maxCatValue).clamp(0.0, 1.0);
                  final color = AppColors.fromHex(row.category.colorHex);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              IconMapper.fromName(row.category.icon),
                              size: 16,
                              color: isDark ? Colors.white : color,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                row.category.name,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${row.guidesCount} guides • ${row.prosCount} pros',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],

        // Recent Community Comments Feed
        if (provider.allComments.isNotEmpty) ...[
          const SizedBox(height: AppConstants.spacingLg),
          Text('Recent Activity', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          ...provider.allComments.take(3).map(
                (comment) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          comment.authorInitials,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      title: Text(
                        '${comment.authorName} rated ${comment.rating}★',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        '${comment.targetTitle} • '
                        '${DateFormatter.formatRelative(comment.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: Colors.white.withAlpha(215),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
