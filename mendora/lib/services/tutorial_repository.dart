import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/repair_tutorial.dart';

class TutorialRepository {
  TutorialRepository({List<RepairTutorial>? preloaded})
      : _preloaded = preloaded;

  static const String assetPath = 'assets/data/repair_tutorials.json';

  final List<RepairTutorial>? _preloaded;

  Future<List<RepairTutorial>> loadTutorials() async {
    final preloaded = _preloaded;
    if (preloaded != null) {
      return preloaded;
    }
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['tutorials'] as List<dynamic>? ?? const [];
      return list
          .map((item) => RepairTutorial.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
