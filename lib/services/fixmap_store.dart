import 'dart:convert';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/geo.dart';
import '../core/i18n.dart';
import '../core/lifecycle.dart';
import '../core/scoring.dart';
import '../models/issue.dart';
import 'api_client.dart';
import 'firebase_service.dart';

class FixMapStore extends ChangeNotifier {
  FixMapStore({FixMapApiClient? api}) : _api = api ?? FixMapApiClient();

  final FixMapApiClient _api;
  ThemeMode _themeMode = ThemeMode.system;
  AppLang _lang = AppLang.en;
  UserRole _activeRole = UserRole.citizen;
  ScoringWeights _weights = const ScoringWeights();

  List<LatLng> _boundary = [];
  List<PilotPlace> _places = [];
  final List<Issue> _issues = [];
  final List<OfflineReportDraft> _outbox = [];
  final List<AuditEntry> _auditLogs = [];
  final Map<IssueCategory, int> _categoryRadii = {
    for (final c in IssueCategory.values) c: c.defaultRadiusM,
  };

  bool _loaded = false;
  bool _offlineMode = false;
  int _refCounter = 140;

  ThemeMode get themeMode => _themeMode;
  AppLang get lang => _lang;
  S get s => S(_lang);
  UserRole get activeRole => _activeRole;
  ScoringWeights get weights => _weights;
  List<LatLng> get boundary => _boundary;
  List<PilotPlace> get places => _places;
  List<Issue> get issues => List.unmodifiable(_issues);
  List<OfflineReportDraft> get outbox => List.unmodifiable(_outbox);
  List<AuditEntry> get auditLogs => List.unmodifiable(_auditLogs);
  bool get loaded => _loaded;
  bool get offlineMode => _offlineMode;
  Map<IssueCategory, int> get categoryRadii => Map.unmodifiable(_categoryRadii);
  FixMapApiClient get api => _api;

  Future<void> init() async {
    if (_loaded) return;
    await _loadPrefs();
    await _loadPilotData();
    final remote = await _api.fetchIssues();
    if (remote != null && remote.isNotEmpty) {
      _issues
        ..clear()
        ..addAll(remote.map(_issueFromBackendJson));
    } else {
      _seedIssues();
    }
    _loaded = true;
    notifyListeners();
  }

  Issue _issueFromBackendJson(Map<String, dynamic> j) {
    final bd = Map<String, dynamic>.from((j['breakdown'] as Map?) ?? const {});
    final statusStr = (j['status'] as String?) ?? 'REPORTED';
    final status = IssueStatus.values.firstWhere(
      (s) => s.code == statusStr,
      orElse: () => IssueStatus.reported,
    );
    return Issue(
      id: j['id'] as String,
      publicRef: j['publicRef'] as String,
      category: IssueCategory.fromId((j['categoryId'] as String?) ?? 'pothole'),
      severity: (j['severity'] as num?)?.toInt() ?? 3,
      status: status,
      lat: (j['lat'] as num).toDouble(),
      lng: (j['lng'] as num).toDouble(),
      address: (j['address'] as String?) ?? 'Yunusobod',
      note: (j['note'] as String?) ?? '',
      confirmations: (j['confirmations'] as num?)?.toInt() ?? 0,
      reportCount: (j['reportCount'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(j['createdAt'] as String),
      dueAt: j['dueAt'] != null ? DateTime.parse(j['dueAt'] as String) : null,
      fixedAt: j['fixedAt'] != null ? DateTime.parse(j['fixedAt'] as String) : null,
      assignedCrew: j['assignedCrew'] as String?,
      beforePhotoLabel: j['beforePhotoUrl'] as String?,
      afterPhotoLabel: j['afterPhotoUrl'] as String?,
      hasApprovedBefore: true,
      hasApprovedAfter: j['afterPhotoUrl'] != null || status == IssueStatus.fixed || status == IssueStatus.closed,
      score: (j['score'] as num?)?.toInt() ?? 50,
      breakdown: ScoreBreakdown(
        severityPoints: (bd['severityPoints'] as num?)?.toInt() ?? 36,
        confirmPoints: (bd['confirmPoints'] as num?)?.toInt() ?? 0,
        nearPlacePoints: (bd['nearPlacePoints'] as num?)?.toInt() ?? 0,
        agePoints: (bd['agePoints'] as num?)?.toInt() ?? 0,
        total: (bd['total'] as num?)?.toInt() ?? ((j['score'] as num?)?.toInt() ?? 50),
        nearestPlaceName: bd['nearestPlaceName'] as String?,
        nearestPlaceDistanceM: (bd['nearestPlaceDistanceM'] as num?)?.toDouble(),
      ),
    );
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tm = prefs.getString('fm_theme_mode');
      if (tm == 'light') _themeMode = ThemeMode.light;
      if (tm == 'dark') _themeMode = ThemeMode.dark;
      if (tm == 'system') _themeMode = ThemeMode.system;

      final l = prefs.getString('fm_lang');
      if (l == 'ru') _lang = AppLang.ru;
      if (l == 'uz') _lang = AppLang.uz;

      final rawOutbox = prefs.getStringList('fm_outbox') ?? [];
      _outbox
        ..clear()
        ..addAll(rawOutbox.map((e) => OfflineReportDraft.fromJson(jsonDecode(e) as Map<String, dynamic>)));
    } catch (_) {
      // Ignore in test environments without SharedPreferences channel
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fm_theme_mode', mode.name);
    } catch (_) {}
  }

  Future<void> setLang(AppLang lang) async {
    _lang = lang;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fm_lang', lang.name);
    } catch (_) {}
  }

  void setRole(UserRole role) {
    _activeRole = role;
    notifyListeners();
  }

  void setOfflineMode(bool value) {
    _offlineMode = value;
    notifyListeners();
  }

  Future<void> _loadPilotData() async {
    try {
      final raw = await rootBundle.loadString('assets/data/pilot-district.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final geom = data['boundary'] as Map<String, dynamic>;
      final type = geom['type'] as String;
      final coords = geom['coordinates'] as List<dynamic>;
      List<dynamic> ringCoords;
      if (type == 'Polygon') {
        ringCoords = coords.first as List<dynamic>;
      } else {
        // MultiPolygon: take outer ring of largest polygon
        ringCoords = (coords.first as List<dynamic>).first as List<dynamic>;
      }
      _boundary = ringCoords
          .map((pt) => LatLng((pt[1] as num).toDouble(), (pt[0] as num).toDouble()))
          .toList();

      final rawPlaces = (data['places'] as List<dynamic>?) ?? [];
      _places = rawPlaces
          .map((p) => PilotPlace(
                name: (p['name'] as String?) ?? 'School',
                kind: (p['kind'] as String?) ?? 'SCHOOL',
                lat: (p['lat'] as num).toDouble(),
                lng: (p['lng'] as num).toDouble(),
              ))
          .toList();
    } catch (_) {
      // Fallback Yunusobod bounding ring if asset load fails in unit tests
      _boundary = const [
        LatLng(41.39, 69.24),
        LatLng(41.39, 69.34),
        LatLng(41.33, 69.34),
        LatLng(41.33, 69.24),
      ];
      _places = const [
        PilotPlace(name: 'School #246', kind: 'SCHOOL', lat: 41.361, lng: 69.286),
        PilotPlace(name: 'Yunusobod Polyclinic #52', kind: 'CLINIC', lat: 41.355, lng: 69.292),
      ];
    }
  }

  void _seedIssues() {
    if (_issues.isNotEmpty) return;
    final rng = math.Random(2026);
    final now = DateTime.now();
    const streets = [
      'Amir Temur Ave',
      'Ahmad Donish St',
      'Bogishamol St',
      'Yunusota St',
      'Chinobod St',
      'Yangishahar St',
      'Moyqorgon St',
      'Rixsiliy St',
    ];
    const crews = ['Road Crew Alpha', 'Lighting & Power Unit', 'Sanitation & Water'];
    const statuses = [
      IssueStatus.reported,
      IssueStatus.verified,
      IssueStatus.assigned,
      IssueStatus.inProgress,
      IssueStatus.fixed,
      IssueStatus.closed,
    ];

    for (var i = 0; i < 42; i++) {
      final cat = IssueCategory.values[i % IssueCategory.values.length];
      final status = statuses[i % statuses.length];
      final sev = 1 + (i * 3 + rng.nextInt(5)) % 5;
      final conf = rng.nextInt(6);
      final ageDays = 1 + rng.nextInt(35);
      final createdAt = now.subtract(Duration(days: ageDays));

      // Generate coordinates clustered around central Yunusobod
      final lat = 41.344 + rng.nextDouble() * 0.032;
      final lng = 69.268 + rng.nextDouble() * 0.042;
      final breakdown = computePriorityScore(
        severity: sev,
        confirmations: conf,
        lat: lat,
        lng: lng,
        createdAt: createdAt,
        places: _places,
        weights: _weights,
        now: now,
      );

      final isFixed = status == IssueStatus.fixed || status == IssueStatus.closed;
      final fixedAt = isFixed ? createdAt.add(Duration(hours: 14 + rng.nextInt(96))) : null;

      _issues.add(
        Issue(
          id: 'issue-$i',
          publicRef: 'FM-26-${(i + 1).toString().padLeft(5, '0')}',
          category: cat,
          severity: sev,
          severityAi: math.max(1, math.min(5, sev + (i % 4 == 0 ? -1 : 0))),
          status: status,
          lat: lat,
          lng: lng,
          address: '${streets[i % streets.length]}, ${10 + (i * 3) % 80}',
          note: 'Observed ${cat.id.replaceAll('_', ' ')} near pedestrian path.',
          confirmations: conf,
          reportCount: 1 + (i % 3 == 0 ? 1 : 0),
          createdAt: createdAt,
          dueAt: dueDateForSeverity(sev, createdAt),
          fixedAt: fixedAt,
          assignedCrew: (status == IssueStatus.assigned || status == IssueStatus.inProgress || isFixed)
              ? crews[cat.index % crews.length]
              : null,
          beforePhotoLabel: 'Before repair · ${streets[i % streets.length]}',
          afterPhotoLabel: isFixed ? 'After repair · crew verified' : null,
          hasApprovedBefore: true,
          hasApprovedAfter: isFixed,
          needsReview: i % 7 == 0,
          score: breakdown.total,
          breakdown: breakdown,
        ),
      );
    }
    _issues.sort((a, b) => b.score.compareTo(a.score));
  }

  bool isInsidePilot(double lat, double lng) => isInsidePolygon(lat, lng, _boundary);

  List<Issue> findNearbyDuplicates(double lat, double lng, IssueCategory category) {
    final radiusM = _categoryRadii[category] ?? category.defaultRadiusM;
    return _issues.where((issue) {
      if (!issue.status.isOpen || issue.category != category) return false;
      return distanceMeters(lat, lng, issue.lat, issue.lng) <= radiusM;
    }).toList();
  }

  ({IssueCategory category, int severity, double confidence}) suggestAiFromNote(String note) {
    final lower = note.toLowerCase();
    var cat = IssueCategory.pothole;
    if (lower.contains('light') || lower.contains('lamp') || lower.contains('dark')) {
      cat = IssueCategory.streetlight;
    } else if (lower.contains('bin') || lower.contains('trash') || lower.contains('garbage')) {
      cat = IssueCategory.bin;
    } else if (lower.contains('water') || lower.contains('leak') || lower.contains('pipe')) {
      cat = IssueCategory.waterLeak;
    } else if (lower.contains('sidewalk') || lower.contains('pavement')) {
      cat = IssueCategory.sidewalk;
    } else if (lower.contains('cross') || lower.contains('zebra') || lower.contains('school')) {
      cat = IssueCategory.crossing;
    }
    final sev = (lower.contains('danger') || lower.contains('deep') || lower.contains('broken')) ? 4 : 3;
    return (category: cat, severity: sev, confidence: 0.86);
  }

  Future<Issue?> submitReport({
    required IssueCategory category,
    required int severity,
    required double lat,
    required double lng,
    required String note,
    String? photoName,
    Uint8List? photoBytes,
  }) async {
    if (_offlineMode) {
      final draft = OfflineReportDraft(
        id: 'draft-${DateTime.now().millisecondsSinceEpoch}',
        category: category,
        severity: severity,
        lat: lat,
        lng: lng,
        note: note,
        createdAt: DateTime.now(),
        photoName: photoName,
      );
      _outbox.add(draft);
      await _persistOutbox();
      notifyListeners();
      return null;
    }

    String? uploadedPhotoId;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      try {
        final up = await _api.uploadPhoto(photoBytes, note: note);
        uploadedPhotoId = up?.photoId;
      } catch (_) {}
    }

    try {
      final remote = await _api.createIssue(
        categoryId: category.id,
        severity: severity,
        lat: lat,
        lng: lng,
        note: note,
        photoId: uploadedPhotoId,
      );
      if (remote != null) {
        final created = _issueFromBackendJson(remote);
        created.reportedByMe = true;
        created.followedByMe = true;
        _issues.insert(0, created);
        _issues.sort((a, b) => b.score.compareTo(a.score));
        _recordAudit('report.create', _activeRole.code, created.publicRef);
        notifyListeners();
        return created;
      }
    } catch (_) {
      // Fallback to local creation + Firestore sync when unauthenticated/offline
    }

    _refCounter++;
    final now = DateTime.now();
    final breakdown = computePriorityScore(
      severity: severity,
      confirmations: 0,
      lat: lat,
      lng: lng,
      createdAt: now,
      places: _places,
      weights: _weights,
      now: now,
    );

    final issue = Issue(
      id: 'issue-${now.millisecondsSinceEpoch}',
      publicRef: 'FM-26-${_refCounter.toString().padLeft(5, '0')}',
      category: category,
      severity: severity,
      severityAi: severity,
      status: IssueStatus.reported,
      lat: lat,
      lng: lng,
      address: 'Yunusobod (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})',
      note: note.trim().isEmpty ? 'Citizen report' : note.trim(),
      confirmations: 0,
      reportCount: 1,
      createdAt: now,
      dueAt: dueDateForSeverity(severity, now),
      beforePhotoLabel: photoName ?? 'Submitted street photo',
      hasApprovedBefore: true,
      score: breakdown.total,
      breakdown: breakdown,
      reportedByMe: true,
      followedByMe: true,
    );

    _issues.insert(0, issue);
    _issues.sort((a, b) => b.score.compareTo(a.score));
    _recordAudit('report.create', _activeRole.code, issue.publicRef);
    await FixMapFirebase.syncIssue(issue);
    notifyListeners();
    return issue;
  }

  Future<int> flushOutbox() async {
    if (_outbox.isEmpty || _offlineMode) return 0;
    final pending = List<OfflineReportDraft>.from(_outbox);
    _outbox.clear();
    await _persistOutbox();
    var sent = 0;
    for (final d in pending) {
      await submitReport(
        category: d.category,
        severity: d.severity,
        lat: d.lat,
        lng: d.lng,
        note: d.note,
        photoName: d.photoName,
      );
      sent++;
    }
    return sent;
  }

  Future<void> _persistOutbox() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'fm_outbox',
        _outbox.map((e) => jsonEncode(e.toJson())).toList(),
      );
    } catch (_) {}
  }

  void confirmIssue(String issueId) {
    final issue = _issues.firstWhere((e) => e.id == issueId);
    if (issue.confirmedByMe) return;
    issue.confirmedByMe = true;
    issue.confirmations += 1;
    _recomputeIssue(issue);
    _recordAudit('issue.confirm', 'CITIZEN', issue.publicRef);
    _api.confirmIssue(issue.id).catchError((_) {});
    notifyListeners();
  }

  void toggleFollow(String issueId) {
    final issue = _issues.firstWhere((e) => e.id == issueId);
    issue.followedByMe = !issue.followedByMe;
    notifyListeners();
  }

  void reopenIssue(String issueId, String reason) {
    final issue = _issues.firstWhere((e) => e.id == issueId);
    if (!canTransition(issue.status, IssueStatus.reopened, UserRole.citizen)) return;
    issue.status = IssueStatus.reopened;
    issue.fixedAt = null;
    _recordAudit('issue.reopen', 'CITIZEN', '${issue.publicRef}: $reason');
    _api.reopenIssue(issue.id).catchError((_) {});
    notifyListeners();
  }

  void staffTransition(String issueId, IssueStatus next, {String? crewName, double? afterLat, double? afterLng}) {
    final issue = _issues.firstWhere((e) => e.id == issueId);
    if (next == IssueStatus.fixed) {
      if (afterLat != null && afterLng != null) {
        if (!isAfterPhotoWithinRange(
          issueLat: issue.lat,
          issueLng: issue.lng,
          photoLat: afterLat,
          photoLng: afterLng,
        )) {
          throw StateError('After photo must be within 50 m of the issue location.');
        }
      }
      issue.fixedAt = DateTime.now();
      issue.hasApprovedAfter = true;
      issue.afterPhotoLabel = 'After repair · verified';
    }
    if (crewName != null) issue.assignedCrew = crewName;
    issue.status = next;
    issue.needsReview = false;
    _recordAudit('issue.transition.${next.code}', _activeRole.code, issue.publicRef);
    FixMapFirebase.syncIssue(issue);
    _api
        .transitionIssue(
          issue.id,
          status: next.code,
          assignedCrew: crewName,
          afterLat: afterLat,
          afterLng: afterLng,
        )
        .catchError((_) {});
    notifyListeners();
  }

  void updateWeights(ScoringWeights next) {
    _weights = next;
    for (final i in _issues) {
      _recomputeIssue(i);
    }
    _issues.sort((a, b) => b.score.compareTo(a.score));
    _recordAudit('admin.weights_v${next.version}', _activeRole.code, 'ScoringWeights');
    notifyListeners();
  }

  void updateCategoryRadius(IssueCategory cat, int radiusM) {
    _categoryRadii[cat] = radiusM.clamp(10, 250);
    _recordAudit('admin.radius_${cat.id}', _activeRole.code, '${radiusM}m');
    notifyListeners();
  }

  void _recomputeIssue(Issue issue) {
    final b = computePriorityScore(
      severity: issue.severity,
      confirmations: issue.confirmations,
      lat: issue.lat,
      lng: issue.lng,
      createdAt: issue.createdAt,
      places: _places,
      weights: _weights,
    );
    issue.breakdown = b;
    issue.score = b.total;
  }

  void _recordAudit(String action, String role, String targetRef) {
    _auditLogs.insert(
      0,
      AuditEntry(
        id: 'aud-${DateTime.now().microsecondsSinceEpoch}',
        action: action,
        actorRole: role,
        targetRef: targetRef,
        timestamp: DateTime.now(),
      ),
    );
    if (_auditLogs.length > 50) _auditLogs.removeLast();
  }
}
