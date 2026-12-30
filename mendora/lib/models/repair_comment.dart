class CommentTargetType {
  CommentTargetType._();

  static const String guide = 'guide';
  static const String localRepair = 'local_repair';
}

class RepairComment {
  const RepairComment({
    this.id,
    required this.targetType,
    required this.targetId,
    required this.targetTitle,
    required this.authorName,
    required this.body,
    required this.rating,
    required this.createdAt,
    this.helpfulCount = 0,
    this.isHelpfulByMe = false,
    this.isMine = false,
  });

  final int? id;
  final String targetType;
  final String targetId;
  final String targetTitle;
  final String authorName;
  final String body;
  final int rating;
  final DateTime createdAt;
  final int helpfulCount;
  final bool isHelpfulByMe;
  final bool isMine;

  String get authorInitials {
    final parts = authorName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'M';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  RepairComment copyWith({
    int? id,
    int? helpfulCount,
    bool? isHelpfulByMe,
    bool? isMine,
  }) {
    return RepairComment(
      id: id ?? this.id,
      targetType: targetType,
      targetId: targetId,
      targetTitle: targetTitle,
      authorName: authorName,
      body: body,
      rating: rating,
      createdAt: createdAt,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      isHelpfulByMe: isHelpfulByMe ?? this.isHelpfulByMe,
      isMine: isMine ?? this.isMine,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'target_type': targetType,
      'target_id': targetId,
      'target_title': targetTitle,
      'author_name': authorName,
      'body': body,
      'rating': rating,
      'helpful_count': helpfulCount,
      'is_helpful_by_me': isHelpfulByMe ? 1 : 0,
      'is_mine': isMine ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory RepairComment.fromMap(Map<String, Object?> map) {
    return RepairComment(
      id: map['id'] as int?,
      targetType: map['target_type'] as String,
      targetId: map['target_id'] as String,
      targetTitle: map['target_title'] as String? ?? '',
      authorName: map['author_name'] as String? ?? 'Community member',
      body: map['body'] as String? ?? '',
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      helpfulCount: (map['helpful_count'] as num?)?.toInt() ?? 0,
      isHelpfulByMe: ((map['is_helpful_by_me'] as num?)?.toInt() ?? 0) == 1,
      isMine: ((map['is_mine'] as num?)?.toInt() ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
