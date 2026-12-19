import 'dart:convert';

String _b64(Map<String, dynamic> map) =>
    base64Url.encode(utf8.encode(jsonEncode(map))).replaceAll('=', '');

abstract final class FakeJwt {
  static String encode({
    required String email,
    required String role,
    required DateTime expiresAt,
  }) {
    final header = _b64({'alg': 'none', 'typ': 'JWT'});
    final payload = _b64({
      'sub': email,
      'email': email,
      'role': role,
      'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
    });
    return '$header.$payload.mock-signature';
  }

  static Map<String, dynamic>? decodePayload(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final json = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }
}
