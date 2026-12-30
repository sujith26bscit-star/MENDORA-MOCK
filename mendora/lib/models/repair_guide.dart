import 'repair_step.dart';

enum RepairDifficulty {
  easy,
  medium,
  advanced;

  static RepairDifficulty fromString(String raw) {
    switch (raw.toLowerCase()) {
      case 'medium':
        return RepairDifficulty.medium;
      case 'advanced':
        return RepairDifficulty.advanced;
      case 'easy':
      default:
        return RepairDifficulty.easy;
    }
  }

  String get label {
    switch (this) {
      case RepairDifficulty.easy:
        return 'Easy';
      case RepairDifficulty.medium:
        return 'Medium';
      case RepairDifficulty.advanced:
        return 'Advanced';
    }
  }
}

class RepairGuide {
  const RepairGuide({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.summary,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.estimatedSavings,
    required this.isRecommended,
    required this.safetyNote,
    required this.tools,
    required this.materials,
    required this.steps,
  });

  final String id;
  final String categoryId;
  final String title;
  final String summary;
  final RepairDifficulty difficulty;
  final int estimatedMinutes;
  final double estimatedSavings;
  final bool isRecommended;
  final String safetyNote;
  final List<String> tools;
  final List<String> materials;
  final List<RepairStep> steps;

  factory RepairGuide.fromJson(Map<String, dynamic> json) {
    final rawTools = json['tools'] as List<dynamic>? ?? const [];
    final rawMaterials = json['materials'] as List<dynamic>? ?? const [];
    final rawSteps = json['steps'] as List<dynamic>? ?? const [];

    return RepairGuide(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String,
      difficulty: RepairDifficulty.fromString(json['difficulty'] as String),
      estimatedMinutes: (json['estimatedMinutes'] as num).toInt(),
      estimatedSavings: (json['estimatedSavings'] as num).toDouble(),
      isRecommended: json['isRecommended'] as bool? ?? false,
      safetyNote: json['safetyNote'] as String? ?? '',
      tools: rawTools.map((item) => item as String).toList(),
      materials: rawMaterials.map((item) => item as String).toList(),
      steps: rawSteps
          .map((item) => RepairStep.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order)),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'title': title,
      'summary': summary,
      'difficulty': difficulty.name,
      'estimatedMinutes': estimatedMinutes,
      'estimatedSavings': estimatedSavings,
      'isRecommended': isRecommended,
      'safetyNote': safetyNote,
      'tools': tools,
      'materials': materials,
      'steps': steps.map((step) => step.toJson()).toList(),
    };
  }
}
