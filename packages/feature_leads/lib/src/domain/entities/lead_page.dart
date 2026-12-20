import 'package:equatable/equatable.dart';

import 'lead.dart';

class LeadPage extends Equatable {
  final List<Lead> items;
  final int page;
  final bool hasMore;
  final bool fromCache;

  const LeadPage({
    required this.items,
    required this.page,
    required this.hasMore,
    this.fromCache = false,
  });

  @override
  List<Object?> get props => [items, page, hasMore, fromCache];
}
