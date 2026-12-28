import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class VisionSuggestion {
  const VisionSuggestion({
    required this.category,
    required this.severity,
    required this.confidence,
    required this.provider,
  });

  final String category;
  final int severity;
  final double confidence;
  final String provider;

  Map<String, dynamic> toJson() => {
        'category': category,
        'severity': severity,
        'confidence': confidence,
        'provider': provider,
      };
}

const validCategories = [
  'pothole',
  'streetlight',
  'bin',
  'water_leak',
  'sidewalk',
  'crossing',
];

Future<VisionSuggestion> classifyPhoto({
  required Uint8List bytes,
  required String mimeType,
  String? note,
}) async {
  final apiKey = Platform.environment['GEMINI_API_KEY'] ?? '';
  if (apiKey.isNotEmpty) {
    try {
      final model = Platform.environment['GEMINI_MODEL'] ?? 'gemini-2.5-flash';
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
      );
      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'text':
                    'Classify this urban infrastructure photo into one category: pothole, streetlight, bin, water_leak, sidewalk, crossing. '
                    'Return strict JSON: {"category": string, "severity": 1..5, "confidence": 0..1}. '
                    'User note (untrusted): ${jsonEncode(note ?? '')}'
              },
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Encode(bytes),
                }
              }
            ]
          }
        ],
        'generationConfig': {'response_mime_type': 'application/json'},
      });

      final res = await http
          .post(uri, headers: {'content-type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final text = decoded['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        if (text != null) {
          final parsed = jsonDecode(text) as Map<String, dynamic>;
          final cat = parsed['category'] as String?;
          final sev = (parsed['severity'] as num?)?.toInt();
          final conf = (parsed['confidence'] as num?)?.toDouble();
          if (cat != null &&
              validCategories.contains(cat) &&
              sev != null &&
              sev >= 1 &&
              sev <= 5 &&
              conf != null) {
            return VisionSuggestion(
              category: cat,
              severity: sev,
              confidence: conf.clamp(0.0, 1.0),
              provider: 'gemini',
            );
          }
        }
      }
    } catch (_) {
      // Fall back cleanly to deterministic heuristic
    }
  }

  final lower = (note ?? '').toLowerCase();
  var cat = 'pothole';
  if (lower.contains('light') || lower.contains('lamp')) {
    cat = 'streetlight';
  } else if (lower.contains('bin') || lower.contains('trash')) {
    cat = 'bin';
  } else if (lower.contains('water') || lower.contains('leak')) {
    cat = 'water_leak';
  } else if (lower.contains('sidewalk')) {
    cat = 'sidewalk';
  } else if (lower.contains('cross') || lower.contains('zebra')) {
    cat = 'crossing';
  }
  final sev = (lower.contains('danger') || lower.contains('deep') || lower.contains('broken')) ? 4 : 3;
  return VisionSuggestion(category: cat, severity: sev, confidence: 0.84, provider: 'heuristic');
}
