import 'dart:async';

import 'package:core_common/core_common.dart';

class SyncTrigger {
  SyncTrigger({required this._connectivity, required this._sync});

  final ConnectivityMonitor _connectivity;
  final Future<void> Function() _sync;
  StreamSubscription<bool>? _subscription;

  void start() {
    _subscription ??= _connectivity.onStatusChange.listen((online) {
      if (online) unawaited(_sync());
    });
    unawaited(_sync());
  }

  Future<void> dispose() async => _subscription?.cancel();
}
