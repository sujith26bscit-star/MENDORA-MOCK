import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/constants/app_constants.dart';
import '../models/repair_category.dart';
import '../models/repair_guide.dart';

class GuideCatalog {
  const GuideCatalog({
    required this.categories,
    required this.guides,
  });

  final List<RepairCategory> categories;
  final List<RepairGuide> guides;
}

class GuideRepository {
  GuideRepository({GuideCatalog? preloaded}) : _preloaded = preloaded;

  final GuideCatalog? _preloaded;

  Future<GuideCatalog> loadCatalog() async {
    final preloaded = _preloaded;
    if (preloaded != null) {
      return preloaded;
    }

    final rawJson = await rootBundle.loadString(AppConstants.guidesAssetPath);
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;

    final rawCategories = decoded['categories'] as List<dynamic>? ?? const [];
    final rawGuides = decoded['guides'] as List<dynamic>? ?? const [];

    return GuideCatalog(
      categories: rawCategories
          .map((item) => RepairCategory.fromJson(item as Map<String, dynamic>))
          .toList(),
      guides: rawGuides
          .map((item) => RepairGuide.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
