import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

class RateLimitExceeded implements Exception {
  RateLimitExceeded(this.retryAfterSeconds);
  final int retryAfterSeconds;
}

class _Bucket {
  _Bucket(this.tokens, this.updatedAt);
  double tokens;
  DateTime updatedAt;
}

class TokenBucketLimiter {
  final _buckets = <String, _Bucket>{};

  void consume(String key, {int capacity = 20, int windowSeconds = 600}) {
    final now = DateTime.now();
    final rate = capacity / windowSeconds;
    final b = _buckets.putIfAbsent(key, () => _Bucket(capacity.toDouble(), now));
    final elapsed = now.difference(b.updatedAt).inMilliseconds / 1000.0;
    b.tokens = (b.tokens + elapsed * rate).clamp(0.0, capacity.toDouble());
    b.updatedAt = now;
    if (b.tokens < 1.0) {
      final retry = ((1.0 - b.tokens) / rate).ceil().clamp(1, windowSeconds);
      throw RateLimitExceeded(retry);
    }
    b.tokens -= 1.0;
  }
}

/// Validates image magic bytes (JPEG, PNG, WebP). Returns mime type or null.
String? detectImageMime(Uint8List bytes) {
  if (bytes.length < 12) return null;
  if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return 'image/jpeg';
  if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

/// Strips APP1 (EXIF/GPS/XMP), APP2-APP15, and COM segments from JPEG bytes.
Uint8List stripExifFromJpeg(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return bytes;
  final out = BytesBuilder(copy: false);
  out.add([0xFF, 0xD8]);
  var i = 2;
  while (i + 1 < bytes.length) {
    if (bytes[i] != 0xFF) {
      out.add(bytes.sublist(i));
      break;
    }
    final marker = bytes[i + 1];
    // Start of Scan (0xDA) or End of Image (0xD9): copy remainder verbatim
    if (marker == 0xDA || marker == 0xD9) {
      out.add(bytes.sublist(i));
      break;
    }
    // Standalone markers (RST0..7, TEM)
    if (marker == 0x00 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
      out.add([0xFF, marker]);
      i += 2;
      continue;
    }
    if (i + 3 >= bytes.length) break;
    final segLen = (bytes[i + 2] << 8) | bytes[i + 3];
    if (segLen < 2 || i + 2 + segLen > bytes.length) {
      out.add(bytes.sublist(i));
      break;
    }
    // Strip APP1..APP15 (0xE1..0xEF) and COM (0xFE) which hold EXIF/GPS/device info
    final shouldStrip = (marker >= 0xE1 && marker <= 0xEF) || marker == 0xFE;
    if (!shouldStrip) {
      out.add(bytes.sublist(i, i + 2 + segLen));
    }
    i += 2 + segLen;
  }
  return out.toBytes();
}

class VerifiedFirebaseUser {
  const VerifiedFirebaseUser({
    required this.uid,
    this.email,
    this.name,
  });
  final String uid;
  final String? email;
  final String? name;
}

class FirebaseJwtVerifier {
  FirebaseJwtVerifier({required this.projectId});

  final String projectId;
  Map<String, ({BigInt n, BigInt e})> _jwks = {};
  DateTime _jwksExpiry = DateTime.fromMillisecondsSinceEpoch(0);

  Future<VerifiedFirebaseUser?> verify(String idToken) async {
    final parts = idToken.split('.');
    if (parts.length != 3) return null;

    try {
      final header = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[0]))))
          as Map<String, dynamic>;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
          as Map<String, dynamic>;

      if (header['alg'] != 'RS256') return null;
      final kid = header['kid'] as String?;
      if (kid == null) return null;

      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final exp = (payload['exp'] as num?)?.toInt() ?? 0;
      final aud = payload['aud'] as String?;
      final iss = payload['iss'] as String?;
      final sub = payload['sub'] as String?;

      if (exp <= nowSec) return null;
      if (aud != projectId) return null;
      if (iss != 'https://securetoken.google.com/$projectId') return null;
      if (sub == null || sub.isEmpty) return null;

      final key = await _getKey(kid);
      if (key == null) return null;

      final signedInput = utf8.encode('${parts[0]}.${parts[1]}');
      final sigBytes = base64Url.decode(base64Url.normalize(parts[2]));
      if (!_verifyRs256(signedInput, sigBytes, key.n, key.e)) return null;

      return VerifiedFirebaseUser(
        uid: sub,
        email: payload['email'] as String?,
        name: payload['name'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  Future<({BigInt n, BigInt e})?> _getKey(String kid) async {
    if (DateTime.now().isAfter(_jwksExpiry) || !_jwks.containsKey(kid)) {
      final res = await http.get(
        Uri.parse('https://www.googleapis.com/robot/v1/metadata/jwk/securetoken@system.gserviceaccount.com'),
      );
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final keys = (data['keys'] as List<dynamic>?) ?? [];
      final next = <String, ({BigInt n, BigInt e})>{};
      for (final k in keys) {
        final m = k as Map<String, dynamic>;
        final id = m['kid'] as String?;
        final nStr = m['n'] as String?;
        final eStr = m['e'] as String?;
        if (id != null && nStr != null && eStr != null) {
          next[id] = (
            n: _bytesToBigInt(base64Url.decode(base64Url.normalize(nStr))),
            e: _bytesToBigInt(base64Url.decode(base64Url.normalize(eStr))),
          );
        }
      }
      _jwks = next;
      _jwksExpiry = DateTime.now().add(const Duration(hours: 1));
    }
    return _jwks[kid];
  }
}

BigInt _bytesToBigInt(List<int> bytes) {
  var result = BigInt.zero;
  for (final b in bytes) {
    result = (result << 8) | BigInt.from(b);
  }
  return result;
}

bool _verifyRs256(List<int> message, Uint8List signature, BigInt n, BigInt e) {
  final k = (n.bitLength + 7) >> 3;
  if (signature.length != k) return false;
  final s = _bytesToBigInt(signature);
  if (s >= n) return false;
  final m = s.modPow(e, n);

  // Convert m back to k-byte block
  final em = Uint8List(k);
  var temp = m;
  for (var i = k - 1; i >= 0; i--) {
    em[i] = (temp & BigInt.from(0xff)).toInt();
    temp >>= 8;
  }

  // PKCS#1 v1.5 DigestInfo prefix for SHA-256
  const sha256Prefix = [
    0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
    0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20,
  ];
  final hash = sha256.convert(message).bytes;
  final tLen = sha256Prefix.length + hash.length;
  if (k < tLen + 11) return false;
  if (em[0] != 0x00 || em[1] != 0x01) return false;
  final psEnd = k - tLen - 1;
  for (var i = 2; i < psEnd; i++) {
    if (em[i] != 0xFF) return false;
  }
  if (em[psEnd] != 0x00) return false;
  for (var i = 0; i < sha256Prefix.length; i++) {
    if (em[psEnd + 1 + i] != sha256Prefix[i]) return false;
  }
  for (var i = 0; i < hash.length; i++) {
    if (em[psEnd + 1 + sha256Prefix.length + i] != hash[i]) return false;
  }
  return true;
}
