import 'dart:async';

sealed class LeadListEvent {
  const LeadListEvent();
}

final class LeadListStarted extends LeadListEvent {
  const LeadListStarted();
}

final class LeadListRefreshed extends LeadListEvent {
  const LeadListRefreshed({this.completer});

  final Completer<void>? completer;
}

final class LeadListQueryChanged extends LeadListEvent {
  const LeadListQueryChanged(this.query);

  final String query;
}

final class LeadListNextPageRequested extends LeadListEvent {
  const LeadListNextPageRequested();
}

final class LeadListConnectivityChanged extends LeadListEvent {
  const LeadListConnectivityChanged(this.isOnline);
  final bool isOnline;
}
