import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:feature_leads/feature_leads.dart';

import 'pending_op.dart';

class LeadSyncService {
  LeadSyncService({
    required this._remote,
    required this._local,
    required this._queue,
  });

  final LeadRemoteDataSource _remote;
  final LeadLocalDataSource _local;
  final PendingOperationQueue _queue;

  final _events = StreamController<SyncEvent>.broadcast();
  Stream<SyncEvent> get events => _events.stream;

  bool _running = false;
  bool _rerun = false;
  Future<void>? _current;

  /// Safe to call from anywhere, any number of times. Only one run happens at a
  /// time. A call during a run asks for one more pass, so nothing is missed.
  Future<void> sync() {
    if (_running) {
      _rerun = true;
      return _current!;
    }
    _running = true;
    return _current = _run();
  }

  Future<void> _run() async {
    try {
      do {
        _rerun = false;
        await _drain();
      } while (_rerun);
    } finally {
      _running = false; // no await between the loop check and this line
    }
  }

  Future<void> _drain() async {
    while (true) {
      final ops = _queue.all();
      if (ops.isEmpty) return;
      final keepGoing = await _process(ops.first);
      if (!keepGoing) return;
    }
  }

  /// Returns false to stop the run (transient failure: keep order, retry later).
  Future<bool> _process(PendingOp op) async {
    try {
      final result = await apiCall(
        () => op.type == PendingOpType.create
            ? _remote.create(op.lead)
            : _remote.update(op.lead),
      );
      return await result.fold<Future<bool>>(
        (failure) => _onFailure(op, failure),
        (saved) => _onSuccess(op, saved),
      );
    } on LeadConflict catch (conflict) {
      await _onConflict(op, conflict.current);
      return true;
    }
  }

  Future<bool> _onSuccess(PendingOp op, Lead saved) async {
    await _queue.remove(op.id);
    await _queue.rebase(saved.id, saved.version);

    if (_queue.hasPendingFor(saved.id)) {
      // Newer local edits are still waiting: keep them, only adopt the version.
      final local = _local.get(saved.id) ?? saved;
      await _local.upsert(local.copyWith(version: saved.version));
    } else {
      await _local.upsert(saved);
    }
    return true;
  }

  Future<bool> _onFailure(PendingOp op, Failure failure) async {
    final permanent =
        failure is ValidationFailure ||
        failure is ForbiddenFailure ||
        failure is NotFoundFailure;
    if (!permanent) return false; // network / 5xx / session: try again later

    await _queue.removeForLead(op.lead.id);
    if (op.type == PendingOpType.create) await _local.remove(op.lead.id);
    _events.add(SyncRejected(op.lead.id, failure));
    return true;
  }

  Future<void> _onConflict(PendingOp op, Lead? current) async {
    await _queue.removeForLead(op.lead.id); // server wins: drop our edits
    if (current != null) await _local.upsert(current);
    _events.add(SyncConflict(op.lead.id));
  }

  Future<void> dispose() => _events.close();
}
