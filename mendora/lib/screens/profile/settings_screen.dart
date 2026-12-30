import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/profile_avatar.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_login_screen.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../favourites/favourites_screen.dart';
import '../notifications/notifications_screen.dart';
import '../onboarding/onboarding_screen.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmClearHistory(
    BuildContext context,
    MendoraProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear work history?'),
        content: const Text(
          'This removes all in-progress checklists and completed repair logs '
          'from this device. Bookmarks and focus topics will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.clearWorkHistory();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Work history cleared.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MendoraProvider>();
    final profile = provider.userProfile;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.settingsTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          Text('Account', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: profile == null
                ? Padding(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_add_alt_1_rounded,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Guest profile',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Register to personalize your Mendora profile.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const LoginScreen(isStandalone: true),
                                  ),
                                );
                              },
                              child: const Text('Sign in'),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const RegisterScreen(isStandalone: true),
                                  ),
                                );
                              },
                              child: const Text('Register'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Row(
                        children: [
                          ProfileAvatar(
                            initials: profile.initials,
                            photoPath: profile.photoPath,
                            photoUrl: profile.photoUrl,
                            size: 54,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile.email,
                                  style: theme.textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (profile.location.isNotEmpty)
                                  Text(
                                    profile.location,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                else if (profile.phone.isNotEmpty)
                                  Text(
                                    profile.phone,
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const EditProfileScreen(),
                                ),
                              );
                            },
                            tooltip: 'Edit profile',
                            icon: Icon(
                              Icons.edit_outlined,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          IconButton(
                            onPressed: () async {
                              await provider.signOut();
                              if (!context.mounted) {
                                return;
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Signed out of local profile.'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            tooltip: 'Sign out',
                            icon: const Icon(Icons.logout_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Appearance', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme mode', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto_rounded, size: 18),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_rounded, size: 18),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_rounded, size: 18),
                        ),
                      ],
                      selected: {provider.themeMode},
                      onSelectionChanged: (selection) {
                        provider.setThemeMode(selection.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(AppStrings.focusTopicsTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            AppStrings.focusTopicsSubtitle,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: provider.categories.map((category) {
                  final selected = provider.focusTopics.contains(category.id);
                  return FilterChip(
                    label: Text(category.name),
                    selected: selected,
                    onSelected: (_) => provider.toggleFocusTopic(category.id),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Notifications', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text('Push notifications'),
                  subtitle: Text(
                    provider.isFirebaseMessagingActive
                        ? 'Connected to Firebase Cloud Messaging'
                        : 'Enable alerts (connect Firebase for live push)',
                  ),
                  value: provider.notificationsEnabled,
                  onChanged: (value) async {
                    final active =
                        await provider.setNotificationsEnabled(value);
                    if (!context.mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          active
                              ? 'Notifications enabled.'
                              : (value
                                  ? 'Notification permission denied.'
                                  : 'Notifications turned off.'),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.tips_and_updates_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text('Repair tips topic'),
                  subtitle: const Text(
                    'Weekly maintenance alerts (mendora_tips)',
                  ),
                  value: provider.tipsTopicSubscribed,
                  onChanged: provider.setTipsTopicSubscribed,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.inbox_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text('Open notification center'),
                  subtitle: Text(
                    '${provider.unreadNotificationsCount} unread alerts',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Firebase & Cloud Sync', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                _CloudStatusTile(
                  icon: Icons.verified_user_outlined,
                  title: 'Firebase Authentication',
                  connected: provider.isFirebaseConfigured,
                ),
                const Divider(height: 1),
                _CloudStatusTile(
                  icon: Icons.cloud_outlined,
                  title: 'Cloud Firestore',
                  connected: provider.isCloudSyncActive,
                ),
                const Divider(height: 1),
                _CloudStatusTile(
                  icon: Icons.photo_library_outlined,
                  title: 'Firebase Storage (Avatars)',
                  connected: provider.isFirebaseStorageActive,
                ),
                const Divider(height: 1),
                _CloudStatusTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Firebase Cloud Messaging',
                  connected: provider.isFirebaseMessagingActive,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.sync_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Sync data now'),
                  subtitle: Text(
                    provider.lastSyncedAt == null
                        ? 'Upload profile, favourites, ratings & progress'
                        : 'Last synced at ${provider.lastSyncedAt!.hour.toString().padLeft(2, '0')}:${provider.lastSyncedAt!.minute.toString().padLeft(2, '0')}',
                  ),
                  trailing: provider.isSyncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: () async {
                            final ok = await provider.syncAllToCloud();
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'All Mendora data synced to Firestore!'
                                      : 'Sign in with Firebase first to enable cloud sync.',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: const Text('Sync'),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Data & storage', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withAlpha(20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                  ),
                  title: const Text('Saved favourites'),
                  subtitle: Text(
                    '${provider.bookmarkedGuideIds.length} guides • '
                    '${provider.favoriteLocalRepairIds.length} local pros',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FavouritesScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.slideshow_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text('Replay app tour'),
                  subtitle: const Text(
                    'Review Mendora\'s features and workflow',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OnboardingScreen(isReplay: true),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.admin_panel_settings_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text('Admin Portal'),
                  subtitle: Text(
                    provider.canAccessAdminPortal
                        ? '${provider.currentRole.label} • Open moderation console'
                        : 'Role-based access for admins & moderators',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => provider.canAccessAdminPortal
                            ? const AdminDashboardScreen()
                            : const AdminLoginScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withAlpha(22),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.delete_sweep_outlined,
                      color: AppColors.danger,
                      size: 20,
                    ),
                  ),
                  title: const Text('Clear work history'),
                  subtitle: const Text(
                    'Remove active checklists and completed repair entries',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _confirmClearHistory(context, provider),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('About Mendora', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppConstants.appName} v${AppConstants.appVersion}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Offline-first Android repair assistant storing your work '
                    'progress locally on device with SQLite.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withAlpha(140),
                      borderRadius:
                          BorderRadius.circular(AppConstants.radiusSm),
                      border: Border.all(
                        color: theme.colorScheme.primary.withAlpha(45),
                      ),
                    ),
                    child: Text(
                      AppStrings.safetyDisclaimer,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CloudStatusTile extends StatelessWidget {
  const _CloudStatusTile({
    required this.icon,
    required this.title,
    required this.connected,
  });

  final IconData icon;
  final String title;
  final bool connected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = connected ? AppColors.success : AppColors.warning;

    return ListTile(
      dense: true,
      leading: Icon(icon, color: theme.colorScheme.primary, size: 20),
      title: Text(title, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface, fontWeight: FontWeight.w600)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: statusColor.withAlpha(22),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          connected ? 'Connected' : 'Local mode',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: statusColor,
          ),
        ),
      ),
    );
  }
}
