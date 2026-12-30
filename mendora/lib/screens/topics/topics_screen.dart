import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_mapper.dart';
import '../../models/repair_guide.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/guide_card.dart';
import '../guide_detail/guide_detail_screen.dart';
import '../tutorials/tutorials_screen.dart';
import 'topic_guides_screen.dart';

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;
  RepairDifficulty? _selectedDifficulty;

  bool get _hasActiveFilter =>
      _query.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedDifficulty != null;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategoryId = null;
      _selectedDifficulty = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final categories = provider.categories;

    final filteredGuides = _hasActiveFilter
        ? provider.filterGuides(
            query: _query,
            categoryId: _selectedCategoryId,
            difficulty: _selectedDifficulty,
          )
        : const <RepairGuide>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.topicsTitle),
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
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search topics, guides, or tools...',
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
                      ...categories.map(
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
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...RepairDifficulty.values.map(
                        (difficulty) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(difficulty.label),
                            selected: _selectedDifficulty == difficulty,
                            onSelected: (selected) => setState(
                              () => _selectedDifficulty =
                                  selected ? difficulty : null,
                            ),
                          ),
                        ),
                      ),
                      if (_hasActiveFilter)
                        TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Clear all'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: theme.colorScheme.outline, height: 1),
          Expanded(
            child: _hasActiveFilter
                ? filteredGuides.isEmpty
                    ? EmptyStateView(
                        icon: Icons.filter_alt_off_rounded,
                        title: 'No matching guides',
                        message:
                            'Try another search term or clear your category/difficulty filters.',
                        actionLabel: 'Clear filters',
                        onAction: _clearFilters,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppConstants.spacingMd),
                        itemCount: filteredGuides.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return Text(
                              '${filteredGuides.length} matching '
                              '${filteredGuides.length == 1 ? 'guide' : 'guides'}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            );
                          }
                          final guide = filteredGuides[index - 1];
                          return GuideCard(
                            guide: guide,
                            category: provider.categoryById(guide.categoryId),
                            activeRepair: provider.activeRepairFor(guide.id),
                            isBookmarked: provider.isBookmarked(guide.id),
                            isCompleted: provider.isGuideCompleted(guide.id),
                            onToggleBookmark: () =>
                                provider.toggleBookmark(guide.id),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      GuideDetailScreen(guideId: guide.id),
                                ),
                              );
                            },
                          );
                        },
                      )
                : CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingMd,
                          AppConstants.spacingMd,
                          AppConstants.spacingMd,
                          AppConstants.spacingMd,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color:
                                  theme.colorScheme.primaryContainer.withAlpha(
                                isDark ? 150 : 210,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: theme.colorScheme.primary.withAlpha(40),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.school_rounded,
                                  color: theme.colorScheme.primary,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'New to DIY? Explore tutorials & safety lessons.',
                                    style:
                                        theme.textTheme.bodyMedium?.copyWith(
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const TutorialsScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text('Learn'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingMd,
                          0,
                          AppConstants.spacingMd,
                          AppConstants.spacingMd,
                        ),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.94,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final category = categories[index];
                              final color =
                                  AppColors.fromHex(category.colorHex);
                              final guides =
                                  provider.guidesForCategory(category.id);
                              final isFocused =
                                  provider.focusTopics.contains(category.id);

                              return Container(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isFocused
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.outline,
                                    width: isFocused ? 1.5 : 1,
                                  ),
                                  boxShadow: isDark
                                      ? null
                                      : AppColors.cardShadowLight,
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(16),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => TopicGuidesScreen(
                                            category: category,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppConstants.spacingMd,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: color.withAlpha(
                                                    isDark ? 60 : 22,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: color.withAlpha(42),
                                                  ),
                                                ),
                                                child: Icon(
                                                  IconMapper.fromName(
                                                    category.icon,
                                                  ),
                                                  color: isDark
                                                      ? Colors.white
                                                      : color,
                                                  size: 22,
                                                ),
                                              ),
                                              if (isFocused)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: theme.colorScheme
                                                        .primaryContainer,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'Focus',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: theme
                                                          .colorScheme.primary,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const Spacer(),
                                          Text(
                                            category.name,
                                            style: theme.textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            category.description,
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: color.withAlpha(
                                                    isDark ? 45 : 18,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '${guides.length} ${guides.length == 1 ? 'guide' : 'guides'}',
                                                  style: theme
                                                      .textTheme.labelMedium
                                                      ?.copyWith(
                                                    fontSize: 11,
                                                    color: isDark
                                                        ? const Color(
                                                            0xFF93C5FD,
                                                          )
                                                        : color,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 16,
                                                color: isDark
                                                    ? const Color(0xFF93C5FD)
                                                    : color,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            childCount: categories.length,
                          ),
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
