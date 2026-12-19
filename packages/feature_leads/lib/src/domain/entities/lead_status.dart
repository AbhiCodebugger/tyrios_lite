enum LeadStatus {
  newLead('new'),
  contacted('contacted'),
  qualified('qualified'),
  won('won'),
  lost('lost');

  const LeadStatus(this.apiValue);

  final String apiValue;

  bool get isMangerOnly => this == won || this == lost;

  static LeadStatus fromApi(String value) {
    return LeadStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => throw FormatException("Unknow lead status: $value"),
    );
  }
}
