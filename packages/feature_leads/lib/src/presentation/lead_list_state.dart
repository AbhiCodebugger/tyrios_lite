import 'package:core_common/core_common.dart';
import 'package:equatable/equatable.dart';
import 'package:feature_leads/feature_leads.dart';

enum LeadListStatus { initial, loading, success, failure }

class LeadListState extends Equatable {
  const LeadListState({
    this.status = LeadListStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasMore = true,
    this.query = '',
    this.isLoadingMore = false,
    this.fromCache = false,
    this.isOnline = true,
    this.failure,
    this.loadMoreFailure,
  });

  final LeadListStatus status;
  final List<Lead> items;
  final int page;
  final bool hasMore;
  final String query;
  final bool isLoadingMore;
  final bool fromCache;
  final bool isOnline;
  final Failure? failure;
  final Failure? loadMoreFailure;

  LeadListState copyWith({
    LeadListStatus? status,
    List<Lead>? items,
    int? page,
    bool? hasMore,
    String? query,
    bool? isLoadingMore,
    bool? fromCache,
    bool? isOnline,
    Failure? failure,
    bool clearFailure = false,
    Failure? loadMoreFailure,
    bool clearLoadMoreFailure = false,
  }) {
    return LeadListState(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      query: query ?? this.query,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      fromCache: fromCache ?? this.fromCache,
      isOnline: isOnline ?? this.isOnline,
      failure: clearFailure ? null : (failure ?? this.failure),
      loadMoreFailure: clearLoadMoreFailure
          ? null
          : (loadMoreFailure ?? this.loadMoreFailure),
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasMore,
    query,
    isLoadingMore,
    fromCache,
    isOnline,
    failure,
    loadMoreFailure,
  ];
}
