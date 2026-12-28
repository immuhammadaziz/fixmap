import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'firebase_service.dart';

class FixMapApiClient {
  FixMapApiClient({String? baseUrl})
      : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'FIXMAP_API_URL',
              defaultValue: kIsWeb ? '' : 'http://localhost:8080',
            );

  final String baseUrl;

  Future<Map<String, String>> _authHeaders() async {
    final headers = <String, String>{'content-type': 'application/json'};
    final user = FixMapFirebase.currentUser;
    if (user != null) {
      final token = await user.getIdToken();
      if (token != null && token.isNotEmpty) {
        headers['authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<List<Map<String, dynamic>>?> fetchIssues() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/v1/issues'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final items = (data['items'] as List?) ?? [];
      return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return null;
    }
  }

  Future<({String photoId, String photoUrl, String? aiCategory, int? aiSeverity})?> uploadPhoto(
    Uint8List bytes, {
    String? note,
  }) async {
    final user = FixMapFirebase.currentUser;
    final token = user != null ? await user.getIdToken() : null;
    if (token == null) return null;

    final query = note != null && note.isNotEmpty ? '?note=${Uri.encodeQueryComponent(note)}' : '';
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/v1/photos/upload$query'),
          headers: {
            'authorization': 'Bearer $token',
            'content-type': 'application/octet-stream',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 201) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final ai = data['ai'] as Map<String, dynamic>?;
    return (
      photoId: data['photoId'] as String,
      photoUrl: '$baseUrl${data['photoUrl']}',
      aiCategory: ai?['category'] as String?,
      aiSeverity: (ai?['severity'] as num?)?.toInt(),
    );
  }

  Future<Map<String, dynamic>?> createIssue({
    required String categoryId,
    required int severity,
    required double lat,
    required double lng,
    required String note,
    String? photoId,
  }) async {
    final headers = await _authHeaders();
    if (!headers.containsKey('authorization')) return null;

    final res = await http
        .post(
          Uri.parse('$baseUrl/api/v1/issues'),
          headers: headers,
          body: jsonEncode({
            'categoryId': categoryId,
            'severity': severity,
            'lat': lat,
            'lng': lng,
            'note': note,
            'photoId': ?photoId,
          }),
        )
        .timeout(const Duration(seconds: 6));

    if (res.statusCode != 201) {
      final err = jsonDecode(res.body)['error']?['message'] as String?;
      throw StateError(err ?? 'Failed to submit report');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return Map<String, dynamic>.from(data['issue'] as Map);
  }

  Future<void> confirmIssue(String id) async {
    final headers = await _authHeaders();
    if (!headers.containsKey('authorization')) return;
    await http
        .post(Uri.parse('$baseUrl/api/v1/issues/$id/confirm'), headers: headers)
        .timeout(const Duration(seconds: 5));
  }

  Future<void> reopenIssue(String id) async {
    final headers = await _authHeaders();
    if (!headers.containsKey('authorization')) return;
    await http
        .post(Uri.parse('$baseUrl/api/v1/issues/$id/reopen'), headers: headers)
        .timeout(const Duration(seconds: 5));
  }

  Future<void> transitionIssue(
    String id, {
    required String status,
    String? assignedCrew,
    double? afterLat,
    double? afterLng,
  }) async {
    final headers = await _authHeaders();
    if (!headers.containsKey('authorization')) return;
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/v1/issues/$id/transition'),
          headers: headers,
          body: jsonEncode({
            'status': status,
            'assignedCrew': ?assignedCrew,
            'afterLat': ?afterLat,
            'afterLng': ?afterLng,
          }),
        )
        .timeout(const Duration(seconds: 5));
    if (res.statusCode >= 400) {
      final err = jsonDecode(res.body)['error']?['message'] as String?;
      throw StateError(err ?? 'Transition failed');
    }
  }
}
