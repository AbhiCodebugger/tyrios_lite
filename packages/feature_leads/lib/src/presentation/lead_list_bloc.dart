import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:core_common/core_common.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

class LeadListBloc extends Bloc<LeadListEvent, LeadListState> {
  LeadListBloc({
    required this._repository,
    required this._connectivity,
    Duration searchDebounce = const Duration(milliseconds: 400),
  }) : super(const LeadListState()) {
    on<LeadListStarted>(_onStarted, transformer: restartable());
    on<LeadListRefreshed>(_onRefreshed, transformer: restartable());
    on<LeadListNextPageRequested>(_onNextPage, transformer: droppable());
    on<LeadListQueryChanged>(
      _onQueryChanged,
      transformer: (events, mapper) =>
          events.debounce(searchDebounce).switchMap(mapper),
    );
    on<LeadListConnectivityChanged>(_onConnectivityChanged);

    _connectivitySubscription = _connectivity.onStatusChange.listen(
      (online) => add(LeadListConnectivityChanged(online)),
    );
  }

  final LeadRepository _repository;
  final ConnectivityMonitor _connectivity;
  late final StreamSubscription<bool> _connectivitySubscription;

  Future<void> _onStarted(
    LeadListStarted event,
    Emitter<LeadListState> emit,
  ) async {
    final online = await _connectivity.isOnline;
    emit(
      state.copyWith(
        isOnline: online,
        status: state.items.isEmpty ? LeadListStatus.loading : state.status,
      ),
    );
    await _loadFirstPage(emit);
  }

  Future<void> _onRefreshed(
    LeadListRefreshed event,
    Emitter<LeadListState> emit,
  ) async {
    try {
      await _loadFirstPage(emit);
    } finally {
      event.completer?.complete();
    }
  }

  Future<void> _onQueryChanged(
    LeadListQueryChanged event,
    Emitter<LeadListState> emit,
  ) async {
    final query = event.query.trim();
    if (query == state.query) return;

    emit(
      state.copyWith(
        query: query,
        status: LeadListStatus.loading,
        items: [],
        page: 0,
        hasMore: false,
        isLoadingMore: false,
        clearFailure: true,
        clearLoadMoreFailure: true,
      ),
    );
    await _loadFirstPage(emit);
  }

  Future<void> _onNextPage(
    LeadListNextPageRequested event,
    Emitter<LeadListState> emit,
  ) async {
    if (state.status != LeadListStatus.success ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }
    final query = state.query;
    emit(state.copyWith(isLoadingMore: true, clearLoadMoreFailure: true));
    final result = await _repository.getLeads(
      page: state.page + 1,
      query: query,
    );
    if (query != state.query) return;

    result.fold(
      (failure) =>
          emit(state.copyWith(isLoadingMore: false, loadMoreFailure: failure)),
      (page) => emit(
        state.copyWith(
          isLoadingMore: false,
          items: {
            for (final lead in [...state.items, ...page.items]) lead.id: lead,
          }.values.toList(),
          page: page.page,
          hasMore: page.hasMore,
          fromCache: page.fromCache,
        ),
      ),
    );
  }

  void _onConnectivityChanged(
    LeadListConnectivityChanged event,
    Emitter<LeadListState> emit,
  ) {
    final wasOnline = state.isOnline;
    emit(state.copyWith(isOnline: event.isOnline));
    // The network came back: refresh automatically.
    if (event.isOnline && !wasOnline) add(const LeadListRefreshed());
  }

  Future<void> _loadFirstPage(Emitter<LeadListState> emit) async {
    final query = state.query;
    emit(state.copyWith(clearFailure: true));
    final result = await _repository.getLeads(page: 1, query: query);

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: state.items.isEmpty
              ? LeadListStatus.failure
              : LeadListStatus.success,
          failure: failure,
          isLoadingMore: false,
        ),
      ),
      (page) => emit(
        state.copyWith(
          status: LeadListStatus.success,
          items: page.items,
          page: page.page,
          hasMore: page.hasMore,
          fromCache: page.fromCache,
          isLoadingMore: false,
          clearFailure: true,
          clearLoadMoreFailure: true,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _connectivitySubscription.cancel();
    return super.close();
  }
}
