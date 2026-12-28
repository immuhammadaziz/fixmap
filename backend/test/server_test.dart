import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:fixmap_backend/router.dart';
import 'package:fixmap_backend/security.dart';
import 'package:fixmap_backend/spatial.dart';
import 'package:fixmap_backend/store.dart';

class FakeJwtVerifier extends FirebaseJwtVerifier {
  FakeJwtVerifier() : super(projectId: 'test-project');

  @override
  Future<VerifiedFirebaseUser?> verify(String idToken) async {
    if (idToken == 'citizen-token') {
      return const VerifiedFirebaseUser(uid: 'uid-citizen-1', email: 'citizen@example.com', name: 'Citizen');
    }
    if (idToken == 'staff-token') {
      return const VerifiedFirebaseUser(uid: 'uid-staff-1', email: 'dispatcher@fixmap.local', name: 'Dispatcher');
    }
    if (idToken == 'admin-token') {
      return const VerifiedFirebaseUser(uid: 'uid-admin-1', email: 'admin@fixmap.local', name: 'Admin');
    }
    return null;
  }
}

void main() {
  late Directory tmpDir;
  late BackendStore store;
  late Handler handler;

  setUp(() async {
    tmpDir = Directory.systemTemp.createTempSync('fixmap_backend_test_');
    final pilot = PilotData.load('pilot-district.json');
    store = BackendStore(pilot: pilot, dataDir: tmpDir.path);
    await store.init();
    handler = buildFixMapHandler(store: store, jwtVerifier: FakeJwtVerifier());
  });

  tearDown(() {
    if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
  });

  test('health and stats endpoints return 200', () async {
    final res = await handler(Request('GET', Uri.parse('http://localhost/api/v1/health')));
    expect(res.statusCode, 200);
    final body = jsonDecode(await res.readAsString()) as Map<String, dynamic>;
    expect(body['status'], 'healthy');
    expect((body['activeIssues'] as num).toInt(), greaterThan(0));

    final statsRes = await handler(Request('GET', Uri.parse('http://localhost/api/v1/stats')));
    expect(statsRes.statusCode, 200);
  });

  test('unauthenticated report creation returns 401 and invalid coordinates return 400', () async {
    final unauth = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/api/v1/issues'),
        body: jsonEncode({'categoryId': 'pothole', 'severity': 3, 'lat': 41.358, 'lng': 69.288}),
      ),
    );
    expect(unauth.statusCode, 401);

    final badCoords = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/api/v1/issues'),
        headers: {'authorization': 'Bearer citizen-token', 'content-type': 'application/json'},
        body: jsonEncode({'categoryId': 'pothole', 'severity': 3, 'lat': 120.0, 'lng': 69.288}),
      ),
    );
    expect(badCoords.statusCode, 400);
  });

  test('report creation, confirm, RBAC, and 50m GPS after-photo proof', () async {
    final createRes = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/api/v1/issues'),
        headers: {'authorization': 'Bearer citizen-token', 'content-type': 'application/json'},
        body: jsonEncode({
          'categoryId': 'pothole',
          'severity': 4,
          'lat': 41.358,
          'lng': 69.288,
          'note': 'Deep pothole',
        }),
      ),
    );
    expect(createRes.statusCode, 201);
    final created = (jsonDecode(await createRes.readAsString()) as Map<String, dynamic>)['issue'] as Map<String, dynamic>;
    final id = created['id'] as String;

    // Citizen cannot transition staff status
    final forbidden = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/api/v1/issues/$id/transition'),
        headers: {'authorization': 'Bearer citizen-token', 'content-type': 'application/json'},
        body: jsonEncode({'status': 'VERIFIED'}),
      ),
    );
    expect(forbidden.statusCode, 403);

    // Staff marks FIXED with GPS > 50m away -> 400
    final tooFar = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/api/v1/issues/$id/transition'),
        headers: {'authorization': 'Bearer staff-token', 'content-type': 'application/json'},
        body: jsonEncode({'status': 'FIXED', 'afterLat': 41.370, 'afterLng': 69.288}),
      ),
    );
    expect(tooFar.statusCode, 400);

    // Staff marks FIXED within 50m -> 200
    final ok = await handler(
      Request(
        'POST',
        Uri.parse('http://localhost/api/v1/issues/$id/transition'),
        headers: {'authorization': 'Bearer staff-token', 'content-type': 'application/json'},
        body: jsonEncode({'status': 'FIXED', 'afterLat': 41.3581, 'afterLng': 69.2881}),
      ),
    );
    expect(ok.statusCode, 200);
  });

  test('strips EXIF APP1 segment from JPEG and enforces rate limits', () {
    // Minimal JPEG: SOI + APP1(len=6, "EXIF") + SOS + EOI
    final withExif = Uint8List.fromList([
      0xFF, 0xD8,
      0xFF, 0xE1, 0x00, 0x06, 0x45, 0x58, 0x49, 0x46,
      0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9,
    ]);
    final cleaned = stripExifFromJpeg(withExif);
    expect(cleaned[0], 0xFF);
    expect(cleaned[1], 0xD8);
    // APP1 (0xFF 0xE1) is removed
    expect(cleaned.contains(0xE1), isFalse);
    expect(cleaned.length, lessThan(withExif.length));

    final limiter = TokenBucketLimiter();
    limiter.consume('k', capacity: 2, windowSeconds: 60);
    limiter.consume('k', capacity: 2, windowSeconds: 60);
    expect(() => limiter.consume('k', capacity: 2, windowSeconds: 60), throwsA(isA<RateLimitExceeded>()));
  });
}
