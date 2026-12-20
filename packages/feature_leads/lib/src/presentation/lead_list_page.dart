import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:core_ui/core_ui.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'lead_copy.dart';

class LeadListPage extends StatefulWidget {
  const LeadListPage({
    super.key,
    required this.session,
    this.appBarActions = const [],
  });

  final List<Widget> appBarActions;
  final UserSession session;

  @override
  State<LeadListPage> createState() => _LeadListPageState();
}

class _LeadListPageState extends State<LeadListPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  bool get _offline => !context.read<LeadListBloc>().state.isOnline;

  Future<void> _openCreate() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LeadFormPage(session: widget.session, offline: _offline),
      ),
    );
    if (saved == true && mounted) {
      context.read<LeadListBloc>().add(const LeadListRefreshed());
    }
  }

  Future<void> _openLead(Lead lead) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LeadAccessPage(
          session: widget.session,
          lead: lead,
          offline: _offline,
        ),
      ),
    );
    if (saved == true && mounted) {
      context.read<LeadListBloc>().add(const LeadListRefreshed());
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<LeadListBloc>().add(const LeadListNextPageRequested());
    }
  }

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<LeadListBloc>().add(LeadListRefreshed(completer: completer));
    return completer.future;
  }

  void _clearSearch() {
    _search.clear();
    context.read<LeadListBloc>().add(const LeadListQueryChanged(''));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Add Lead',
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('Add Lead'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            TyriosHeader(
              title: sessionGreeting(widget.session),
              subtitle: sessionScopeLabel(widget.session),
              trailing: widget.appBarActions,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    children: [
                      const _ConnectionBanner(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: TextField(
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          onChanged: (value) => context.read<LeadListBloc>().add(
                            LeadListQueryChanged(value),
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search by lead name',
                            prefixIcon: const Icon(Icons.search, size: 18),
                            suffixIcon: ListenableBuilder(
                              listenable: _search,
                              builder: (context, _) => _search.text.isEmpty
                                  ? const SizedBox.shrink()
                                  : IconButton(
                                      tooltip: 'Clear search',
                                      onPressed: _clearSearch,
                                      icon: const Icon(Icons.close, size: 18),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _LeadListBody(
                          scroll: _scroll,
                          onRefresh: _refresh,
                          onLeadSelected: _openLead,
                          onClearSearch: _clearSearch,
                          isManager: widget.session.role.isManger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner();

  @override
  Widget build(BuildContext context) {
    final (isOnline, fromCache, loading) = context
        .select<LeadListBloc, (bool, bool, bool)>(
          (bloc) => (
            bloc.state.isOnline,
            bloc.state.fromCache,
            bloc.state.status == LeadListStatus.loading &&
                bloc.state.items.isEmpty,
          ),
        );
    final colors = context.tyriosColors;

    final String? title;
    if (!isOnline && loading) {
      title = 'Offline — loading cached leads';
    } else if (!isOnline) {
      title = 'Offline — showing cached leads';
    } else if (fromCache) {
      title = 'Server unavailable — showing saved leads';
    } else {
      title = null;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: title == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TyriosBanner(
                icon: Icons.cloud_off_outlined,
                title: title,
                body: !isOnline && loading ? 'Reading local storage...' : null,
                background: colors.warningContainer,
                foreground: colors.onWarningContainer,
              ),
            ),
    );
  }
}

class _LeadListBody extends StatelessWidget {
  const _LeadListBody({
    required this.scroll,
    required this.onRefresh,
    required this.onLeadSelected,
    required this.onClearSearch,
    required this.isManager,
  });

  final ScrollController scroll;
  final Future<void> Function() onRefresh;
  final void Function(Lead) onLeadSelected;
  final VoidCallback onClearSearch;
  final bool isManager;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadListBloc, LeadListState>(
      builder: (context, state) {
        final noItems = state.items.isEmpty;

        if (state.status == LeadListStatus.initial ||
            (state.status == LeadListStatus.loading && noItems)) {
          return const _LoadingView();
        }

        if (state.status == LeadListStatus.failure && noItems) {
          return _ErrorView(
            message: state.failure?.message ?? 'Something went wrong',
            onRetry: () =>
                context.read<LeadListBloc>().add(const LeadListStarted()),
          );
        }

        if (noItems) {
          return _EmptyView(
            query: state.query,
            onRefresh: onRefresh,
            onClearSearch: onClearSearch,
          );
        }

        final hasFooter = state.isLoadingMore || state.loadMoreFailure != null;
        final scheme = Theme.of(context).colorScheme;
        final colors = context.tyriosColors;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Text('Leads', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${state.items.length}',
                      style: context.tyriosMono.copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: ListView.separated(
                  controller: scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: state.items.length + (hasFooter ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index >= state.items.length) {
                      if (state.isLoadingMore) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      return TextButton(
                        onPressed: () => context.read<LeadListBloc>().add(
                          const LeadListNextPageRequested(),
                        ),
                        child: const Text("Couldn't load more. Tap to retry"),
                      );
                    }
                    final lead = state.items[index];
                    final statusColors = leadStatusColors(
                      scheme,
                      lead.status,
                      successContainer: colors.successContainer,
                      onSuccessContainer: colors.onSuccessContainer,
                    );
                    return _LeadCard(
                      lead: lead,
                      showAssignee: isManager,
                      statusBackground: statusColors.background,
                      statusForeground: statusColors.foreground,
                      onTap: () => onLeadSelected(lead),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LeadCard extends StatelessWidget {
  const _LeadCard({
    required this.lead,
    required this.showAssignee,
    required this.statusBackground,
    required this.statusForeground,
    required this.onTap,
  });

  final Lead lead;
  final bool showAssignee;
  final Color statusBackground;
  final Color statusForeground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final company = showAssignee
        ? '${lead.company} · ${assignedRepLabel(lead.assignedTo)}'
        : lead.company;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lead.name, style: theme.textTheme.titleMedium),
                        Text(
                          company,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TyriosPill(
                    label: leadStatusLabel(lead.status),
                    background: statusBackground,
                    foreground: statusForeground,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formatLeadPhone(lead.phone),
                style: context.tyriosMono,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            'Loading leads',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({
    required this.query,
    required this.onRefresh,
    required this.onClearSearch,
  });

  final String query;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final searching = query.isNotEmpty;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            searching ? Icons.person_search_outlined : Icons.inbox_outlined,
            size: 40,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            searching ? 'No matching leads' : 'No leads yet',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            searching
                ? 'No cached leads match your search. Clear the filter or add a new lead offline.'
                : 'Add a lead to start your list.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (searching) ...[
            const SizedBox(height: 16),
            Center(
              child: OutlinedButton(
                onPressed: onClearSearch,
                child: const Text('Clear Search'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: scheme.error),
            const SizedBox(height: 12),
            Text('Could not refresh leads', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
