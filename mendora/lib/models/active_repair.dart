import 'dart:convert';

class ActiveRepair {
  const ActiveRepair({
    required this.guideId,
    required this.completedSteps,
    required this.updatedAt,
  });

  final String guideId;
  final Set<int> completedSteps;
  final DateTime updatedAt;

  double progressFor(int totalSteps) {
    if (totalSteps <= 0) {
      return 0;
    }
    final value = completedSteps.length / totalSteps;
    return value.clamp(0.0, 1.0);
  }

  ActiveRepair copyWith({
    String? guideId,
    Set<int>? completedSteps,
    DateTime? updatedAt,
  }) {
    return ActiveRepair(
      guideId: guideId ?? this.guideId,
      completedSteps: completedSteps ?? this.completedSteps,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    final sorted = completedSteps.toList()..sort();
    return {
      'guide_id': guideId,
      'completed_steps_json': jsonEncode(sorted),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ActiveRepair.fromMap(Map<String, Object?> map) {
    final rawSteps = map['completed_steps_json'] as String? ?? '[]';
    final decoded = jsonDecode(rawSteps) as List<dynamic>;
    return ActiveRepair(
      guideId: map['guide_id'] as String,
      completedSteps: decoded.map((item) => (item as num).toInt()).toSet(),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
