abstract final class LeadValidators {
  static final RegExp _indianMobilePattern = RegExp(r'^[6-9]\d{9}$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Name is required';
    if (v.length < 3) return 'Name is too short';
    if (v.length > 80) return 'Name is too long';
    return null;
  }

  static String? company(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Company is required';
    if (v.length > 80) return 'Company is too long';
    return null;
  }

  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    if (digits.startsWith('+91')) {
      digits = digits.substring(3);
    } else if (digits.startsWith('91') && digits.length == 12) {
      digits = digits.substring(2);
    }
    return digits;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Phone is required';
    if (!_indianMobilePattern.hasMatch(normalizePhone(v))) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }
}
