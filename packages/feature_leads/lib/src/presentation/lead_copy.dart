import 'package:core_common/core_common.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/entities/lead_status.dart';
import '../domain/validators/lead_validators.dart';

String leadStatusLabel(LeadStatus status) {
  final value = status.apiValue;
  return value[0].toUpperCase() + value.substring(1);
}

String formatLeadPhone(String phone) {
  final digits = LeadValidators.normalizePhone(phone);
  if (digits.length != 10) return phone;
  return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
}

String sessionGreeting(UserSession session) {
  if (session.role.isManger) return 'Hi, Sales Manager';
  final name = _readableName(session.email);
  return 'Hi, ${name.isEmpty ? session.email : name}';
}

String sessionScopeLabel(UserSession session) =>
    session.role.isManger ? 'All Team Leads' : 'Sales Rep · My Leads';

String rolePillLabel(UserSession session) =>
    session.role.isManger ? 'Sales Manager' : 'Sales Rep';

String assignedRepLabel(String assignedTo) {
  final name = _readableName(assignedTo);
  return name.isEmpty ? assignedTo : name;
}

({Color background, Color foreground}) leadStatusColors(
  ColorScheme scheme,
  LeadStatus status, {
  required Color successContainer,
  required Color onSuccessContainer,
}) {
  return switch (status) {
    LeadStatus.won => (
      background: successContainer,
      foreground: onSuccessContainer,
    ),
    LeadStatus.lost => (
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
    ),
    LeadStatus.qualified => (
      background: scheme.secondaryContainer,
      foreground: scheme.onSecondaryContainer,
    ),
    LeadStatus.newLead || LeadStatus.contacted => (
      background: scheme.surfaceContainer,
      foreground: scheme.onSurfaceVariant,
    ),
  };
}

String _readableName(String value) {
  final local = value.split('@').first;
  return local
      .split(RegExp(r'[._]+'))
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}
