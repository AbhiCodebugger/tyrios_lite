import 'package:core_common/core_common.dart';

sealed class SyncEvent {
  const SyncEvent(this.leadId);
  final String leadId;
}

/// The server had a newer version. We kept the server's and dropped our edit.
final class SyncConflict extends SyncEvent {
  const SyncConflict(super.leadId);
}

/// The server permanently refused the change (422, 403, 404).
final class SyncRejected extends SyncEvent {
  const SyncRejected(super.leadId, this.failure);
  final Failure failure;
}
