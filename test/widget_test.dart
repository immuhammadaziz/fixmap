import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixmap_flutter/core/geo.dart';
import 'package:fixmap_flutter/core/lifecycle.dart';
import 'package:fixmap_flutter/core/scoring.dart';
import 'package:fixmap_flutter/models/issue.dart';
import 'package:fixmap_flutter/screens/dashboard_screen.dart';
import 'package:fixmap_flutter/services/fixmap_store.dart';

void main() {
  test('spatial distance and polygon containment', () {
    const ring = [
      LatLng(41.39, 69.24),
      LatLng(41.39, 69.34),
      LatLng(41.33, 69.34),
      LatLng(41.33, 69.24),
    ];
    expect(isInsidePolygon(41.358, 69.288, ring), isTrue);
    expect(isInsidePolygon(41.200, 69.288, ring), isFalse);
    expect(distanceMeters(41.358, 69.288, 41.358, 69.288), closeTo(0, 0.01));
  });

  test('explainable priority score calculation', () {
    final now = DateTime(2026, 12, 27);
    final places = [
      const PilotPlace(name: 'School #246', kind: 'SCHOOL', lat: 41.3585, lng: 69.2882),
    ];
    final b = computePriorityScore(
      severity: 4,
      confirmations: 3,
      lat: 41.358,
      lng: 69.288,
      createdAt: now.subtract(const Duration(days: 4)),
      places: places,
      now: now,
    );
    expect(b.severityPoints, 48);
    expect(b.confirmPoints, 12);
    expect(b.nearPlacePoints, 14);
    expect(b.agePoints, 4);
    expect(b.total, 78);
  });

  test('lifecycle transitions and 50m after-photo proof', () {
    expect(canTransition(IssueStatus.reported, IssueStatus.verified, UserRole.dispatcher), isTrue);
    expect(canTransition(IssueStatus.fixed, IssueStatus.reopened, UserRole.citizen), isTrue);
    expect(
      isAfterPhotoWithinRange(issueLat: 41.358, issueLng: 69.288, photoLat: 41.3581, photoLng: 69.2881),
      isTrue,
    );
    expect(
      isAfterPhotoWithinRange(issueLat: 41.358, issueLng: 69.288, photoLat: 41.365, photoLng: 69.288),
      isFalse,
    );
  });

  testWidgets('DashboardScreen and theme switching work cleanly', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FixMapStore();
    await tester.runAsync(() => store.init());

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          themeMode: store.themeMode,
          home: Scaffold(body: DashboardScreen(store: store)),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Repair statistics'), findsOneWidget);
    expect(store.themeMode, ThemeMode.system);

    await tester.runAsync(() => store.setThemeMode(ThemeMode.dark));
    await tester.pump();
    expect(store.themeMode, ThemeMode.dark);
  });
}
