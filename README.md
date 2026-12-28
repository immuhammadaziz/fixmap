# FixMap Flutter (Mobile + Web)

Cross-platform **Dart / Flutter** implementation of **FixMap** for **Yunusobod, Tashkent**, targeting Android, iOS, and Web from a single codebase.

## Features
- **Interactive Yunusobod Atlas (`lib/screens/atlas_screen.dart`)**: `flutter_map` with OpenStreetMap / Carto Light & Dark tiles, Yunusobod district polygon, category/status filters, and sorted priority queue.
- **Sub-30s Citizen Reporting (`lib/screens/report_screen.dart`)**: 3-step progress rail, photo picker, map pin picker with ray-casting Yunusobod boundary check (`lib/core/geo.dart`), AI category/severity suggestion + override, 50 m duplicate check, and offline queue (`SharedPreferences`).
- **Issue Detail (`lib/screens/issue_detail_screen.dart`)**: Explainable priority breakdown (`severity*12 + confirmations*4 + nearPlace*14 + age*1`), interactive Before/After curtain slider, +1 confirm, follow, and reopen.
- **Public Statistics (`lib/screens/dashboard_screen.dart`)**: Open/Fixed/Median/Overdue KPIs, category breakdown, and 120 m recurring hotspots.
- **Staff Console (`lib/screens/staff_screen.dart`)**: Dispatcher queue search, crew assignment, `< 50 m` GPS after-photo verification, scoring weights versioning, and audit log.
- **Firebase Auth & Firestore (`lib/services/firebase_service.dart`)**: Google Sign-In, Email/Password account creation & login, and Firestore (`fixmap-db`) issue sync.
- **Appearance & Languages**: Light, Dark, and System theme modes (`lib/core/theme.dart`), plus `EN`, `RU`, and `UZ` translations (`lib/core/i18n.dart`).

## Run & Test

### 1. Dart Backend (`backend/`)
```bash
cd backend
dart pub get
dart analyze
dart test
dart run bin/server.dart   # Listens on http://localhost:8080
```

### 2. Flutter Mobile & Web
```bash
flutter pub get
flutter analyze
flutter test
flutter build web
```

To run locally against the Dart backend:
```bash
flutter run -d chrome --dart-define=FIXMAP_API_URL=http://localhost:8080
flutter run --dart-define=FIXMAP_API_URL=http://localhost:8080
```

### 3. Production Container (`backend/Dockerfile`)
Compiles `backend/bin/server.dart` to a native AOT executable (`dart compile exe`) serving `/api/v1/*` and optional static web assets from `public/`.

