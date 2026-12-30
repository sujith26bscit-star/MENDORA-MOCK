class CompletedWork {
  const CompletedWork({
    this.id,
    this.guideId,
    required this.title,
    required this.categoryId,
    required this.durationMinutes,
    required this.estimatedSavings,
    required this.completedAt,
    this.notes = '',
  });

  final int? id;
  final String? guideId;
  final String title;
  final String categoryId;
  final int durationMinutes;
  final double estimatedSavings;
  final DateTime completedAt;
  final String notes;

  CompletedWork copyWith({
    int? id,
    String? guideId,
    String? title,
    String? categoryId,
    int? durationMinutes,
    double? estimatedSavings,
    DateTime? completedAt,
    String? notes,
  }) {
    return CompletedWork(
      id: id ?? this.id,
      guideId: guideId ?? this.guideId,
      title: title ?? this.title,
      categoryId: categoryId ?? this.categoryId,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      estimatedSavings: estimatedSavings ?? this.estimatedSavings,
      completedAt: completedAt ?? this.completedAt,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'guide_id': guideId,
      'title': title,
      'category_id': categoryId,
      'duration_minutes': durationMinutes,
      'estimated_savings': estimatedSavings,
      'completed_at': completedAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory CompletedWork.fromMap(Map<String, Object?> map) {
    return CompletedWork(
      id: map['id'] as int?,
      guideId: map['guide_id'] as String?,
      title: map['title'] as String,
      categoryId: map['category_id'] as String,
      durationMinutes: (map['duration_minutes'] as num).toInt(),
      estimatedSavings: (map['estimated_savings'] as num).toDouble(),
      completedAt: DateTime.parse(map['completed_at'] as String),
      notes: map['notes'] as String? ?? '',
    );
  }
}
