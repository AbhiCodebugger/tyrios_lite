import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:flutter/foundation.dart';
import 'package:mock_api/mock_api.dart';

class ManualConnectivityMonitor implements ConnectivityMonitor {
  bool _online = true;
  final _controller = StreamController<bool>.broadcast();

  bool get online => _online;

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get onStatusChange => _controller.stream;

  void setOnline(bool value) {
    if (value == _online) return;
    _online = value;
    _controller.add(value);
  }
}

class DevNetwork extends ChangeNotifier {
  DevNetwork(this.adapter);

  final MockApiAdapter adapter;
  final ManualConnectivityMonitor connectivity = ManualConnectivityMonitor();

  bool get isOffline => !connectivity.online;

  void setOffline(bool offline) {
    adapter.offline = offline;
    connectivity.setOnline(!offline);
    notifyListeners();
  }
}
