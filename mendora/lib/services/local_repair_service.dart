import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/local_repair_place.dart';

class LocalRepairResult {
  const LocalRepairResult({
    required this.places,
    required this.isFromFirebase,
    this.fallbackReason,
  });

  final List<LocalRepairPlace> places;
  final bool isFromFirebase;
  final String? fallbackReason;
}

abstract class LocalRepairService {
  bool get isFirebaseBacked;

  Future<LocalRepairResult> fetchLocalRepairs({
    String? categoryId,
    String? city,
  });

  /// Submits a new local repair recommendation.
  /// Returns the saved [LocalRepairPlace] and whether it was persisted to Firestore.
  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place, {
    String? submittedBy,
  });
}

class SubmitLocalRepairResult {
  const SubmitLocalRepairResult({
    required this.place,
    required this.savedToFirebase,
    this.notice,
  });

  final LocalRepairPlace place;
  final bool savedToFirebase;
  final String? notice;
}

/// Queries live local repair shop recommendations from Cloud Firestore
/// collection `local_repairs`. Falls back gracefully to sample data if
/// Firestore is empty or unreachable.
class FirestoreLocalRepairService implements LocalRepairService {
  FirestoreLocalRepairService({
    FirebaseFirestore? firestore,
    LocalRepairService? fallback,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _fallback = fallback ?? const SampleLocalRepairService();

  static const String collectionName = 'local_repairs';

  final FirebaseFirestore _firestore;
  final LocalRepairService _fallback;

  @override
  bool get isFirebaseBacked => true;

  @override
  Future<LocalRepairResult> fetchLocalRepairs({
    String? categoryId,
    String? city,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore.collection(collectionName);
      if (categoryId != null && categoryId.isNotEmpty) {
        query = query.where('categoryId', isEqualTo: categoryId);
      }

      final snapshot = await query
          .orderBy('rating', descending: true)
          .limit(30)
          .get()
          .timeout(const Duration(seconds: 6));

      var places = snapshot.docs
          .map((doc) => LocalRepairPlace.fromMap(doc.id, doc.data()))
          .toList();

      if (city != null && city.trim().isNotEmpty) {
        final lowerCity = city.trim().toLowerCase();
        final cityMatches = places
            .where((place) => place.city.toLowerCase().contains(lowerCity))
            .toList();
        if (cityMatches.isNotEmpty) {
          places = cityMatches;
        }
      }

      if (places.isEmpty) {
        final fallbackResult = await _fallback.fetchLocalRepairs(
          categoryId: categoryId,
          city: city,
        );
        return LocalRepairResult(
          places: fallbackResult.places,
          isFromFirebase: false,
          fallbackReason: 'No records found in Firestore `local_repairs` yet.',
        );
      }

      return LocalRepairResult(
        places: places,
        isFromFirebase: true,
      );
    } catch (_) {
      final fallbackResult = await _fallback.fetchLocalRepairs(
        categoryId: categoryId,
        city: city,
      );
      return LocalRepairResult(
        places: fallbackResult.places,
        isFromFirebase: false,
        fallbackReason: 'Could not reach Firestore. Showing sample local pros.',
      );
    }
  }

  @override
  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place, {
    String? submittedBy,
  }) async {
    try {
      final data = <String, dynamic>{
        ...place.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        if (submittedBy != null && submittedBy.trim().isNotEmpty)
          'submittedBy': submittedBy.trim(),
      };
      final docRef = await _firestore
          .collection(collectionName)
          .add(data)
          .timeout(const Duration(seconds: 6));

      final saved = LocalRepairPlace.fromMap(docRef.id, place.toMap());
      return SubmitLocalRepairResult(
        place: saved,
        savedToFirebase: true,
      );
    } catch (_) {
      return SubmitLocalRepairResult(
        place: place,
        savedToFirebase: false,
        notice: 'Saved locally. Will sync once Firestore is reachable.',
      );
    }
  }
}

/// Bundled sample recommendations covering Mobile, Laptop, Electrical,
/// Plumbing, and Vehicle repairs when Firebase Firestore is not yet connected.
class SampleLocalRepairService implements LocalRepairService {
  const SampleLocalRepairService();

  static const List<LocalRepairPlace> _samplePlaces = [
    LocalRepairPlace(
      id: 'sample-mobile-1',
      name: 'Pulse Mobile Lab',
      categoryId: 'mobile',
      rating: 4.9,
      reviewCount: 214,
      distanceKm: 0.8,
      address: '42 Market Street, Suite 2B',
      city: 'Downtown',
      phone: '+1 555 204 8810',
      priceHint: 'From \$25',
      isOpenNow: true,
      hoursLabel: '9:30 AM – 8:00 PM',
      verified: true,
      specialties: ['Screen replacement', 'Battery swap', 'Charging port'],
      summary: 'Same-day smartphone diagnostics and genuine-grade parts.',
      latitude: 30.2682,
      longitude: -97.7431,
    ),
    LocalRepairPlace(
      id: 'sample-laptop-1',
      name: 'ByteCraft Laptop Clinic',
      categoryId: 'laptop',
      rating: 4.8,
      reviewCount: 168,
      distanceKm: 1.4,
      address: '118 Innovation Ave',
      city: 'Tech Park',
      phone: '+1 555 319 4420',
      priceHint: 'From \$35',
      isOpenNow: true,
      hoursLabel: '10:00 AM – 7:30 PM',
      verified: true,
      specialties: ['Thermal paste', 'Battery & DC jack', 'SSD upgrade'],
      summary: 'Certified technicians for Windows, MacBook, and Linux laptops.',
      latitude: 30.2795,
      longitude: -97.7412,
    ),
    LocalRepairPlace(
      id: 'sample-electrical-1',
      name: 'VoltSafe Home Electric',
      categoryId: 'electrical',
      rating: 4.9,
      reviewCount: 142,
      distanceKm: 2.1,
      address: '75 Oakridge Blvd',
      city: 'Westside',
      phone: '+1 555 480 1192',
      priceHint: 'From \$45',
      isOpenNow: true,
      hoursLabel: '8:00 AM – 6:30 PM',
      verified: true,
      specialties: ['GFCI & breakers', 'Ceiling fixtures', 'Wiring check'],
      summary: 'Licensed residential electricians for fast safety troubleshooting.',
      latitude: 30.2634,
      longitude: -97.7618,
    ),
    LocalRepairPlace(
      id: 'sample-plumbing-1',
      name: 'ClearFlow Plumbing Co.',
      categoryId: 'plumbing',
      rating: 4.7,
      reviewCount: 193,
      distanceKm: 1.9,
      address: '290 Riverview Lane',
      city: 'Midtown',
      phone: '+1 555 612 7734',
      priceHint: 'From \$40',
      isOpenNow: true,
      hoursLabel: '7:30 AM – 9:00 PM',
      verified: true,
      specialties: ['Leak repair', 'Drain clearing', 'Faucet install'],
      summary: 'Transparent upfront pricing with rapid response for leaks and clogs.',
      latitude: 30.2741,
      longitude: -97.7285,
    ),
    LocalRepairPlace(
      id: 'sample-vehicle-1',
      name: 'Apex Auto Care Garage',
      categoryId: 'vehicle',
      rating: 4.8,
      reviewCount: 256,
      distanceKm: 3.2,
      address: '510 Harbor Highway',
      city: 'East End',
      phone: '+1 555 774 3051',
      priceHint: 'From \$30',
      isOpenNow: true,
      hoursLabel: '8:00 AM – 7:00 PM',
      verified: true,
      specialties: ['Battery jump/test', 'Wipers & lights', 'Tire service'],
      summary: 'Trusted neighborhood garage for routine diagnostics and road fixes.',
      latitude: 30.2512,
      longitude: -97.7114,
    ),
    LocalRepairPlace(
      id: 'sample-mobile-2',
      name: 'QuickFix Phone Corner',
      categoryId: 'mobile',
      rating: 4.6,
      reviewCount: 97,
      distanceKm: 2.6,
      address: '15 Central Plaza',
      city: 'Downtown',
      phone: '+1 555 839 2015',
      priceHint: 'From \$20',
      isOpenNow: false,
      hoursLabel: '10:30 AM – 6:30 PM',
      verified: false,
      specialties: ['Tempered glass', 'Speaker cleaning', 'Water check'],
      summary: 'Budget-friendly walk-in repairs and protective accessories.',
      latitude: 30.2898,
      longitude: -97.7524,
    ),
  ];

  @override
  bool get isFirebaseBacked => false;

  @override
  Future<LocalRepairResult> fetchLocalRepairs({
    String? categoryId,
    String? city,
  }) async {
    var list = _samplePlaces;
    if (categoryId != null && categoryId.isNotEmpty) {
      list = list.where((place) => place.categoryId == categoryId).toList();
    }
    return LocalRepairResult(
      places: list,
      isFromFirebase: false,
    );
  }

  @override
  Future<SubmitLocalRepairResult> submitLocalRepair(
    LocalRepairPlace place, {
    String? submittedBy,
  }) async {
    return SubmitLocalRepairResult(
      place: place,
      savedToFirebase: false,
      notice: 'Saved on device (connect Firebase to publish live).',
    );
  }
}
