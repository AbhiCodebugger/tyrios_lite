import 'dart:convert';

import 'package:core_common/src/user_role.dart';
import 'package:core_common/src/user_session.dart';

abstract class JwtDecoder {
  static Map<String, dynamic>? payload(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final json = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static UserSession? sessionFromToken(String token) {
    final claims = payload(token);
    if (claims == null) return null;

    final rawRole = claims['role'];
    final role = UserRole.fromClaim(rawRole is String ? rawRole : null);
    final rawEmail = claims['email'] ?? claims['sub'];
    if (role == null || rawEmail is! String) return null;
    return UserSession(email: rawEmail, role: role);
  }
}
