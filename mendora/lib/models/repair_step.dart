class RepairStep {
  const RepairStep({
    required this.order,
    required this.title,
    required this.instruction,
    this.tip,
  });

  final int order;
  final String title;
  final String instruction;
  final String? tip;

  factory RepairStep.fromJson(Map<String, dynamic> json) {
    return RepairStep(
      order: (json['order'] as num).toInt(),
      title: json['title'] as String,
      instruction: json['instruction'] as String,
      tip: json['tip'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order': order,
      'title': title,
      'instruction': instruction,
      if (tip != null) 'tip': tip,
    };
  }
}
