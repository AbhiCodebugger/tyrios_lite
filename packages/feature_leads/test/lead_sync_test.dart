import 'dart:io';

import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

Lead lead(String id, String name, {int version = 1}) => Lead(
  id: id,
  name: name,
  company: 'Acme',
  phone: '9876543210',
  status: LeadStatus.newLead,
  assignedTo: 'rep1@tyrios.test',
  version: version,
  updatedAt: DateTime.utc(2026, 1, 1),
);

DioException networkError() => DioException(
  requestOptions: RequestOptions(path: '/leads'),
  type: DioExceptionType.connectionError,
);

/// An in-memory "server" that behaves like the real API: create is idempotent.
class FakeRemote implements LeadRemoteDataSource {
  final Map<String, Lead> server = {};
  bool offline = false;
  bool loseNextCreateResponse = false;
  LeadConflict? conflictOnNextUpdate;
  int createCalls = 0;

  void _check() {
    if (offline) throw networkError();
  }

  @override
  Future<LeadPage> fetchPage({required int page, String? query}) async {
    _check();
    return LeadPage(items: server.values.toList(), page: 1, hasMore: false);
  }

  @override
  Future<Lead> create(Lead lead) async {
    _check();
    createCalls++;
    final saved = server.putIfAbsent(lead.id, () => lead);
    if (loseNextCreateResponse) {
      loseNextCreateResponse = false;
      throw networkError(); // server applied it, but the client never hears back
    }
    return saved;
  }

  @override
  Future<Lead> update(Lead lead) async {
    _check();
    final conflict = conflictOnNextUpdate;
    if (conflict != null) {
      conflictOnNextUpdate = null;
      throw conflict;
    }
    final saved = lead.copyWith(version: lead.version + 1);
    server[lead.id] = saved;
    return saved;
  }
}

class FakeSession implements SessionProvider {
  @override
  Future<UserSession?> current() async =>
      const UserSession(email: 'rep1@tyrios.test', role: UserRole.rep);
}

void main() {
  late Directory dir;
  late FakeRemote remote;
  late LeadLocalDataSource local;
  late PendingOperationQueue queue;
  late LeadSyncService sync;
  late LeadRepositoryImpl repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lead_sync_test');
    Hive.init(dir.path);
    remote = FakeRemote();
    local = LeadLocalDataSource(await Hive.openBox<String>('leads'));
    queue = PendingOperationQueue(await Hive.openBox<String>('pending_ops'));
    sync = LeadSyncService(remote: remote, local: local, queue: queue);
    repository = LeadRepositoryImpl(
      remote: remote,
      local: local,
      queue: queue,
      sync: sync,
      session: FakeSession(),
    );
  });

  tearDown(() async {
    await sync.dispose();
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  test('offline create is cached and queued; sync sends it once', () async {
    remote.offline = true;
    final result = await repository.createLead(lead('1', 'Asha'));
    await sync.sync();

    expect(result.isRight(), isTrue);
    expect(local.get('1'), isNotNull); // visible immediately
    expect(queue.all().length, 1); // waiting

    remote.offline = false;
    await sync.sync();

    expect(queue.all(), isEmpty);
    expect(remote.server.keys, ['1']);
  });

  test('retry after a lost response does not create a duplicate', () async {
    remote.loseNextCreateResponse = true;

    await repository.createLead(lead('1', 'Asha'));
    await sync.sync();
    await sync.sync();

    expect(remote.createCalls, 2); // sent twice with the same id...
    expect(remote.server.length, 1); // ...but stored once
    expect(queue.all(), isEmpty);
  });

  test(
    '409: server version wins, queued edit is dropped, event emitted',
    () async {
      await local.upsert(lead('1', 'Mine v1'));
      final events = <SyncEvent>[];
      sync.events.listen(events.add);
      remote.conflictOnNextUpdate = LeadConflict(
        lead('1', 'Server', version: 3),
      );

      await repository.updateLead(lead('1', 'Mine edited'));
      await sync.sync();
      await Future<void>.delayed(Duration.zero);

      expect(local.get('1')!.name, 'Server');
      expect(local.get('1')!.version, 3);
      expect(queue.all(), isEmpty);
      expect(events.single, isA<SyncConflict>());
    },
  );
}
