class LocalRepairPlace {
  const LocalRepairPlace({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.rating,
    required this.reviewCount,
    required this.distanceKm,
    required this.address,
    required this.city,
    required this.phone,
    required this.priceHint,
    required this.isOpenNow,
    required this.hoursLabel,
    this.verified = false,
    this.specialties = const [],
    this.summary = '',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String categoryId;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final String address;
  final String city;
  final String phone;
  final String priceHint;
  final bool isOpenNow;
  final String hoursLabel;
  final bool verified;
  final List<String> specialties;
  final String summary;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;

  String get distanceLabel {
    if (distanceKm < 1.0) {
      return '${(distanceKm * 1000).round()} m';
    }
    return '${distanceKm.toStringAsFixed(1)} km';
  }

  LocalRepairPlace copyWith({
    double? distanceKm,
    double? latitude,
    double? longitude,
  }) {
    return LocalRepairPlace(
      id: id,
      name: name,
      categoryId: categoryId,
      rating: rating,
      reviewCount: reviewCount,
      distanceKm: distanceKm ?? this.distanceKm,
      address: address,
      city: city,
      phone: phone,
      priceHint: priceHint,
      isOpenNow: isOpenNow,
      hoursLabel: hoursLabel,
      verified: verified,
      specialties: specialties,
      summary: summary,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  factory LocalRepairPlace.fromMap(String id, Map<String, dynamic> map) {
    final rawSpecialties = map['specialties'] as List<dynamic>? ?? const [];
    return LocalRepairPlace(
      id: id,
      name: map['name'] as String? ?? 'Repair Service',
      categoryId: map['categoryId'] as String? ?? 'mobile',
      rating: (map['rating'] as num?)?.toDouble() ?? 4.5,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0.0,
      address: map['address'] as String? ?? '',
      city: map['city'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      priceHint: map['priceHint'] as String? ?? 'Call for quote',
      isOpenNow: map['isOpenNow'] as bool? ?? true,
      hoursLabel: map['hoursLabel'] as String? ?? '9:00 AM – 7:00 PM',
      verified: map['verified'] as bool? ?? false,
      specialties: rawSpecialties.map((item) => item.toString()).toList(),
      summary: map['summary'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'categoryId': categoryId,
      'rating': rating,
      'reviewCount': reviewCount,
      'distanceKm': distanceKm,
      'address': address,
      'city': city,
      'phone': phone,
      'priceHint': priceHint,
      'isOpenNow': isOpenNow,
      'hoursLabel': hoursLabel,
      'verified': verified,
      'specialties': specialties,
      'summary': summary,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }
}
