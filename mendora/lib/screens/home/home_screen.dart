import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../models/repair_category.dart';
import '../../models/repair_guide.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/guide_card.dart';
import '../../widgets/topic_chip_card.dart';
import '../guide_detail/guide_detail_screen.dart';
import '../topics/topic_guides_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenTopicsTab,
    required this.onOpenTrackerTab,
  });

  final VoidCallback onOpenTopicsTab;
  final VoidCallback onOpenTrackerTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openGuide(BuildContext context, RepairGuide guide) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GuideDetailScreen(guideId: guide.id),
      ),
    );
  }

  void _openCategory(BuildContext context, RepairCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicGuidesScreen(category: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final isSearching = _query.trim().isNotEmpty;
    final searchResults =
        isSearching ? provider.searchGuides(_query) : const <RepairGuide>[];
    final recommended = provider.recommendedGuides;
    final activeRepairs = provider.activeRepairs;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Crisp white header strip
            SliverToBoxAdapter(
              child: Container(
                color: theme.colorScheme.surface,
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  14,
                  AppConstants.spacingMd,
                  14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: isDark
                            ? AppColors.heroGradientDark
                            : AppColors.heroGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withAlpha(55),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            AppConstants.appTagline,
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.offline_pin_rounded,
                            size: 14,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Offline',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Divider(color: theme.colorScheme.outline, height: 1),
            ),

            // Signature blue gradient hero card + white search bar
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingMd,
                AppConstants.spacingMd,
                AppConstants.spacingMd,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isSearching) ...[
                      _HeroDashboardCard(
                        completedCount: provider.completedCount,
                        activeCount: provider.activeCount,
                        estimatedSavings: provider.totalEstimatedSavings,
                        isDark: isDark,
                        onOpenTracker: widget.onOpenTrackerTab,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                    ],
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: isDark ? null : AppColors.cardShadowLight,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: AppStrings.searchHint,
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          suffixIcon: isSearching
                              ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (isSearching)
              SliverPadding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                sliver: searchResults.isEmpty
                    ? const SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No matching guides',
                          message:
                              'Try searching for another tool, symptom, or repair topic.',
                        ),
                      )
                    : SliverList.separated(
                        itemCount: searchResults.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final guide = searchResults[index];
                          return GuideCard(
                            guide: guide,
                            category: provider.categoryById(guide.categoryId),
                            activeRepair: provider.activeRepairFor(guide.id),
                            isBookmarked: provider.isBookmarked(guide.id),
                            isCompleted: provider.isGuideCompleted(guide.id),
                            onTap: () => _openGuide(context, guide),
                            onToggleBookmark: () =>
                                provider.toggleBookmark(guide.id),
                          );
                        },
                      ),
              )
            else ...[
              if (activeRepairs.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                    AppConstants.spacingMd,
                    AppConstants.spacingSm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: AppStrings.continueRepair,
                      actionLabel: AppStrings.seeAll,
                      onAction: widget.onOpenTrackerTab,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                  ),
                  sliver: SliverList.separated(
                    itemCount:
                        activeRepairs.length > 2 ? 2 : activeRepairs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final active = activeRepairs[index];
                      final guide = provider.guideById(active.guideId);
                      if (guide == null) {
                        return const SizedBox.shrink();
                      }
                      return GuideCard(
                        guide: guide,
                        category: provider.categoryById(guide.categoryId),
                        activeRepair: active,
                        isBookmarked: provider.isBookmarked(guide.id),
                        onTap: () => _openGuide(context, guide),
                        onToggleBookmark: () =>
                            provider.toggleBookmark(guide.id),
                      );
                    },
                  ),
                ),
              ],
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  AppConstants.spacingLg,
                  AppConstants.spacingMd,
                  AppConstants.spacingSm,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: AppStrings.browseTopics,
                    actionLabel: AppStrings.seeAll,
                    onAction: widget.onOpenTopicsTab,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 128,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingMd,
                      2,
                      AppConstants.spacingMd,
                      6,
                    ),
                    itemCount: provider.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final category = provider.categories[index];
                      final count =
                          provider.guidesForCategory(category.id).length;
                      return SizedBox(
                        width: 146,
                        child: TopicChipCard(
                          category: category,
                          guideCount: count,
                          isFocused:
                              provider.focusTopics.contains(category.id),
                          onTap: () => _openCategory(context, category),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  AppConstants.spacingLg,
                  AppConstants.spacingMd,
                  AppConstants.spacingSm,
                ),
                sliver: const SliverToBoxAdapter(
                  child: SectionHeader(
                    title: AppStrings.recommendedForYou,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  0,
                  AppConstants.spacingMd,
                  AppConstants.spacingLg,
                ),
                sliver: SliverList.separated(
                  itemCount: recommended.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final guide = recommended[index];
                    return GuideCard(
                      guide: guide,
                      category: provider.categoryById(guide.categoryId),
                      activeRepair: provider.activeRepairFor(guide.id),
                      isBookmarked: provider.isBookmarked(guide.id),
                      isCompleted: provider.isGuideCompleted(guide.id),
                      onTap: () => _openGuide(context, guide),
                      onToggleBookmark: () => provider.toggleBookmark(guide.id),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroDashboardCard extends StatelessWidget {
  const _HeroDashboardCard({
    required this.completedCount,
    required this.activeCount,
    required this.estimatedSavings,
    required this.isDark,
    required this.onOpenTracker,
  });

  final int completedCount;
  final int activeCount;
  final double estimatedSavings;
  final bool isDark;
  final VoidCallback onOpenTracker;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isDark ? AppColors.heroGradientDark : AppColors.heroGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(isDark ? 70 : 65),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -32,
            right: -24,
            child: Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(22),
              ),
            ),
          ),
          Positioned(
            bottom: -44,
            left: -20,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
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
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'REPAIR DASHBOARD',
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
                    InkWell(
                      onTap: onOpenTracker,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'View log',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  AppStrings.homeGreetingTitle,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.homeGreetingSubtitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Colors.white.withAlpha(225),
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(28),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withAlpha(42),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          value: '$completedCount',
                          label: 'Completed',
                        ),
                      ),
                      _HeroDivider(),
                      Expanded(
                        child: _HeroMetric(
                          value: '$activeCount',
                          label: 'In progress',
                        ),
                      ),
                      _HeroDivider(),
                      Expanded(
                        child: _HeroMetric(
                          value: '\$${estimatedSavings.round()}',
                          label: 'Est. saved',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Colors.white.withAlpha(215),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withAlpha(55),
    );
  }
}
