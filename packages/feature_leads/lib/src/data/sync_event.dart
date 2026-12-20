import 'package:core_common/core_common.dart';

sealed class SyncEvent {
  const SyncEvent(this.leadId);
  final String leadId;
}

final class SyncConflict extends SyncEvent {
  const SyncConflict(super.leadId);
}

final class SyncRejected extends SyncEvent {
  const SyncRejected(super.leadId, this.failure);
  final Failure failure;
}
