class TutorialLesson {
  const TutorialLesson({
    required this.order,
    required this.title,
    required this.content,
    this.keyTakeaway,
    this.warning,
  });

  final int order;
  final String title;
  final String content;
  final String? keyTakeaway;
  final String? warning;

  factory TutorialLesson.fromJson(Map<String, dynamic> json) {
    return TutorialLesson(
      order: (json['order'] as num).toInt(),
      title: json['title'] as String,
      content: json['content'] as String,
      keyTakeaway: json['keyTakeaway'] as String?,
      warning: json['warning'] as String?,
    );
  }
}

class RepairTutorial {
  const RepairTutorial({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.summary,
    required this.level,
    required this.durationMinutes,
    required this.icon,
    required this.colorHex,
    required this.learningOutcomes,
    required this.lessons,
    required this.quizQuestion,
    required this.quizOptions,
    required this.correctOptionIndex,
    required this.quizExplanation,
  });

  final String id;
  final String categoryId;
  final String title;
  final String summary;
  final String level;
  final int durationMinutes;
  final String icon;
  final String colorHex;
  final List<String> learningOutcomes;
  final List<TutorialLesson> lessons;
  final String quizQuestion;
  final List<String> quizOptions;
  final int correctOptionIndex;
  final String quizExplanation;

  factory RepairTutorial.fromJson(Map<String, dynamic> json) {
    final outcomes = json['learningOutcomes'] as List<dynamic>? ?? const [];
    final rawLessons = json['lessons'] as List<dynamic>? ?? const [];
    final options = json['quizOptions'] as List<dynamic>? ?? const [];

    return RepairTutorial(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String,
      level: json['level'] as String? ?? 'Beginner',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 5,
      icon: json['icon'] as String? ?? 'handyman',
      colorHex: json['colorHex'] as String? ?? '#1565C0',
      learningOutcomes: outcomes.map((item) => item.toString()).toList(),
      lessons: rawLessons
          .map((item) => TutorialLesson.fromJson(item as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.order.compareTo(b.order)),
      quizQuestion: json['quizQuestion'] as String? ?? '',
      quizOptions: options.map((item) => item.toString()).toList(),
      correctOptionIndex: (json['correctOptionIndex'] as num?)?.toInt() ?? 0,
      quizExplanation: json['quizExplanation'] as String? ?? '',
    );
  }
}
