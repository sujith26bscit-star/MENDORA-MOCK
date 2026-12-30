import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/mendora_provider.dart';
import '../../widgets/comment_tile.dart';
import '../../widgets/common/empty_state_view.dart';
import '../../widgets/common/star_rating_bar.dart';

class RepairCommentsScreen extends StatefulWidget {
  const RepairCommentsScreen({
    super.key,
    required this.targetType,
    required this.targetId,
    required this.targetTitle,
  });

  final String targetType;
  final String targetId;
  final String targetTitle;

  @override
  State<RepairCommentsScreen> createState() => _RepairCommentsScreenState();
}

class _RepairCommentsScreenState extends State<RepairCommentsScreen> {
  final TextEditingController _commentController = TextEditingController();
  int _selectedRating = 5;
  bool _isPosting = false;
  String? _inputError;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    if (text.length < 3) {
      setState(() => _inputError = 'Write at least 3 characters to post');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _inputError = null;
      _isPosting = true;
    });

    try {
      await context.read<MendoraProvider>().addComment(
            targetType: widget.targetType,
            targetId: widget.targetId,
            targetTitle: widget.targetTitle,
            body: text,
            rating: _selectedRating,
          );
      _commentController.clear();
      if (mounted) {
        setState(() => _selectedRating = 5);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Comment posted!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPosting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.watch<MendoraProvider>();
    final comments = provider.commentsFor(widget.targetType, widget.targetId);
    final avgRating =
        provider.averageRatingFor(widget.targetType, widget.targetId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comments & Reviews'),
      ),
      body: Column(
        children: [
          // Rating summary header + star distribution bars
          Container(
            width: double.infinity,
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              12,
              AppConstants.spacingMd,
              12,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.targetTitle,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${comments.length} '
                            '${comments.length == 1 ? 'comment' : 'comments'}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (comments.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withAlpha(24),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 17,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              avgRating.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (comments.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...List.generate(5, (idx) {
                    final stars = 5 - idx;
                    final count =
                        comments.where((c) => c.rating == stars).length;
                    final fraction =
                        comments.isEmpty ? 0.0 : count / comments.length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '$stars★',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: fraction,
                                minHeight: 6,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 20,
                            child: Text(
                              '$count',
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          Divider(color: theme.colorScheme.outline, height: 1),

          // Comments list
          Expanded(
            child: comments.isEmpty
                ? const EmptyStateView(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No comments yet',
                    message:
                        'Share a tip, review, or result below to help other Mendora users.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    itemCount: comments.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final comment = comments[index];
                      return CommentTile(
                        comment: comment,
                        onToggleHelpful: () =>
                            provider.toggleCommentHelpful(comment),
                        onDelete: () async {
                          await provider.deleteComment(comment);
                          if (!context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Comment deleted.'),
                              behavior: SnackBarBehavior.floating,
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () =>
                                    provider.restoreComment(comment),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),

          // Bottom comment composer
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingMd,
                10,
                AppConstants.spacingMd,
                12,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withAlpha(12),
                          blurRadius: 12,
                          offset: const Offset(0, -3),
                        ),
                      ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Your rating:',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      StarRatingBar(
                        rating: _selectedRating.toDouble(),
                        size: 22,
                        showLabel: true,
                        onRatingChanged: (stars) =>
                            setState(() => _selectedRating = stars),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          minLines: 1,
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) {
                            if (_inputError != null) {
                              setState(() => _inputError = null);
                            }
                          },
                          decoration: InputDecoration(
                            hintText: 'Share a tip or review...',
                            errorText: _inputError,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton.filled(
                          onPressed: _isPosting ? null : _postComment,
                          tooltip: 'Post comment',
                          style: IconButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: isDark
                                ? const Color(0xFF0A1D3B)
                                : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _isPosting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 20),
                        ),
                      ),
                    ],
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
