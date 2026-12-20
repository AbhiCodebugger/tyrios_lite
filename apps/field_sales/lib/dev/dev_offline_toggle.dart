import 'package:material_ui/material_ui.dart';

import 'dev_network.dart';

class DevOfflineToggle extends StatelessWidget {
  const DevOfflineToggle({super.key, required this.network});

  final DevNetwork network;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: network,
      builder: (context, _) => IconButton(
        tooltip: 'Simulate offline (dev only)',
        icon: Icon(network.isOffline ? Icons.wifi_off : Icons.wifi),
        onPressed: () => network.setOffline(!network.isOffline),
      ),
    );
  }
}
