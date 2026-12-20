import 'package:equatable/equatable.dart';

import '../domain/entities/lead.dart';
import 'lead_json.dart';

enum PendingOpType { create, update }

class PendingOp extends Equatable {
  const PendingOp({required this.id, required this.type, required this.lead});

  /// Sortable: timestamp + counter. It is also the Hive key.
  final String id;
  final PendingOpType type;
  final Lead lead; // full lead; for updates, lead.version is the base version

  PendingOp withLead(Lead lead) => PendingOp(id: id, type: type, lead: lead);

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'lead': leadToJson(lead),
  };

  factory PendingOp.fromJson(Map<String, dynamic> json) => PendingOp(
    id: json['id'] as String,
    type: PendingOpType.values.byName(json['type'] as String),
    lead: leadFromJson(json['lead'] as Map<String, dynamic>),
  );

  @override
  List<Object?> get props => [id, type, lead];
}
