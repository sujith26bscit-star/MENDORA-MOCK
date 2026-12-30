import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/local_repair_place.dart';
import '../../models/repair_category.dart';
import '../../models/repair_comment.dart';
import '../../models/repair_guide.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/difficulty_badge.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/mendora_logo.dart';
import '../../widgets/common/profile_avatar.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/guide_card.dart';
import '../../widgets/local_repair_card.dart';
import '../favourites/favourites_screen.dart';
import '../guide_detail/guide_detail_screen.dart';
import '../local_repairs/local_repairs_screen.dart';
import '../local_repairs/submit_recommendation_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/edit_profile_screen.dart';
import '../topics/topic_guides_screen.dart';
import '../tutorials/tutorials_screen.dart';

enum _HomeFilter { all, quickFixes, easy, saved }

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
  _HomeFilter _activeFilter = _HomeFilter.all;
  String? _selectedCategoryId;

  bool get _hasActiveQueryOrCategory =>
      _query.trim().isNotEmpty || _selectedCategoryId != null;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategoryId = null;
      _activeFilter = _HomeFilter.all;
    });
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

  List<RepairGuide> _applyFilter(MendoraProvider provider) {
    if (_activeFilter == _HomeFilter.all &&
        _query.trim().isEmpty &&
        _selectedCategoryId == null) {
      return provider.recommendedGuides;
    }

    return provider.filterGuides(
      query: _query,
      categoryId: _selectedCategoryId,
      difficulty:
          _activeFilter == _HomeFilter.easy ? RepairDifficulty.easy : null,
      quickOnly: _activeFilter == _HomeFilter.quickFixes,
      savedOnly: _activeFilter == _HomeFilter.saved,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final isSearching = _hasActiveQueryOrCategory;
    final searchResults = isSearching ? _applyFilter(provider) : const <RepairGuide>[];
    final matchingLocalRepairs = isSearching
        ? provider.filterLocalRepairs(
            query: _query,
            categoryId: _selectedCategoryId,
          )
        : const <LocalRepairPlace>[];
    final filteredRecommendations = _applyFilter(provider);
    final topPick =
        filteredRecommendations.isNotEmpty ? filteredRecommendations.first : null;
    final moreRecommendations = filteredRecommendations.length > 1
        ? filteredRecommendations.sublist(1)
        : const <RepairGuide>[];
    final activeRepairs = provider.activeRepairs;
    final profile = provider.userProfile;

    final totalGuides = provider.guides.length;
    final completedRatio = totalGuides == 0
        ? 0.0
        : (provider.completedCount / totalGuides).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Crisp white brand header bar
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
                    const MendoraLogo(size: 40),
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
                    IconButton(
                      tooltip: 'Notifications',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        );
                      },
                      icon: Badge.count(
                        count: provider.unreadNotificationsCount,
                        isLabelVisible: provider.unreadNotificationsCount > 0,
                        child: Icon(
                          Icons.notifications_outlined,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Saved favourites',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const FavouritesScreen(),
                          ),
                        );
                      },
                      icon: Badge.count(
                        count: provider.totalFavoritesCount,
                        isLabelVisible: provider.totalFavoritesCount > 0,
                        child: Icon(
                          Icons.favorite_border_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (profile != null)
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const EditProfileScreen(),
                            ),
                          );
                        },
                        child: ProfileAvatar(
                          initials: profile.initials,
                          photoPath: profile.photoPath,
                          photoUrl: profile.photoUrl,
                          size: 38,
                          showBorder: true,
                          borderColor: theme.colorScheme.primaryContainer,
                          borderWidth: 2,
                        ),
                      )
                    else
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

            // Hero dashboard card + search bar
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
                        greetingTitle: profile == null
                            ? AppStrings.homeGreetingTitle
                            : 'Hi ${profile.name.split(' ').first}, ready to fix?',
                        completedCount: provider.completedCount,
                        activeCount: provider.activeCount,
                        estimatedSavings: provider.totalEstimatedSavings,
                        totalMinutes: provider.totalMinutesLogged,
                        completedRatio: completedRatio,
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
                          suffixIcon: _query.isNotEmpty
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
                    if (isSearching && provider.categories.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              label: const Text('All'),
                              selected: _selectedCategoryId == null,
                              onSelected: (_) =>
                                  setState(() => _selectedCategoryId = null),
                            ),
                            const SizedBox(width: 8),
                            ...provider.categories.map(
                              (category) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(category.name.split(' ').first),
                                  selected: _selectedCategoryId == category.id,
                                  onSelected: (selected) => setState(
                                    () => _selectedCategoryId =
                                        selected ? category.id : null,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (isSearching)
              SliverPadding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                sliver: (searchResults.isEmpty && matchingLocalRepairs.isEmpty)
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyStateView(
                          icon: Icons.search_off_rounded,
                          title: 'No matching results',
                          message:
                              'Try searching for another tool, symptom, or clearing your category filter.',
                          actionLabel: 'Clear filters',
                          onAction: _clearAllFilters,
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildListDelegate([
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${searchResults.length} '
                                  '${searchResults.length == 1 ? 'guide' : 'guides'}'
                                  ' • ${matchingLocalRepairs.length} '
                                  '${matchingLocalRepairs.length == 1 ? 'local pro' : 'local pros'}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _clearAllFilters,
                                child: const Text('Clear all'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (searchResults.isNotEmpty) ...[
                            Text(
                              'Repair guides',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            ...searchResults.map(
                              (guide) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: GuideCard(
                                  guide: guide,
                                  category:
                                      provider.categoryById(guide.categoryId),
                                  activeRepair:
                                      provider.activeRepairFor(guide.id),
                                  isBookmarked:
                                      provider.isBookmarked(guide.id),
                                  isCompleted:
                                      provider.isGuideCompleted(guide.id),
                                  onTap: () => _openGuide(context, guide),
                                  onToggleBookmark: () =>
                                      provider.toggleBookmark(guide.id),
                                ),
                              ),
                            ),
                          ],
                          if (matchingLocalRepairs.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Local repair pros',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            ...matchingLocalRepairs.map(
                              (place) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: LocalRepairCard(
                                  place: place,
                                  category:
                                      provider.categoryById(place.categoryId),
                                  isFavorite:
                                      provider.isFavoriteLocalRepair(place.id),
                                  onToggleFavorite: () => provider
                                      .toggleFavoriteLocalRepair(place.id),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => LocalRepairsScreen(
                                          initialCategoryId: place.categoryId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ]),
                      ),
              )
            else ...[
              // Quick-action filter bar
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    14,
                    AppConstants.spacingMd,
                    2,
                  ),
                  child: Row(
                    children: [
                      _QuickFilterChip(
                        label: 'For you',
                        icon: Icons.auto_awesome_rounded,
                        selected: _activeFilter == _HomeFilter.all,
                        onTap: () =>
                            setState(() => _activeFilter = _HomeFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _QuickFilterChip(
                        label: 'Quick fixes',
                        icon: Icons.flash_on_rounded,
                        selected: _activeFilter == _HomeFilter.quickFixes,
                        onTap: () => setState(
                          () => _activeFilter = _HomeFilter.quickFixes,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _QuickFilterChip(
                        label: 'Easy wins',
                        icon: Icons.thumb_up_alt_outlined,
                        selected: _activeFilter == _HomeFilter.easy,
                        onTap: () =>
                            setState(() => _activeFilter = _HomeFilter.easy),
                      ),
                      const SizedBox(width: 8),
                      _QuickFilterChip(
                        label: 'Saved (${provider.bookmarkedGuideIds.length})',
                        icon: Icons.bookmark_outline_rounded,
                        selected: _activeFilter == _HomeFilter.saved,
                        onTap: () =>
                            setState(() => _activeFilter = _HomeFilter.saved),
                      ),
                    ],
                  ),
                ),
              ),

              // Continue Repairing section (shown when active work exists)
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

              // All categories 4x2 grid
              if (provider.categories.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                    AppConstants.spacingMd,
                    AppConstants.spacingSm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Categories',
                      actionLabel: AppStrings.seeAll,
                      onAction: widget.onOpenTopicsTab,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.86,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final category = provider.categories[index];
                        final count =
                            provider.guidesForCategory(category.id).length;
                        return _CategoryGridTile(
                          category: category,
                          guideCount: count,
                          isFocused:
                              provider.focusTopics.contains(category.id),
                          onTap: () => _openCategory(context, category),
                        );
                      },
                      childCount: provider.categories.length > 8
                          ? 8
                          : provider.categories.length,
                    ),
                  ),
                ),
              ],

              // Learning Hub & Tutorials banner
              if (provider.tutorials.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                    AppConstants.spacingMd,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withAlpha(
                          isDark ? 160 : 210,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.colorScheme.primary.withAlpha(55),
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const TutorialsScreen(),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.school_rounded,
                                    color: isDark
                                        ? const Color(0xFF0A1D3B)
                                        : Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Repair Tutorials & Learning',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${provider.skillRank} • ${provider.completedTutorialsCount}/${provider.tutorials.length} tutorials done',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                  color: theme.colorScheme.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Local repair recommendations from Firebase Firestore (or sample fallback)
              if (provider.localRepairs.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                    AppConstants.spacingMd,
                    AppConstants.spacingSm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Local repair pros',
                                  style: theme.textTheme.titleLarge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: (provider.isLocalRepairsFromFirebase
                                          ? AppColors.success
                                          : AppColors.primary)
                                      .withAlpha(22),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  provider.isLocalRepairsFromFirebase
                                      ? 'Firebase'
                                      : 'Sample',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: provider.isLocalRepairsFromFirebase
                                        ? AppColors.success
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: provider.userLocation != null
                              ? 'Update GPS location'
                              : 'Sort nearby using GPS',
                          visualDensity: VisualDensity.compact,
                          onPressed: provider.isLocating
                              ? null
                              : () async {
                                  await provider.locateAndSortNearby();
                                  if (!context.mounted) {
                                    return;
                                  }
                                  final error = provider.locationError;
                                  if (error != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(error),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                          icon: provider.isLocating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  provider.userLocation != null
                                      ? Icons.my_location_rounded
                                      : Icons.location_searching_rounded,
                                  color: provider.userLocation != null
                                      ? AppColors.success
                                      : theme.colorScheme.primary,
                                  size: 20,
                                ),
                        ),
                        IconButton(
                          tooltip: 'Add recommendation',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const SubmitRecommendationScreen(),
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const LocalRepairsScreen(),
                              ),
                            );
                          },
                          child: const Text(AppStrings.seeAll),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 162,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.spacingMd,
                        2,
                        AppConstants.spacingMd,
                        6,
                      ),
                      itemCount: provider.localRepairs.length > 5
                          ? 5
                          : provider.localRepairs.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final place = provider.localRepairs[index];
                        final category =
                            provider.categoryById(place.categoryId);
                        final effective =
                            provider.effectiveRatingForPlace(place);
                        return SizedBox(
                          width: 244,
                          child: LocalRepairCard(
                            place: place,
                            category: category,
                            compact: true,
                            displayRating: effective.rating,
                            displayReviewCount: effective.count,
                            userStars: provider.userRatingFor(
                              CommentTargetType.localRepair,
                              place.id,
                            ),
                            isFavorite:
                                provider.isFavoriteLocalRepair(place.id),
                            onToggleFavorite: () =>
                                provider.toggleFavoriteLocalRepair(place.id),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => LocalRepairsScreen(
                                    initialCategoryId: place.categoryId,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],

              // Recommendations section (Spotlight Top Pick + list)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  AppConstants.spacingLg,
                  AppConstants.spacingMd,
                  AppConstants.spacingSm,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: AppStrings.recommendedForYou,
                    actionLabel: _activeFilter == _HomeFilter.all
                        ? null
                        : 'Reset filter',
                    onAction: _activeFilter == _HomeFilter.all
                        ? null
                        : () =>
                            setState(() => _activeFilter = _HomeFilter.all),
                  ),
                ),
              ),

              if (topPick == null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    0,
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.bookmark_border_rounded,
                              size: 34,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _activeFilter == _HomeFilter.saved
                                  ? 'No saved guides yet'
                                  : 'No guides match this filter',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _activeFilter == _HomeFilter.saved
                                  ? 'Tap the bookmark icon on any guide to save it for quick access.'
                                  : 'Try another quick filter above to view all recommendations.',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _TopRecommendationCard(
                      guide: topPick,
                      category: provider.categoryById(topPick.categoryId),
                      isBookmarked: provider.isBookmarked(topPick.id),
                      isCompleted: provider.isGuideCompleted(topPick.id),
                      onTap: () => _openGuide(context, topPick),
                      onToggleBookmark: () =>
                          provider.toggleBookmark(topPick.id),
                    ),
                  ),
                ),
                if (moreRecommendations.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingMd,
                      12,
                      AppConstants.spacingMd,
                      AppConstants.spacingLg,
                    ),
                    sliver: SliverList.separated(
                      itemCount: moreRecommendations.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final guide = moreRecommendations[index];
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
                else
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroDashboardCard extends StatelessWidget {
  const _HeroDashboardCard({
    required this.greetingTitle,
    required this.completedCount,
    required this.activeCount,
    required this.estimatedSavings,
    required this.totalMinutes,
    required this.completedRatio,
    required this.isDark,
    required this.onOpenTracker,
  });

  final String greetingTitle;
  final int completedCount;
  final int activeCount;
  final double estimatedSavings;
  final int totalMinutes;
  final double completedRatio;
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
                          horizontal: 11,
                          vertical: 5,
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
                Text(
                  greetingTitle,
                  style: const TextStyle(
                    fontSize: 23,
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
                    fontSize: 13,
                    color: Colors.white.withAlpha(225),
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 16),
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
                      const _HeroDivider(),
                      Expanded(
                        child: _HeroMetric(
                          value: '$activeCount',
                          label: 'In progress',
                        ),
                      ),
                      const _HeroDivider(),
                      Expanded(
                        child: _HeroMetric(
                          value: '\$${estimatedSavings.round()}',
                          label: 'Est. saved',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: completedRatio,
                          minHeight: 5,
                          backgroundColor: Colors.white.withAlpha(48),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      totalMinutes > 0
                          ? '${DateFormatter.formatDurationMinutes(totalMinutes)} logged'
                          : '${(completedRatio * 100).round()}% catalog',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withAlpha(230),
                      ),
                    ),
                  ],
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
  const _HeroMetric({required this.value, required this.label});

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
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withAlpha(55),
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: selected ? theme.colorScheme.primary : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
            boxShadow: (selected || isDark) ? null : AppColors.cardShadowLight,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected
                    ? (isDark ? const Color(0xFF0A1D3B) : Colors.white)
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? (isDark ? const Color(0xFF0A1D3B) : Colors.white)
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGridTile extends StatelessWidget {
  const _CategoryGridTile({
    required this.category,
    required this.guideCount,
    required this.isFocused,
    required this.onTap,
  });

  final RepairCategory category;
  final int guideCount;
  final bool isFocused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = AppColors.fromHex(category.colorHex);
    final shortName = category.name.split(' ').first;

    return Container(
      decoration: BoxDecoration(
        color: isFocused
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFocused ? theme.colorScheme.primary : theme.colorScheme.outline,
          width: isFocused ? 1.5 : 1,
        ),
        boxShadow: isDark ? null : AppColors.cardShadowLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isFocused
                        ? theme.colorScheme.primary
                        : color.withAlpha(isDark ? 55 : 22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    IconMapper.fromName(category.icon),
                    size: 20,
                    color: isFocused
                        ? (isDark ? const Color(0xFF0A1D3B) : Colors.white)
                        : (isDark ? Colors.white : color),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  shortName,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$guideCount',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: isFocused
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodySmall?.color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopRecommendationCard extends StatelessWidget {
  const _TopRecommendationCard({
    required this.guide,
    required this.category,
    required this.isBookmarked,
    required this.isCompleted,
    required this.onTap,
    required this.onToggleBookmark,
  });

  final RepairGuide guide;
  final RepairCategory? category;
  final bool isBookmarked;
  final bool isCompleted;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoryColor = category != null
        ? AppColors.fromHex(category!.colorHex)
        : theme.colorScheme.primary;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.primary.withAlpha(isDark ? 120 : 85),
          width: 1.4,
        ),
        boxShadow: isDark ? null : AppColors.cardShadowLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Crisp blue spotlight banner strip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withAlpha(
                    isDark ? 180 : 220,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'TOP PICK FOR YOU',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      category?.name ?? 'Repair',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: categoryColor.withAlpha(isDark ? 60 : 24),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            IconMapper.fromName(category?.icon ?? 'handyman'),
                            color: isDark ? Colors.white : categoryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                guide.title,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 16.5,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                guide.summary,
                                style: theme.textTheme.bodyMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: onToggleBookmark,
                          visualDensity: VisualDensity.compact,
                          tooltip:
                              isBookmarked ? 'Remove bookmark' : 'Save guide',
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_outline_rounded,
                            color: isBookmarked
                                ? theme.colorScheme.primary
                                : theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        DifficultyBadge(difficulty: guide.difficulty),
                        const SizedBox(width: 8),
                        Text(
                          DateFormatter.formatDurationMinutes(
                            guide.estimatedMinutes,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '~\$${guide.estimatedSavings.round()} saved',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isCompleted
                                ? AppColors.success
                                : theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Start',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? const Color(0xFF0A1D3B)
                                      : Colors.white,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: isDark
                                    ? const Color(0xFF0A1D3B)
                                    : Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
