import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = LeadPermissionPolicy();

  test('rep cannot set won or lost', () {
    for (final target in [LeadStatus.won, LeadStatus.lost]) {
      final result = policy.canChangeStatus(
        role: UserRole.rep,
        statusFrom: LeadStatus.qualified,
        statusTo: target,
      );
      expect(result.isLeft(), isTrue);
    }
  });

  test('rep can set non-final statuses', () {
    final result = policy.canChangeStatus(
      role: UserRole.rep,
      statusFrom: LeadStatus.newLead,
      statusTo: LeadStatus.qualified,
    );
    expect(result.isRight(), isTrue);
  });

  test('manager can set won and lost', () {
    final result = policy.canChangeStatus(
      role: UserRole.manager,
      statusFrom: LeadStatus.qualified,
      statusTo: LeadStatus.won,
    );
    expect(result.isRight(), isTrue);
  });

  test('rep editing a won lead without changing status is allowed', () {
    final result = policy.canChangeStatus(
      role: UserRole.rep,
      statusFrom: LeadStatus.won,
      statusTo: LeadStatus.won,
    );
    expect(result.isRight(), isTrue);
  });
}
