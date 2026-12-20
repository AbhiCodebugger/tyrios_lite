import '../domain/entities/lead.dart';
import '../domain/entities/lead_status.dart';

Lead leadFromJson(Map<String, dynamic> json) => Lead(
  id: json['id'] as String,
  name: json['name'] as String,
  company: json['company'] as String,
  phone: json['phone'] as String,
  status: LeadStatus.fromApi(json['status'] as String),
  assignedTo: json['assignedTo'] as String,
  version: json['version'] as int,
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> leadToJson(Lead lead) => {
  'id': lead.id,
  'name': lead.name,
  'company': lead.company,
  'phone': lead.phone,
  'status': lead.status.apiValue,
  'assignedTo': lead.assignedTo,
  'version': lead.version,
  'updatedAt': lead.updatedAt.toUtc().toIso8601String(),
};
