import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../domain/entities/lead.dart';
import 'pending_op.dart';

class PendingOperationQueue {
  PendingOperationQueue(this._box);

  final Box<String> _box;
  int _counter = 0;

  /// Oldest first.
  List<PendingOp> all() {
    final ops =
        _box.values
            .map(
              (raw) =>
                  PendingOp.fromJson(jsonDecode(raw) as Map<String, dynamic>),
            )
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    return ops;
  }

  Set<String> get leadIds => all().map((o) => o.lead.id).toSet();

  Set<String> get pendingCreateIds => all()
      .where((o) => o.type == PendingOpType.create)
      .map((o) => o.lead.id)
      .toSet();

  bool hasPendingFor(String leadId) => all().any((o) => o.lead.id == leadId);

  Future<void> enqueue(PendingOpType type, Lead lead) {
    final stamp = DateTime.now().microsecondsSinceEpoch.toString().padLeft(
      16,
      '0',
    );
    final id = '$stamp-${(_counter++).toString().padLeft(4, '0')}';
    return _put(PendingOp(id: id, type: type, lead: lead));
  }

  Future<void> remove(String id) => _box.delete(id);

  Future<void> removeForLead(String leadId) =>
      _box.deleteAll(all().where((o) => o.lead.id == leadId).map((o) => o.id));

  /// After a success the server has a newer version: update the queued edits.
  Future<void> rebase(String leadId, int version) async {
    for (final op in all().where((o) => o.lead.id == leadId)) {
      await _put(op.withLead(op.lead.copyWith(version: version)));
    }
  }

  Future<void> _put(PendingOp op) => _box.put(op.id, jsonEncode(op.toJson()));
}
