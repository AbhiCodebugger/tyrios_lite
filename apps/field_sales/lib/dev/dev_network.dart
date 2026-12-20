import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:flutter/foundation.dart';
import 'package:mock_api/mock_api.dart';

/// Dev-only. Combines the real connectivity with a manual "simulate offline"
/// switch, and makes the in-app mock server behave the same way. It is also
/// the ConnectivityMonitor the app gives to the lead list.
class DevNetwork extends ChangeNotifier implements ConnectivityMonitor {
  DevNetwork({required this.adapter, required ConnectivityMonitor real}) {
    _realSub = real.onStatusChange.listen((online) {
      _realOnline = online;
      _recompute();
    });
    unawaited(
      real.isOnline.then((online) {
        _realOnline = online;
        _recompute();
      }),
    );
  }

  final MockApiAdapter adapter;
  late final StreamSubscription<bool> _realSub;
  final _controller = StreamController<bool>.broadcast();

  bool _realOnline = true;
  bool _forcedOffline = false;
  bool _online = true;

  bool get forcedOffline => _forcedOffline;

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get onStatusChange => _controller.stream;

  void setForcedOffline(bool value) {
    _forcedOffline = value;
    _recompute();
  }

  void _recompute() {
    final next = _realOnline && !_forcedOffline;
    adapter.offline = !next;
    if (next != _online) {
      _online = next;
      _controller.add(next);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _realSub.cancel();
    _controller.close();
    super.dispose();
  }
}
