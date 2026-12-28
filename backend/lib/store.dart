import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'spatial.dart';

class ScoringWeights {
  const ScoringWeights({
    this.version = 1,
    this.severityPer = 12,
    this.confirmPer = 4,
    this.nearPlacePoints = 14,
    this.nearPlaceRadiusM = 150,
    this.agePerDay = 1,
  });

  final int version;
  final int severityPer;
  final int confirmPer;
  final int nearPlacePoints;
  final int nearPlaceRadiusM;
  final int agePerDay;

  Map<String, dynamic> toJson() => {
        'version': version,
        'severityPer': severityPer,
        'confirmPer': confirmPer,
        'nearPlacePoints': nearPlacePoints,
        'nearPlaceRadiusM': nearPlaceRadiusM,
        'agePerDay': agePerDay,
      };
}

class BackendIssue {
  BackendIssue({
    required this.id,
    required this.publicRef,
    required this.categoryId,
    required this.severity,
    required this.status,
    required this.lat,
    required this.lng,
    required this.address,
    required this.note,
    required this.confirmations,
    required this.confirmedBy,
    required this.reportCount,
    required this.createdAt,
    required this.dueAt,
    this.fixedAt,
    this.assignedCrew,
    this.beforePhotoId,
    this.afterPhotoId,
    required this.score,
    required this.breakdown,
    this.reporterUid,
  });

  final String id;
  final String publicRef;
  String categoryId;
  int severity;
  String status;
  final double lat;
  final double lng;
  final String address;
  final String note;
  int confirmations;
  final List<String> confirmedBy;
  int reportCount;
  final DateTime createdAt;
  DateTime dueAt;
  DateTime? fixedAt;
  String? assignedCrew;
  String? beforePhotoId;
  String? afterPhotoId;
  int score;
  Map<String, dynamic> breakdown;
  final String? reporterUid;

  bool get isOpen => status != 'FIXED' && status != 'CLOSED' && status != 'REJECTED';

  Map<String, dynamic> toPublicJson() => {
        'id': id,
        'publicRef': publicRef,
        'categoryId': categoryId,
        'severity': severity,
        'status': status,
        'lat': lat,
        'lng': lng,
        'address': address,
        'note': note,
        'confirmations': confirmations,
        'reportCount': reportCount,
        'createdAt': createdAt.toIso8601String(),
        'dueAt': dueAt.toIso8601String(),
        'fixedAt': fixedAt?.toIso8601String(),
        'assignedCrew': assignedCrew,
        'beforePhotoUrl': beforePhotoId != null ? '/api/v1/photos/$beforePhotoId' : null,
        'afterPhotoUrl': afterPhotoId != null ? '/api/v1/photos/$afterPhotoId' : null,
        'score': score,
        'breakdown': breakdown,
      };

  factory BackendIssue.fromJson(Map<String, dynamic> j) => BackendIssue(
        id: j['id'] as String,
        publicRef: j['publicRef'] as String,
        categoryId: j['categoryId'] as String,
        severity: (j['severity'] as num).toInt(),
        status: j['status'] as String,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        address: (j['address'] as String?) ?? 'Yunusobod',
        note: (j['note'] as String?) ?? '',
        confirmations: (j['confirmations'] as num?)?.toInt() ?? 0,
        confirmedBy: List<String>.from((j['confirmedBy'] as List?) ?? const []),
        reportCount: (j['reportCount'] as num?)?.toInt() ?? 1,
        createdAt: DateTime.parse(j['createdAt'] as String),
        dueAt: DateTime.parse(j['dueAt'] as String),
        fixedAt: j['fixedAt'] != null ? DateTime.parse(j['fixedAt'] as String) : null,
        assignedCrew: j['assignedCrew'] as String?,
        beforePhotoId: j['beforePhotoId'] as String?,
        afterPhotoId: j['afterPhotoId'] as String?,
        score: (j['score'] as num).toInt(),
        breakdown: Map<String, dynamic>.from((j['breakdown'] as Map?) ?? const {}),
        reporterUid: j['reporterUid'] as String?,
      );

  Map<String, dynamic> toStorageJson() => {
        ...toPublicJson(),
        'confirmedBy': confirmedBy,
        'beforePhotoId': beforePhotoId,
        'afterPhotoId': afterPhotoId,
        'reporterUid': reporterUid,
      };
}

class BackendStore {
  BackendStore({
    required this.pilot,
    this.projectId = 'utilitarian-subject-n3zd3',
    this.databaseId = 'fixmap-db',
    this.dataDir = 'data',
  });

  final PilotData pilot;
  final String projectId;
  final String databaseId;
  final String dataDir;

  final List<BackendIssue> issues = [];
  final Map<String, ({Uint8List bytes, String mimeType})> photos = {};
  final List<Map<String, dynamic>> auditLogs = [];
  final Map<String, String> staffRoles = {
    'dispatcher@fixmap.local': 'DISPATCHER',
    'crew@fixmap.local': 'FIELD_WORKER',
    'manager@fixmap.local': 'MANAGER',
    'admin@fixmap.local': 'ADMIN',
  };
  final Map<String, int> categoryRadii = {
    'pothole': 50,
    'streetlight': 30,
    'bin': 30,
    'water_leak': 50,
    'sidewalk': 50,
    'crossing': 50,
  };
  ScoringWeights weights = const ScoringWeights();
  int _counter = 100;

  Future<void> init() async {
    final dir = Directory(dataDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final loadedRemote = await _loadFromFirestore();
    if (loadedRemote && issues.isNotEmpty) {
      issues.sort((a, b) => b.score.compareTo(a.score));
      _saveLocal();
      return;
    }

    final stateFile = File('$dataDir/state.json');
    if (stateFile.existsSync()) {
      try {
        final raw = jsonDecode(stateFile.readAsStringSync()) as Map<String, dynamic>;
        _counter = (raw['counter'] as num?)?.toInt() ?? 100;
        final rawIssues = (raw['issues'] as List?) ?? [];
        issues
          ..clear()
          ..addAll(rawIssues.map((e) => BackendIssue.fromJson(Map<String, dynamic>.from(e as Map))));
        final rawLogs = (raw['auditLogs'] as List?) ?? [];
        auditLogs
          ..clear()
          ..addAll(rawLogs.map((e) => Map<String, dynamic>.from(e as Map)));
        if (issues.isNotEmpty) return;
      } catch (_) {}
    }
    _seed();
    _saveLocal();
    for (final issue in issues) {
      await _syncFirestore(issue);
    }
  }

  void _seed() {
    const cats = ['pothole', 'streetlight', 'bin', 'water_leak', 'sidewalk', 'crossing'];
    const statuses = ['REPORTED', 'VERIFIED', 'ASSIGNED', 'IN_PROGRESS', 'FIXED', 'CLOSED'];
    const streets = [
      'Amir Temur Ave',
      'Ahmad Donish St',
      'Bogishamol St',
      'Yunusota St',
      'Chinobod St',
      'Yangishahar St',
    ];
    final rng = math.Random(2026);
    final now = DateTime.now();

    for (var i = 0; i < 24; i++) {
      final cat = cats[i % cats.length];
      final status = statuses[i % statuses.length];
      final sev = 1 + (i * 3 + rng.nextInt(5)) % 5;
      final conf = rng.nextInt(5);
      final createdAt = now.subtract(Duration(days: 1 + rng.nextInt(30)));
      final lat = 41.345 + rng.nextDouble() * 0.03;
      final lng = 69.270 + rng.nextDouble() * 0.04;
      final calc = computeScore(sev, conf, lat, lng, createdAt, now);
      final isFixed = status == 'FIXED' || status == 'CLOSED';
      issues.add(
        BackendIssue(
          id: 'issue-${i + 1}',
          publicRef: 'FM-26-${(i + 1).toString().padLeft(5, '0')}',
          categoryId: cat,
          severity: sev,
          status: status,
          lat: lat,
          lng: lng,
          address: '${streets[i % streets.length]}, ${12 + i * 2}',
          note: 'Reported ${cat.replaceAll('_', ' ')} near pedestrian crossing.',
          confirmations: conf,
          confirmedBy: [],
          reportCount: 1,
          createdAt: createdAt,
          dueAt: _dueFor(sev, createdAt),
          fixedAt: isFixed ? createdAt.add(Duration(hours: 18 + rng.nextInt(72))) : null,
          assignedCrew: (status == 'ASSIGNED' || status == 'IN_PROGRESS' || isFixed)
              ? 'Road Crew Alpha'
              : null,
          score: calc.total,
          breakdown: calc.breakdown,
        ),
      );
    }
    issues.sort((a, b) => b.score.compareTo(a.score));
  }

  ({int total, Map<String, dynamic> breakdown}) computeScore(
    int severity,
    int confirmations,
    double lat,
    double lng,
    DateTime createdAt,
    DateTime now,
  ) {
    final sevPts = math.min(60, math.max(1, severity) * weights.severityPer);
    final confPts = math.min(20, math.max(0, confirmations) * weights.confirmPer);

    String? nearestName;
    double? nearestDist;
    for (final p in pilot.places) {
      final d = distanceMeters(lat, lng, p.lat, p.lng);
      if (d <= weights.nearPlaceRadiusM && (nearestDist == null || d < nearestDist)) {
        nearestDist = d;
        nearestName = p.name;
      }
    }
    final placePts = nearestDist != null ? weights.nearPlacePoints : 0;
    final agePts = math.min(6, math.max(0, now.difference(createdAt).inDays) * weights.agePerDay);
    final total = math.min(100, sevPts + confPts + placePts + agePts);

    return (
      total: total,
      breakdown: {
        'severityPoints': sevPts,
        'confirmPoints': confPts,
        'nearPlacePoints': placePts,
        'agePoints': agePts,
        'total': total,
        'nearestPlaceName': nearestName,
        'nearestPlaceDistanceM': nearestDist?.round(),
      },
    );
  }

  DateTime _dueFor(int sev, DateTime createdAt) {
    if (sev >= 5) return createdAt.add(const Duration(hours: 24));
    if (sev == 4) return createdAt.add(const Duration(hours: 72));
    if (sev == 3) return createdAt.add(const Duration(days: 7));
    return createdAt.add(const Duration(days: 30));
  }

  BackendIssue createIssue({
    required String categoryId,
    required int severity,
    required double lat,
    required double lng,
    required String note,
    required String reporterUid,
    String? beforePhotoId,
  }) {
    _counter++;
    final now = DateTime.now();
    final calc = computeScore(severity, 0, lat, lng, now, now);
    final issue = BackendIssue(
      id: 'issue-${now.millisecondsSinceEpoch}',
      publicRef: 'FM-26-${_counter.toString().padLeft(5, '0')}',
      categoryId: categoryId,
      severity: severity,
      status: 'REPORTED',
      lat: lat,
      lng: lng,
      address: 'Yunusobod (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})',
      note: note.trim().isEmpty ? 'Citizen report' : note.trim(),
      confirmations: 0,
      confirmedBy: [],
      reportCount: 1,
      createdAt: now,
      dueAt: _dueFor(severity, now),
      beforePhotoId: beforePhotoId,
      score: calc.total,
      breakdown: calc.breakdown,
      reporterUid: reporterUid,
    );
    issues.insert(0, issue);
    issues.sort((a, b) => b.score.compareTo(a.score));
    recordAudit('report.create', reporterUid, issue.publicRef);
    _saveLocal();
    _syncFirestore(issue);
    return issue;
  }

  String storePhoto(Uint8List bytes, String mimeType) {
    final id = 'ph-${DateTime.now().microsecondsSinceEpoch}';
    photos[id] = (bytes: bytes, mimeType: mimeType);
    final file = File('$dataDir/$id.bin');
    file.writeAsBytesSync(bytes);
    return id;
  }

  ({Uint8List bytes, String mimeType})? loadPhoto(String id) {
    final mem = photos[id];
    if (mem != null) return mem;
    final file = File('$dataDir/$id.bin');
    if (!file.existsSync()) return null;
    final bytes = file.readAsBytesSync();
    return (bytes: bytes, mimeType: 'image/jpeg');
  }

  void recompute(BackendIssue issue) {
    final calc = computeScore(issue.severity, issue.confirmations, issue.lat, issue.lng, issue.createdAt, DateTime.now());
    issue.score = calc.total;
    issue.breakdown = calc.breakdown;
  }

  void recordAudit(String action, String actor, String target) {
    auditLogs.insert(0, {
      'id': 'aud-${DateTime.now().microsecondsSinceEpoch}',
      'action': action,
      'actor': actor,
      'target': target,
      'ts': DateTime.now().toIso8601String(),
    });
    if (auditLogs.length > 100) auditLogs.removeLast();
  }

  void save() => _saveLocal();

  void _saveLocal() {
    try {
      File('$dataDir/state.json').writeAsStringSync(
        jsonEncode({
          'counter': _counter,
          'issues': issues.map((e) => e.toStorageJson()).toList(),
          'auditLogs': auditLogs,
        }),
      );
    } catch (_) {}
  }

  String roleForEmail(String? email) {
    if (email == null) return 'CITIZEN';
    return staffRoles[email.toLowerCase()] ?? 'CITIZEN';
  }

  void syncIssue(BackendIssue issue) {
    _syncFirestore(issue);
  }

  Future<bool> _loadFromFirestore() async {
    try {
      final token = await _getMetadataToken();
      if (token == null) return false;
      final uri = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/$databaseId/documents/issues?pageSize=200',
      );
      final res = await http.get(uri, headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return false;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final docs = (data['documents'] as List?) ?? [];
      if (docs.isEmpty) return false;

      issues.clear();
      for (final rawDoc in docs) {
        final doc = rawDoc as Map<String, dynamic>;
        final name = (doc['name'] as String).split('/').last;
        final fields = (doc['fields'] as Map<String, dynamic>?) ?? {};
        String str(String k, [String def = '']) => (fields[k]?['stringValue'] as String?) ?? def;
        int numInt(String k, [int def = 0]) =>
            int.tryParse((fields[k]?['integerValue'] as String?) ?? '') ?? def;
        double numDbl(String k, [double def = 0]) =>
            (fields[k]?['doubleValue'] as num?)?.toDouble() ?? def;

        final sev = numInt('severity', 3);
        final conf = numInt('confirmations', 0);
        final lat = numDbl('lat', 41.358);
        final lng = numDbl('lng', 69.288);
        final createdStr = str('createdAt', DateTime.now().toIso8601String());
        final createdAt = DateTime.tryParse(createdStr) ?? DateTime.now();
        final fixedStr = str('fixedAt');
        final calc = computeScore(sev, conf, lat, lng, createdAt, DateTime.now());

        issues.add(
          BackendIssue(
            id: name,
            publicRef: str('publicRef', 'FM-26-00000'),
            categoryId: str('categoryId', 'pothole'),
            severity: sev,
            status: str('status', 'REPORTED'),
            lat: lat,
            lng: lng,
            address: str('address', 'Yunusobod'),
            note: str('note', ''),
            confirmations: conf,
            confirmedBy: [],
            reportCount: numInt('reportCount', 1),
            createdAt: createdAt,
            dueAt: _dueFor(sev, createdAt),
            fixedAt: fixedStr.isNotEmpty ? DateTime.tryParse(fixedStr) : null,
            assignedCrew: str('assignedCrew').isEmpty ? null : str('assignedCrew'),
            beforePhotoId: str('beforePhotoId').isEmpty ? null : str('beforePhotoId'),
            afterPhotoId: str('afterPhotoId').isEmpty ? null : str('afterPhotoId'),
            score: calc.total,
            breakdown: calc.breakdown,
          ),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _syncFirestore(BackendIssue issue) async {
    try {
      final token = await _getMetadataToken();
      if (token == null) return;
      final uri = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/$databaseId/documents/issues/${issue.id}',
      );
      await http.patch(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'fields': {
            'publicRef': {'stringValue': issue.publicRef},
            'categoryId': {'stringValue': issue.categoryId},
            'severity': {'integerValue': '${issue.severity}'},
            'status': {'stringValue': issue.status},
            'lat': {'doubleValue': issue.lat},
            'lng': {'doubleValue': issue.lng},
            'address': {'stringValue': issue.address},
            'note': {'stringValue': issue.note},
            'confirmations': {'integerValue': '${issue.confirmations}'},
            'reportCount': {'integerValue': '${issue.reportCount}'},
            'createdAt': {'stringValue': issue.createdAt.toIso8601String()},
            if (issue.fixedAt != null) 'fixedAt': {'stringValue': issue.fixedAt!.toIso8601String()},
            if (issue.assignedCrew != null) 'assignedCrew': {'stringValue': issue.assignedCrew!},
            if (issue.beforePhotoId != null) 'beforePhotoId': {'stringValue': issue.beforePhotoId!},
            if (issue.afterPhotoId != null) 'afterPhotoId': {'stringValue': issue.afterPhotoId!},
            'score': {'integerValue': '${issue.score}'},
            'updatedAt': {'stringValue': DateTime.now().toIso8601String()},
          },
        }),
      );
    } catch (_) {}
  }

  Future<String?> _getMetadataToken() async {
    final envToken = Platform.environment['GOOGLE_OAUTH_ACCESS_TOKEN'];
    if (envToken != null && envToken.isNotEmpty) return envToken;
    try {
      final res = await http
          .get(
            Uri.parse('http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token'),
            headers: {'Metadata-Flavor': 'Google'},
          )
          .timeout(const Duration(milliseconds: 500));
      if (res.statusCode == 200) {
        return (jsonDecode(res.body) as Map<String, dynamic>)['access_token'] as String?;
      }
    } catch (_) {}
    return null;
  }
}
