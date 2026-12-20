import 'dart:async';

import 'package:core_common/core_common.dart';

/// Runs a sync once at start and every time the network comes back.
class SyncTrigger {
  SyncTrigger({required this._connectivity, required this._sync});

  final ConnectivityMonitor _connectivity;
  final Future<void> Function() _sync;
  StreamSubscription<bool>? _subscription;

  void start() {
    _subscription ??= _connectivity.onStatusChange.listen((online) {
      if (online) unawaited(_sync());
    });
    unawaited(_sync()); // app start: send anything left from the last session
  }

  Future<void> dispose() async => _subscription?.cancel();
}
