import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../models/repair_comment.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/guide_card.dart';
import '../../widgets/local_repair_card.dart';
import '../guide_detail/guide_detail_screen.dart';
import '../local_repairs/local_repairs_screen.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  final int initialTabIndex;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MendoraProvider>();
    final savedGuides = provider.bookmarkedGuides;
    final savedPlaces = provider.favoriteLocalRepairs;

    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Saved Favourites'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Guides (${savedGuides.length})'),
              Tab(text: 'Local Pros (${savedPlaces.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Saved DIY Repair Guides tab
            savedGuides.isEmpty
                ? const EmptyStateView(
                    icon: Icons.bookmark_outline_rounded,
                    title: 'No saved guides yet',
                    message:
                        'Tap the bookmark icon on any repair recommendation to keep it here for quick offline access.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: savedGuides.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final guide = savedGuides[index];
                      return GuideCard(
                        guide: guide,
                        category: provider.categoryById(guide.categoryId),
                        activeRepair: provider.activeRepairFor(guide.id),
                        isBookmarked: true,
                        isCompleted: provider.isGuideCompleted(guide.id),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  GuideDetailScreen(guideId: guide.id),
                            ),
                          );
                        },
                        onToggleBookmark: () async {
                          await provider.toggleBookmark(guide.id);
                          if (!context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Removed "${guide.title}" from saved.'),
                              behavior: SnackBarBehavior.floating,
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () =>
                                    provider.toggleBookmark(guide.id),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),

            // Saved Local Repair Pros tab
            savedPlaces.isEmpty
                ? EmptyStateView(
                    icon: Icons.favorite_border_rounded,
                    title: 'No favourite repair pros yet',
                    message:
                        'Tap the heart icon on any local repair recommendation to save your trusted shops here.',
                    actionLabel: 'Browse Local Pros',
                    onAction: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LocalRepairsScreen(),
                        ),
                      );
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: savedPlaces.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final place = savedPlaces[index];
                      final category = provider.categoryById(place.categoryId);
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
                        isFavorite: true,
                        onToggleFavorite: () async {
                          await provider.toggleFavoriteLocalRepair(place.id);
                          if (!context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Removed "${place.name}" from favourites.',
                              ),
                              behavior: SnackBarBehavior.floating,
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () => provider
                                    .toggleFavoriteLocalRepair(place.id),
                              ),
                            ),
                          );
                        },
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => LocalRepairsScreen(
                                initialCategoryId: place.categoryId,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
