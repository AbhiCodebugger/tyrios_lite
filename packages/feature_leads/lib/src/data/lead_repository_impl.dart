import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:feature_leads/feature_leads.dart';

class LeadRepositoryImpl implements LeadRepository {
  final LeadRemoteDataSource _remote;
  final LeadLocalDataSource _local;
  final SessionProvider _session;
  final LeadPermissionPolicy _policy;
  final int pageSize;

  LeadRepositoryImpl({
    required this._remote,
    required this._local,
    required this._session,
    this._policy = const LeadPermissionPolicy(),
    this.pageSize = 20,
  });

  @override
  Future<Either<Failure, Lead>> createLead(Lead lead) async {
    final denied = await _checkPermission(to: lead.status, from: null);
    if (denied != null) return Left<Failure, Lead>(denied);
    return _saveRemote(() => _remote.create(lead));
  }

  @override
  Future<Either<Failure, LeadPage>> getLeads({
    required int page,
    String? query,
  }) async {
    final result = await apiCall(
      () => _remote.fetchPage(page: page, query: query),
    );
    return result.fold<Future<Either<Failure, LeadPage>>>(
      (failure) async => _fallBackToCache(failure, page, query),
      (remotePage) async {
        await _local.upsertAll(remotePage.items);
        return Right<Failure, LeadPage>(remotePage);
      },
    );
  }

  Either<Failure, LeadPage> _fallBackToCache(
    Failure failure,
    int page,
    String? query,
  ) {
    final recoverable = failure is NetworkFailure || failure is ServerFailure;
    if (!recoverable || _local.isEmpty) return Left<Failure, LeadPage>(failure);

    return Right<Failure, LeadPage>(
      _local.querypage(page: page, pageSize: pageSize),
    );
  }

  @override
  Future<Either<Failure, Lead>> updateLead(Lead lead) async {
    final prev = _local.get(lead.id);
    final denied = await _checkPermission(to: lead.status, from: prev?.status);
    if (denied != null) return Left<Failure, Lead>(denied);
    return _saveRemote(() => _remote.update(lead));
  }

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

  Future<Either<Failure, Lead>> _saveRemote(
    Future<Lead> Function() call,
  ) async {
    final result = await apiCall(call);
    return result.fold<Future<Either<Failure, Lead>>>(
      (failure) async => Left<Failure, Lead>(failure),
      (saved) async {
        await _local.upsert(saved);
        return Right<Failure, Lead>(saved);
      },
    );
  }
}
