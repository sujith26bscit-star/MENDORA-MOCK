# Mendora

**Mendora** is an offline-first Flutter Android application that helps users access repair recommendations, follow topic-specific step-by-step guidance, and track completed work.

## Features

- **Personalized Recommendations (Home)** — Search repairs, tools, or topics; view quick summary metrics (completed count, active guides, estimated savings); resume in-progress guides; and discover recommended repairs ranked by your focus topics, bookmarks, difficulty, and duration.
- **Topic-Specific Guidance (Topics)** — Browse 10 repair categories (Mobile Repair, Laptop Repair, Electrical, Plumbing, Vehicle Repair, Furniture, Appliances, Walls & Paint, Doors & Outdoors, Bikes & Gear) with difficulty filtering and focus-topic starring.
- **Interactive Repair Checklists (Guide Detail)** — Review safety notes, required tools, and materials, then tap steps to check them off with instant SQLite persistence and expandable pro tips.
- **Work Log Tracker (Work Log)** — Track both **In Progress** checklists (swipe to dismiss) and **Completed** repairs with category filters, manual custom repair logging, notes, undoable deletion, and total time/savings summaries.
- **Local Preferences (Settings)** — Light / Dark / System theme mode, preferred focus topics, local history clearing, and a safety disclaimer.

## Project Structure

```text
mendora/
├── android/                  # Android Gradle (Kotlin DSL) config, manifests, MainActivity
├── assets/
│   ├── data/
│   │   └── repair_guides.json
│   └── images/
├── lib/
│   ├── main.dart             # Entry point
│   ├── app.dart              # Root MaterialApp + Provider wiring
│   ├── core/
│   │   ├── constants/        # Spacing, radii, strings, asset/db constants
│   │   ├── theme/            # Light/dark Material 3 themes, palette, typography
│   │   └── utils/            # Date/duration formatting and icon mapping
│   ├── models/               # RepairCategory, RepairGuide, RepairStep, ActiveRepair, CompletedWork
│   ├── database/             # AppDatabase (SQLite schema & lifecycle)
│   ├── services/             # GuideRepository, WorkLogService (SQLite + in-memory), RecommendationService
│   ├── providers/            # MendoraProvider (ChangeNotifier)
│   ├── widgets/              # Reusable cards, badges, step tiles, empty states
│   └── screens/              # Home, Topics, TopicGuides, GuideDetail, WorkTracker, Settings, MainShell
├── test/                     # Unit & widget tests
├── analysis_options.yaml
└── pubspec.yaml
```

## Getting Started

Prerequisites:
- Flutter SDK `>= 3.27.0` (Dart `>= 3.6.0`)
- Android Studio / Android SDK (minSdk 21)

```powershell
cd mendora
flutter pub get
flutter analyze
flutter test
flutter run
```

To build a release Android APK:

```powershell
flutter build apk --release
```

Output APK location: `build/app/outputs/flutter-apk/app-release.apk`.

## Firebase Authentication Setup

Mendora includes full `firebase_core` + `firebase_auth` integration (`lib/services/auth_service.dart`, `lib/screens/auth/login_screen.dart`, and `lib/screens/auth/register_screen.dart`). Until Firebase is connected, the app runs safely without crashing in guest/local mode.

To enable live Firebase sign-in:

1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication → Sign-in method → Email/Password**.
3. Register an Android app with package name **`com.mendora.app`**.
4. Download `google-services.json` and place it at `mendora/android/app/google-services.json` (or run `flutterfire configure`).
5. Uncomment the `com.google.gms.google-services` plugin lines in:
   - `android/settings.gradle.kts`
   - `android/app/build.gradle.kts`
6. Run `flutter pub get` and rebuild the app.

### Cloud Firestore Schema for Local Repairs

Create a collection named **`local_repairs`** in Cloud Firestore with documents structured like:

```json
{
  "name": "Pulse Mobile Lab",
  "categoryId": "mobile",
  "rating": 4.9,
  "reviewCount": 214,
  "distanceKm": 0.8,
  "address": "42 Market Street, Suite 2B",
  "city": "Downtown",
  "phone": "+1 555 204 8810",
  "priceHint": "From $25",
  "isOpenNow": true,
  "hoursLabel": "9:30 AM – 8:00 PM",
  "verified": true,
  "specialties": ["Screen replacement", "Battery swap", "Charging port"],
  "summary": "Same-day smartphone diagnostics and genuine-grade parts.",
  "latitude": 30.2682,
  "longitude": -97.7431
}
```

Valid `categoryId` values: `mobile`, `laptop`, `electrical`, `plumbing`, `vehicle`, `furniture`, `appliances`, `walls`, `outdoors`, `bikes`.

Until Firestore is populated or reachable, Mendora displays bundled sample local pros with a **Sample** badge (automatically switching to **Firebase** once live documents load).

### Real-Time Notifications (Firebase Cloud Messaging)

1. In Firebase Console → **Messaging**, send a test notification or broadcast to topic **`mendora_tips`**.
2. Android 13+ notification permission (`POST_NOTIFICATIONS`) is already declared in `android/app/src/main/AndroidManifest.xml`.
3. When Firebase is connected, live messages arrive via `FirebaseMessaging.onMessage` and persist offline in the SQLite `app_notifications` table. You can copy the device **FCM Token** directly from **Notifications**.

### Role-Based Admin Access (Custom Claims)

Admin Portal access (`lib/screens/admin/admin_login_screen.dart`) never uses hardcoded client passwords. Assign roles server-side with the Firebase Admin SDK:

```js
await admin.auth().setCustomUserClaims(uid, { role: 'admin' }); // or 'moderator'
```

Enforce the same claims in Firestore Security Rules:

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /local_repairs/{docId} {
      allow read: if true;
      allow create: if request.auth != null;
      allow update: if request.auth.token.role in ['admin', 'moderator'];
      allow delete: if request.auth.token.role == 'admin';
    }
  }
}
```

### Deploy Firestore & Storage Security Rules

Ready-to-deploy rule files are included in `firebase/`:
- `firebase/firestore.rules` — protects `users/{uid}` data, community comments, admin broadcasts, and role-gated `local_repairs` moderation.
- `firebase/storage.rules` — restricts `avatars/{uid}.jpg` writes/deletes to the owning user (< 5 MB images).

```powershell
firebase deploy --only firestore:rules,storage
```

> Note: Release builds currently use the debug signing config. Configure a production keystore in `android/app/build.gradle.kts` before publishing.
