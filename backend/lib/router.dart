import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'security.dart';
import 'spatial.dart';
import 'store.dart';
import 'vision.dart';

Handler buildFixMapHandler({
  required BackendStore store,
  required FirebaseJwtVerifier jwtVerifier,
  TokenBucketLimiter? limiter,
}) {
  final rateLimiter = limiter ?? TokenBucketLimiter();
  final router = Router();
  final latenciesMs = <double>[];

  Response jsonOk(Object data, {int status = 200}) => Response(
        status,
        body: jsonEncode(data),
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  Response jsonErr(int status, String code, String message, {Map<String, String>? extraHeaders}) => Response(
        status,
        body: jsonEncode({'error': {'code': code, 'message': message}}),
        headers: {
          'content-type': 'application/json; charset=utf-8',
          ...?extraHeaders,
        },
      );

  String clientIp(Request req) =>
      req.headers['x-forwarded-for']?.split(',').first.trim() ?? 'local';

  Future<VerifiedFirebaseUser?> requireAuth(Request req) async {
    final auth = req.headers['authorization'] ?? '';
    if (!auth.startsWith('Bearer ')) return null;
    final token = auth.substring(7).trim();
    if (token.isEmpty) return null;
    return jwtVerifier.verify(token);
  }

  router.get('/api/v1/health', (Request req) {
    final sorted = List<double>.from(latenciesMs)..sort();
    final p50 = sorted.isEmpty ? 0.0 : sorted[sorted.length ~/ 2];
    final p95 = sorted.isEmpty ? 0.0 : sorted[(sorted.length * 0.95).floor().clamp(0, sorted.length - 1)];
    return jsonOk({
      'status': 'healthy',
      'timestamp': DateTime.now().toIso8601String(),
      'boundaryPoints': store.pilot.boundary.length,
      'placesCount': store.pilot.places.length,
      'activeIssues': store.issues.length,
      'weightsVersion': store.weights.version,
      'telemetry': {
        'samples': sorted.length,
        'p50Ms': double.parse(p50.toStringAsFixed(1)),
        'p95Ms': double.parse(p95.toStringAsFixed(1)),
      },
    });
  });

  router.get('/api/v1/auth/me', (Request req) async {
    final user = await requireAuth(req);
    if (user == null) return jsonOk({'user': null});
    return jsonOk({
      'user': {
        'uid': user.uid,
        'email': user.email,
        'name': user.name,
        'role': store.roleForEmail(user.email),
      },
    });
  });

  router.get('/api/v1/issues', (Request req) {
    final qp = req.url.queryParameters;
    final category = qp['category'];
    final status = qp['status'];
    final q = qp['q']?.toLowerCase().trim() ?? '';

    final list = store.issues.where((i) {
      if (category != null && category.isNotEmpty && i.categoryId != category) return false;
      if (status != null && status.isNotEmpty && i.status != status) return false;
      if (q.isNotEmpty &&
          !i.publicRef.toLowerCase().contains(q) &&
          !i.address.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    return jsonOk({'items': list.map((e) => e.toPublicJson()).toList()});
  });

  router.post('/api/v1/photos/upload', (Request req) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');
    rateLimiter.consume('upload:${user.uid}', capacity: 20, windowSeconds: 600);

    final rawBytes = Uint8List.fromList(await req.read().expand((c) => c).toList());
    if (rawBytes.isEmpty) return jsonErr(400, 'EMPTY_FILE', 'No photo bytes provided.');
    if (rawBytes.length > 10 * 1024 * 1024) {
      return jsonErr(400, 'FILE_TOO_LARGE', 'Maximum photo size is 10 MB.');
    }

    final mime = detectImageMime(rawBytes);
    if (mime == null) {
      return jsonErr(400, 'INVALID_IMAGE', 'Unsupported image format. Use JPEG, PNG, or WebP.');
    }

    final sanitized = mime == 'image/jpeg' ? stripExifFromJpeg(rawBytes) : rawBytes;
    final photoId = store.storePhoto(sanitized, mime);
    final note = req.url.queryParameters['note'];
    final ai = await classifyPhoto(bytes: sanitized, mimeType: mime, note: note);

    return jsonOk({
      'photoId': photoId,
      'photoUrl': '/api/v1/photos/$photoId',
      'exifStripped': mime == 'image/jpeg',
      'ai': ai.toJson(),
    }, status: 201);
  });

  router.get('/api/v1/photos/<id>', (Request req, String id) {
    final found = store.loadPhoto(id);
    if (found == null) return jsonErr(404, 'NOT_FOUND', 'Photo not found.');
    return Response.ok(
      found.bytes,
      headers: {
        'content-type': found.mimeType,
        'cache-control': 'public, max-age=300',
      },
    );
  });

  router.post('/api/v1/issues', (Request req) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');
    rateLimiter.consume('report:${user.uid}', capacity: 10, windowSeconds: 600);

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final categoryId = body['categoryId'] as String?;
    final severity = (body['severity'] as num?)?.toInt();
    final lat = (body['lat'] as num?)?.toDouble();
    final lng = (body['lng'] as num?)?.toDouble();
    final note = (body['note'] as String?) ?? '';
    final photoId = body['photoId'] as String?;

    if (categoryId == null || !validCategories.contains(categoryId)) {
      return jsonErr(400, 'BAD_CATEGORY', 'Invalid category.');
    }
    if (severity == null || severity < 1 || severity > 5) {
      return jsonErr(400, 'BAD_SEVERITY', 'Severity must be between 1 and 5.');
    }
    if (lat == null || lng == null || !isInsidePolygon(lat, lng, store.pilot.boundary)) {
      return Response(
        422,
        body: jsonEncode({'error': {'code': 'OUTSIDE_PILOT', 'message': 'Location is outside Yunusobod boundary.'}}),
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    final radiusM = store.categoryRadii[categoryId] ?? 50;
    final duplicates = store.issues
        .where((i) => i.isOpen && i.categoryId == categoryId && distanceMeters(lat, lng, i.lat, i.lng) <= radiusM)
        .map((i) => {'id': i.id, 'publicRef': i.publicRef, 'address': i.address})
        .toList();

    final created = store.createIssue(
      categoryId: categoryId,
      severity: severity,
      lat: lat,
      lng: lng,
      note: note,
      reporterUid: user.uid,
      beforePhotoId: photoId,
    );

    return jsonOk({
      'issue': created.toPublicJson(),
      'duplicateCandidates': duplicates,
    }, status: 201);
  });

  router.post('/api/v1/issues/<id>/confirm', (Request req, String id) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');
    rateLimiter.consume('confirm:${user.uid}', capacity: 30, windowSeconds: 3600);

    final idx = store.issues.indexWhere((i) => i.id == id || i.publicRef == id);
    if (idx < 0) return jsonErr(404, 'NOT_FOUND', 'Issue not found.');
    final issue = store.issues[idx];
    if (!issue.confirmedBy.contains(user.uid)) {
      issue.confirmedBy.add(user.uid);
      issue.confirmations += 1;
      store.recompute(issue);
      store.recordAudit('issue.confirm', user.uid, issue.publicRef);
      store.syncIssue(issue);
      store.save();
    }
    return jsonOk({'issue': issue.toPublicJson()});
  });

  router.post('/api/v1/issues/<id>/reopen', (Request req, String id) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');

    final idx = store.issues.indexWhere((i) => i.id == id || i.publicRef == id);
    if (idx < 0) return jsonErr(404, 'NOT_FOUND', 'Issue not found.');
    final issue = store.issues[idx];
    if (issue.status != 'FIXED' && issue.status != 'CLOSED') {
      return jsonErr(400, 'NOT_FIXED', 'Only fixed or closed issues can be reopened.');
    }
    issue.status = 'REOPENED';
    issue.fixedAt = null;
    store.recordAudit('issue.reopen', user.uid, issue.publicRef);
    store.syncIssue(issue);
    store.save();
    return jsonOk({'issue': issue.toPublicJson()});
  });

  router.post('/api/v1/issues/<id>/transition', (Request req, String id) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');
    final role = store.roleForEmail(user.email);
    if (role == 'CITIZEN') return jsonErr(403, 'FORBIDDEN', 'Staff role required.');

    final idx = store.issues.indexWhere((i) => i.id == id || i.publicRef == id);
    if (idx < 0) return jsonErr(404, 'NOT_FOUND', 'Issue not found.');
    final issue = store.issues[idx];

    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final nextStatus = body['status'] as String?;
    const allowed = ['REPORTED', 'VERIFIED', 'ASSIGNED', 'IN_PROGRESS', 'FIXED', 'CLOSED', 'REJECTED'];
    if (nextStatus == null || !allowed.contains(nextStatus)) {
      return jsonErr(400, 'BAD_STATUS', 'Invalid status transition.');
    }

    if (nextStatus == 'FIXED') {
      final afterLat = (body['afterLat'] as num?)?.toDouble();
      final afterLng = (body['afterLng'] as num?)?.toDouble();
      final afterPhotoId = body['afterPhotoId'] as String?;
      if (afterLat == null || afterLng == null) {
        return jsonErr(400, 'GPS_PROOF_REQUIRED', 'GPS coordinates of the after photo are required.');
      }
      if (distanceMeters(issue.lat, issue.lng, afterLat, afterLng) > 50.0) {
        return jsonErr(400, 'GPS_TOO_FAR', 'After photo must be taken within 50 m of the issue.');
      }
      if (afterPhotoId != null) issue.afterPhotoId = afterPhotoId;
      issue.fixedAt = DateTime.now();
    }

    if (body['assignedCrew'] is String) {
      issue.assignedCrew = body['assignedCrew'] as String;
    }
    issue.status = nextStatus;
    store.recordAudit('issue.transition.$nextStatus', user.email ?? user.uid, issue.publicRef);
    store.syncIssue(issue);
    store.save();
    return jsonOk({'issue': issue.toPublicJson()});
  });

  router.get('/api/v1/stats', (Request req) {
    final openCount = store.issues.where((i) => i.isOpen).length;
    final fixed = store.issues.where((i) => i.fixedAt != null).toList();
    final now = DateTime.now();
    final overdueCount = store.issues.where((i) => i.isOpen && i.dueAt.isBefore(now)).length;
    final hours = fixed.map((i) => i.fixedAt!.difference(i.createdAt).inHours).toList()..sort();
    final medianH = hours.isEmpty ? null : hours[hours.length ~/ 2];

    final cells = <String, List<BackendIssue>>{};
    for (final i in store.issues) {
      cells.putIfAbsent(hotspotCellKey(i.lat, i.lng), () => []).add(i);
    }
    final hotspots = cells.values
        .where((g) => g.length >= 2)
        .map((g) => {
              'address': g.first.address,
              'count': g.length,
              'latestRef': g.first.publicRef,
              'categoryId': g.first.categoryId,
            })
        .toList();

    return jsonOk({
      'openCount': openCount,
      'fixedCount': fixed.length,
      'overdueCount': overdueCount,
      'medianRepairHours': medianH,
      'hotspots': hotspots,
    });
  });

  router.get('/api/v1/admin/audit', (Request req) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');
    final role = store.roleForEmail(user.email);
    if (role != 'ADMIN' && role != 'MANAGER') return jsonErr(403, 'FORBIDDEN', 'Manager or Admin required.');
    return jsonOk({'weights': store.weights.toJson(), 'auditLogs': store.auditLogs});
  });

  router.post('/api/v1/admin/weights', (Request req) async {
    final user = await requireAuth(req);
    if (user == null) return jsonErr(401, 'UNAUTHENTICATED', 'Sign in required.');
    if (store.roleForEmail(user.email) != 'ADMIN') return jsonErr(403, 'FORBIDDEN', 'Admin role required.');
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    store.weights = ScoringWeights(
      version: store.weights.version + 1,
      severityPer: (body['severityPer'] as num?)?.toInt() ?? store.weights.severityPer,
      confirmPer: (body['confirmPer'] as num?)?.toInt() ?? store.weights.confirmPer,
      nearPlacePoints: (body['nearPlacePoints'] as num?)?.toInt() ?? store.weights.nearPlacePoints,
      nearPlaceRadiusM: (body['nearPlaceRadiusM'] as num?)?.toInt() ?? store.weights.nearPlaceRadiusM,
      agePerDay: (body['agePerDay'] as num?)?.toInt() ?? store.weights.agePerDay,
    );
    for (final i in store.issues) {
      store.recompute(i);
    }
    store.issues.sort((a, b) => b.score.compareTo(a.score));
    store.recordAudit('admin.weights_v${store.weights.version}', user.email ?? user.uid, 'ScoringWeights');
    store.save();
    return jsonOk({'weights': store.weights.toJson()});
  });

  final pipeline = const Pipeline().addMiddleware((inner) {
    return (Request req) async {
      const corsHeaders = {
        'access-control-allow-origin': '*',
        'access-control-allow-methods': 'GET, POST, PATCH, DELETE, OPTIONS',
        'access-control-allow-headers': 'Origin, Content-Type, Authorization',
        'x-content-type-options': 'nosniff',
        'x-frame-options': 'DENY',
      };
      if (req.method == 'OPTIONS') {
        return Response.ok('', headers: corsHeaders);
      }

      final sw = Stopwatch()..start();
      Response res;
      try {
        rateLimiter.consume('ip:${clientIp(req)}', capacity: 120, windowSeconds: 60);
        res = await inner(req);
      } on RateLimitExceeded catch (e) {
        res = jsonErr(429, 'RATE_LIMITED', 'Too many requests.', extraHeaders: {'retry-after': '${e.retryAfterSeconds}'});
      } on FormatException {
        res = jsonErr(400, 'BAD_JSON', 'Malformed JSON body.');
      } catch (_) {
        res = jsonErr(500, 'INTERNAL', 'Internal server error.');
      }
      sw.stop();
      final ms = sw.elapsedMicroseconds / 1000.0;
      latenciesMs.add(ms);
      if (latenciesMs.length > 500) latenciesMs.removeAt(0);
      return res.change(headers: {
        ...corsHeaders,
        'x-response-time-ms': ms.toStringAsFixed(1),
        'x-request-id': 'fm-${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(999)}',
      });
    };
  }).addHandler(router.call);

  return pipeline;
}
