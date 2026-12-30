import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../models/repair_category.dart';
import '../../models/repair_guide.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/metric_stat_card.dart';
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
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.handyman_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppConstants.appName,
                                style: theme.textTheme.titleLarge,
                              ),
                              Text(
                                AppConstants.appTagline,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Text(
                      AppStrings.homeGreetingTitle,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.homeGreetingSubtitle,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: AppStrings.searchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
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
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  AppConstants.spacingMd,
                  AppConstants.spacingMd,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: MetricStatCard(
                          label: 'Completed',
                          value: '${provider.completedCount}',
                          icon: Icons.check_circle_outline_rounded,
                          accentColor: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: MetricStatCard(
                          label: 'In progress',
                          value: '${provider.activeCount}',
                          icon: Icons.timelapse_rounded,
                          accentColor: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: MetricStatCard(
                          label: 'Est. saved',
                          value: '\$${provider.totalEstimatedSavings.round()}',
                          icon: Icons.savings_outlined,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
                  height: 122,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingMd,
                    ),
                    itemCount: provider.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final category = provider.categories[index];
                      final count =
                          provider.guidesForCategory(category.id).length;
                      return SizedBox(
                        width: 142,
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
