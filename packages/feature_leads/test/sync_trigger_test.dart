import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeConnectivity implements ConnectivityMonitor {
  final controller = StreamController<bool>.broadcast();
  @override
  Future<bool> get isOnline async => true;
  @override
  Stream<bool> get onStatusChange => controller.stream;
}

void main() {
  test(
    'syncs at start and when the network comes back, not when it drops',
    () async {
      final connectivity = FakeConnectivity();
      var syncCalls = 0;
      final trigger = SyncTrigger(
        connectivity: connectivity,
        sync: () async => syncCalls++,
      )..start();

      expect(syncCalls, 1); // app start

      connectivity.controller.add(false);
      await Future<void>.delayed(Duration.zero);
      expect(syncCalls, 1); // going offline does nothing

      connectivity.controller.add(true);
      await Future<void>.delayed(Duration.zero);
      expect(syncCalls, 2); // back online

      await trigger.dispose();
      await connectivity.controller.close();
    },
  );
}
