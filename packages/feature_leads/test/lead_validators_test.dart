import 'package:flutter_test/flutter_test.dart';

import 'package:feature_leads/feature_leads.dart';

void main() {
  group('LeadValidators.phone', () {
    test('accepts valid Indian mobiles', () {
      expect(LeadValidators.phone('9876543210'), isNull);
      expect(LeadValidators.phone('+91 98765-43210'), isNull);
      expect(LeadValidators.phone('919876543210'), isNull);
    });

    test('rejects invalid numbers', () {
      expect(LeadValidators.phone('1234567890'), isNotNull);
      expect(LeadValidators.phone('98765'), isNotNull);
      expect(LeadValidators.phone(''), isNotNull);
      expect(LeadValidators.phone(null), isNotNull);
    });
  });

  group('LeadValidators.name', () {
    test('required and trimmed', () {
      expect(LeadValidators.name('   '), isNotNull);
      expect(LeadValidators.name('A'), isNotNull);
      expect(LeadValidators.name('Asha Rao'), isNull);
    });
  });
}
