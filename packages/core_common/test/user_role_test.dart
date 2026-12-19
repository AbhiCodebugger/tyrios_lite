import 'package:core_common/core_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserRole.fromClaim', () {
    test('maps know roles', () {
      expect(UserRole.fromClaim('rep'), UserRole.rep);
      expect(UserRole.fromClaim('manager'), UserRole.manager);
    });
    test('is case-insensitive and trims', () {
      expect(UserRole.fromClaim('Manager'), UserRole.manager);
    });

    test('return null or unknown or missing', () {
      expect(UserRole.fromClaim("admin"), isNull);
      expect(UserRole.fromClaim(null), isNull);
    });
  });
}
