import 'package:equatable/equatable.dart';
import 'package:feature_leads/feature_leads.dart';

class Lead extends Equatable {
  const Lead({
    required this.id,
    required this.name,
    required this.company,
    required this.phone,
    required this.status,
    required this.assignedTo,
    required this.version,
    required this.updatedAt,
  });

  final String id; // client-generated UUID
  final String name;
  final String company;
  final String phone;
  final LeadStatus status;
  final String assignedTo;
  final int version;
  final DateTime updatedAt;

  Lead copyWith({
    String? id,
    String? name,
    String? company,
    String? phone,
    LeadStatus? status,
    String? assignedTo,
    int? version,
    DateTime? updatedAt,
  }) => Lead(
    id: id ?? this.id,
    name: name ?? this.name,
    company: company ?? this.company,
    phone: phone ?? this.phone,
    status: status ?? this.status,
    assignedTo: assignedTo ?? this.assignedTo,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    company,
    phone,
    status,
    assignedTo,
    version,
    updatedAt,
  ];
}
