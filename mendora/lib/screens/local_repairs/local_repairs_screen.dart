import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/local_repair_place.dart';
import '../../models/repair_category.dart';
import '../../models/repair_comment.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/star_rating_bar.dart';
import '../../widgets/local_repair_card.dart';
import '../comments/repair_comments_screen.dart';
import 'submit_recommendation_screen.dart';

class LocalRepairsScreen extends StatefulWidget {
  const LocalRepairsScreen({
    super.key,
    this.initialCategoryId,
  });

  final String? initialCategoryId;

  @override
  State<LocalRepairsScreen> createState() => _LocalRepairsScreenState();
}

class _LocalRepairsScreenState extends State<LocalRepairsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;
  bool _openNowOnly = false;
  bool _savedOnly = false;
  double? _minRating;

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _openNowOnly ||
      _savedOnly ||
      _minRating != null;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategoryId = null;
      _openNowOnly = false;
      _savedOnly = false;
      _minRating = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showPlaceDetails(
    BuildContext context,
    LocalRepairPlace place,
    RepairCategory? category,
  ) async {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = category != null
        ? AppColors.fromHex(category.colorHex)
        : theme.colorScheme.primary;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingMd,
            0,
            AppConstants.spacingMd,
            AppConstants.spacingLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: accent.withAlpha(isDark ? 60 : 22),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      IconMapper.fromName(category?.icon ?? 'handyman'),
                      color: isDark ? Colors.white : accent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                place.name,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            if (place.verified)
                              Icon(
                                Icons.verified_rounded,
                                size: 19,
                                color: theme.colorScheme.primary,
                              ),
                            Consumer<MendoraProvider>(
                              builder: (_, state, __) {
                                final fav =
                                    state.isFavoriteLocalRepair(place.id);
                                return IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: fav
                                      ? 'Remove from favourites'
                                      : 'Save to favourites',
                                  onPressed: () =>
                                      state.toggleFavoriteLocalRepair(place.id),
                                  icon: Icon(
                                    fav
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: fav
                                        ? AppColors.danger
                                        : theme.textTheme.bodySmall?.color,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        Text(
                          '${category?.name ?? 'Repair'} • '
                          '${place.rating.toStringAsFixed(1)} (${place.reviewCount} reviews) • '
                          '${place.distanceLabel}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (place.summary.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(place.summary, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 14),
              _DetailInfoRow(
                icon: Icons.schedule_rounded,
                label: place.isOpenNow
                    ? 'Open now • ${place.hoursLabel}'
                    : 'Closed • ${place.hoursLabel}',
                tint: place.isOpenNow ? AppColors.success : AppColors.danger,
              ),
              const SizedBox(height: 8),
              _DetailInfoRow(
                icon: Icons.location_on_outlined,
                label: place.city.isEmpty
                    ? place.address
                    : '${place.address}, ${place.city}',
              ),
              if (place.phone.isNotEmpty) ...[
                const SizedBox(height: 8),
                _DetailInfoRow(
                  icon: Icons.phone_outlined,
                  label: place.phone,
                ),
              ],
              const SizedBox(height: 8),
              _DetailInfoRow(
                icon: Icons.payments_outlined,
                label: 'Estimated starting price: ${place.priceHint}',
              ),
              if (place.specialties.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Specialties', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: place.specialties
                      .map(
                        (tag) => Chip(
                          label: Text(tag),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 12),
              Consumer<MendoraProvider>(
                builder: (_, state, __) {
                  final effective = state.effectiveRatingForPlace(place);
                  final myStars = state.userRatingFor(
                    CommentTargetType.localRepair,
                    place.id,
                  );
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer.withAlpha(110),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: theme.colorScheme.primary.withAlpha(45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              myStars == null
                                  ? 'Rate this repair pro'
                                  : 'Your rating: $myStars★ (${StarRatingBar.labelFor(myStars)})',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              '${effective.rating.toStringAsFixed(1)} (${effective.count})',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            StarRatingBar(
                              rating: (myStars ?? 0).toDouble(),
                              size: 28,
                              onRatingChanged: (stars) async {
                                await state.rateItem(
                                  targetType: CommentTargetType.localRepair,
                                  targetId: place.id,
                                  stars: stars,
                                );
                              },
                            ),
                            const Spacer(),
                            if (myStars != null)
                              TextButton(
                                onPressed: () => state.clearRating(
                                  CommentTargetType.localRepair,
                                  place.id,
                                ),
                                child: const Text('Clear'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RepairCommentsScreen(
                          targetType: CommentTargetType.localRepair,
                          targetId: place.id,
                          targetTitle: place.name,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.rate_review_outlined, size: 18),
                  label: Consumer<MendoraProvider>(
                    builder: (_, state, __) {
                      final count = state.commentCountFor(
                        CommentTargetType.localRepair,
                        place.id,
                      );
                      return Text('Reviews & Comments ($count)');
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (place.phone.isNotEmpty)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: place.phone),
                          );
                          if (!sheetContext.mounted) {
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Copied phone: ${place.phone}'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy Phone'),
                      ),
                    ),
                  if (place.phone.isNotEmpty) const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        final fullAddress = place.city.isEmpty
                            ? place.address
                            : '${place.address}, ${place.city}';
                        await Clipboard.setData(
                          ClipboardData(text: fullAddress),
                        );
                        if (!sheetContext.mounted) {
                          return;
                        }
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Address copied to clipboard.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Copy Address'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MendoraProvider>();
    final isLive = provider.isLocalRepairsFromFirebase;

    final baseFiltered = provider.filterLocalRepairs(
      query: _query,
      categoryId: _selectedCategoryId,
      openNowOnly: _openNowOnly,
      minRating: _minRating,
    );
    final filtered = _savedOnly
        ? baseFiltered
            .where((place) => provider.isFavoriteLocalRepair(place.id))
            .toList()
        : baseFiltered;

    final activeCategoryIds =
        provider.localRepairs.map((place) => place.categoryId).toSet();
    final filterCategories = provider.categories
        .where((c) => activeCategoryIds.contains(c.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Repair Pros'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: (isLive ? AppColors.success : AppColors.warning)
                      .withAlpha(24),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLive ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                      size: 13,
                      color: isLive ? AppColors.success : AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isLive ? 'Firebase' : 'Sample',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isLive ? AppColors.success : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SubmitRecommendationScreen(
                initialCategoryId: _selectedCategoryId,
              ),
            ),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Recommend'),
      ),
      body: Column(
        children: [
          Container(
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              12,
              AppConstants.spacingMd,
              12,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search shop, specialty, or area...',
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
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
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
                      ...filterCategories.map(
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
                      FilterChip(
                        label: const Text('Open now'),
                        selected: _openNowOnly,
                        onSelected: (selected) =>
                            setState(() => _openNowOnly = selected),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Saved (${provider.favoriteLocalRepairIds.length})',
                        ),
                        selected: _savedOnly,
                        onSelected: (selected) =>
                            setState(() => _savedOnly = selected),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('4.5+ ★'),
                        selected: _minRating == 4.5,
                        onSelected: (selected) => setState(
                          () => _minRating = selected ? 4.5 : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('4.0+ ★'),
                        selected: _minRating == 4.0,
                        onSelected: (selected) => setState(
                          () => _minRating = selected ? 4.0 : null,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_hasActiveFilters) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${filtered.length} matching '
                          '${filtered.length == 1 ? 'repair pro' : 'repair pros'}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Clear filters'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Divider(color: theme.colorScheme.outline, height: 1),
          // GPS Location & Radius Filter Bar
          Container(
            width: double.infinity,
            color: provider.userLocation != null
                ? AppColors.success.withAlpha(18)
                : theme.colorScheme.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingMd,
              vertical: 8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      provider.userLocation != null
                          ? Icons.my_location_rounded
                          : Icons.location_searching_rounded,
                      size: 17,
                      color: provider.userLocation != null
                          ? AppColors.success
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        provider.isLocating
                            ? 'Finding your GPS location...'
                            : provider.userLocation != null
                                ? 'Sorted nearest first (${provider.userLocation!.formatted})'
                                : (provider.locationError ??
                                    'Sort local repair pros by distance'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: provider.locationError != null
                              ? AppColors.warning
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (provider.isLocating)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      TextButton.icon(
                        onPressed: provider.locateAndSortNearby,
                        icon: Icon(
                          provider.userLocation != null
                              ? Icons.refresh_rounded
                              : Icons.gps_fixed_rounded,
                          size: 15,
                        ),
                        label: Text(
                          provider.userLocation != null ? 'Update' : 'Use GPS',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Text(
                        'Radius:',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (final option in const <double?>[2, 5, 10, 25, null])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              option == null ? 'Any' : '${option.round()} km',
                            ),
                            selected: provider.maxRadiusKm == option,
                            onSelected: (_) =>
                                provider.setRadiusFilter(option),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: theme.colorScheme.outline, height: 1),
          if (!isLive)
            Container(
              width: double.infinity,
              color: theme.colorScheme.primaryContainer.withAlpha(150),
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
                vertical: 9,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.localRepairsNotice ??
                          'Showing sample local pros. Connect Firestore `local_repairs` for live listings.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: provider.isLocalRepairsLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => provider.refreshLocalRepairs(),
                    child: filtered.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 80),
                              EmptyStateView(
                                icon: Icons.store_mall_directory_outlined,
                                title: 'No matching repair pros',
                                message:
                                    'Try clearing the search or switching the category filter.',
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(
                              AppConstants.spacingMd,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final place = filtered[index];
                              final category =
                                  provider.categoryById(place.categoryId);
                              final effective =
                                  provider.effectiveRatingForPlace(place);
                              return LocalRepairCard(
                                place: place,
                                category: category,
                                displayRating: effective.rating,
                                displayReviewCount: effective.count,
                                userStars: provider.userRatingFor(
                                  CommentTargetType.localRepair,
                                  place.id,
                                ),
                                isFavorite:
                                    provider.isFavoriteLocalRepair(place.id),
                                onToggleFavorite: () => provider
                                    .toggleFavoriteLocalRepair(place.id),
                                onTap: () => _showPlaceDetails(
                                  context,
                                  place,
                                  category,
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    this.tint,
  });

  final IconData icon;
  final String label;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tint ?? theme.colorScheme.primary;
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tint ?? theme.colorScheme.onSurface,
              fontWeight: tint != null ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
