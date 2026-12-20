import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';

import '../domain/entities/lead.dart';
import '../domain/entities/lead_page.dart';
import '../domain/entities/lead_status.dart';
import '../domain/policies/lead_permission_policy.dart';
import '../domain/repositories/lead_repository.dart';
import 'lead_local_data_source.dart';
import 'lead_remote_data_source.dart';
import 'lead_sync_service.dart';
import 'pending_op.dart';
import 'pending_operation_queue.dart';

class LeadRepositoryImpl implements LeadRepository {
  LeadRepositoryImpl({
    required this._remote,
    required this._local,
    required this._queue,
    required this._sync,
    required this._session,
    this._policy = const LeadPermissionPolicy(),
    this.pageSize = 20,
  });

  final LeadRemoteDataSource _remote;
  final LeadLocalDataSource _local;
  final PendingOperationQueue _queue;
  final LeadSyncService _sync;
  final SessionProvider _session;
  final LeadPermissionPolicy _policy;
  final int pageSize;

  // ------------------------------------------------------------------ read

  @override
  Future<Either<Failure, LeadPage>> getLeads({
    required int page,
    String? query,
  }) async {
    // Push our own changes first, so the server list already contains them.
    // Instant when the queue is empty, quick when offline.
    if (page == 1) await _sync.sync();

    final result = await apiCall(
      () => _remote.fetchPage(page: page, query: query),
    );

    return result.fold<Future<Either<Failure, LeadPage>>>(
      (failure) async => _fallbackToCache(failure, page, query),
      (remotePage) async {
        // Never overwrite a lead that has unsynced local changes.
        final pending = _queue.leadIds;
        await _local.upsertAll(
          remotePage.items.where((l) => !pending.contains(l.id)),
        );
        return Right<Failure, LeadPage>(_withPending(remotePage, query));
      },
    );
  }

  /// Show local versions of pending leads, and pending creates the server
  /// does not know yet.
  LeadPage _withPending(LeadPage page, String? query) {
    final pending = _queue.leadIds;
    if (pending.isEmpty) return page;

    final items = page.items
        .map((l) => pending.contains(l.id) ? (_local.get(l.id) ?? l) : l)
        .toList();

    if (page.page == 1) {
      final present = items.map((l) => l.id).toSet();
      final q = query?.trim().toLowerCase() ?? '';
      final extra = _queue.pendingCreateIds
          .where((id) => !present.contains(id))
          .map(_local.get)
          .whereType<Lead>()
          .where((l) => q.isEmpty || l.name.toLowerCase().contains(q));
      items.insertAll(0, extra);
    }

    return LeadPage(
      items: items,
      page: page.page,
      hasMore: page.hasMore,
      fromCache: page.fromCache,
    );
  }

  Either<Failure, LeadPage> _fallbackToCache(
    Failure failure,
    int page,
    String? query,
  ) {
    final recoverable = failure is NetworkFailure || failure is ServerFailure;
    if (!recoverable || _local.isEmpty) return Left<Failure, LeadPage>(failure);

    return Right<Failure, LeadPage>(
      _local.querypage(page: page, pageSize: pageSize, query: query),
    );
  }

  // ----------------------------------------------------------------- write

  @override
  Future<Either<Failure, Lead>> createLead(Lead lead) async {
    final denied = await _checkPermission(to: lead.status, from: null);
    if (denied != null) return Left<Failure, Lead>(denied);

    await _local.upsert(lead);
    await _queue.enqueue(PendingOpType.create, lead);
    unawaited(_sync.sync());
    return Right<Failure, Lead>(lead);
  }

  @override
  Future<Either<Failure, Lead>> updateLead(Lead lead) async {
    final previous = _local.get(lead.id);
    final denied = await _checkPermission(
      to: lead.status,
      from: previous?.status,
    );
    if (denied != null) return Left<Failure, Lead>(denied);

    final edited = lead.copyWith(updatedAt: DateTime.now().toUtc());
    await _local.upsert(edited);
    await _queue.enqueue(PendingOpType.update, edited);
    unawaited(_sync.sync());
    return Right<Failure, Lead>(edited);
  }

  /// F4 enforced in the data layer, whatever the UI shows.
  Future<Failure?> _checkPermission({
    required LeadStatus to,
    required LeadStatus? from,
  }) async {
    final session = await _session.current();
    if (session == null) return const UnauthroizedFailure();
    return _policy
        .canChangeStatus(role: session.role, statusFrom: from, statusTo: to)
        .fold<Failure?>((failure) => failure, (_) => null);
  }
}
