class RepairCategory {
  const RepairCategory({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String description;
  final String icon;
  final String colorHex;

  factory RepairCategory.fromJson(Map<String, dynamic> json) {
    return RepairCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      icon: json['icon'] as String,
      colorHex: json['colorHex'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'colorHex': colorHex,
    };
  }
}
