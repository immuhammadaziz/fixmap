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

```bash
flutter pub get
flutter analyze
flutter test
flutter build web
```

To run locally:
```bash
flutter run -d chrome      # Web
flutter run                # Connected Android / iOS device
```
