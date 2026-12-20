import 'dart:convert';

import 'package:core_common/core_common.dart';
import 'package:core_common/src/jwt_decoder.dart';
import 'package:core_common/src/user_session.dart';
import 'package:flutter_test/flutter_test.dart';

String _token(Map<String, dynamic> payload) {
  String b64(Object obj) =>
      base64Url.encode(utf8.encode(jsonEncode(obj))).replaceAll('=', '');
  return '${b64({'alg': 'none'})}.${b64(payload)}.sig';
}

void main() {
  test('reads email and role claim', () {
    final session = JwtDecoder.sessionFromToken(
      _token({'email': 'manager@tyrios.test', 'role': 'manager'}),
    );
    expect(
      session,
      const UserSession(email: 'manager@tyrios.test', role: UserRole.manager),
    );
  });
  test('returns null for unknown role, wrong or missing email', () {
    expect(
      JwtDecoder.sessionFromToken(_token({'email': 'abc@c', 'role': 'abc'})),
      isNull,
    );
    expect(
      JwtDecoder.sessionFromToken(_token({'email': 'abc@c', 'role': 'abc'})),
      isNull,
    );
    expect(JwtDecoder.sessionFromToken(_token({'email': 'abc@c'})), isNull);
  });
}
