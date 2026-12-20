import 'dart:async';

import 'package:feature_leads/feature_leads.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:core_common/core_common.dart';

class LeadListPage extends StatefulWidget {
  const new({super.key, required this.session, this.appBarActions = const []});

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

  Future<void> _openForm({Lead? lead}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LeadFormPage(session: widget.session, lead: lead),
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
      appBar: AppBar(title: const Text('Leads'), actions: widget.appBarActions),
      body: BlocListener<LeadListBloc, LeadListState>(
        listenWhen: (prev, curr) =>
            curr.failure != null &&
            curr.failure != prev.failure &&
            curr.items.isNotEmpty,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
        },
        child: Column(
          children: [
            const _ConnectionBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onChanged: (value) => context.read<LeadListBloc>().add(
                  LeadListQueryChanged(value),
                ),
                decoration: InputDecoration(
                  hintText: 'Search by name',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: _clearSearch,
                  ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: _LeadListBody(
                scroll: _scroll,
                onRefresh: _refresh,
                onLeadSelected: (lead) => _openForm(lead: lead),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New lead',
        onPressed: _openForm,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner();

  @override
  Widget build(BuildContext context) {
    final (isOnline, fromCache) = context.select<LeadListBloc, (bool, bool)>(
      (bloc) => (bloc.state.isOnline, bloc.state.fromCache),
    );

    final message = !isOnline
        ? 'Offline · showing saved leads'
        : fromCache
        ? 'Server unavailable · showing saved leads'
        : null;

    final scheme = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              color: scheme.errorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.wifi_off,
                    size: 18,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    message,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ],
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
  });

  final ScrollController scroll;
  final Future<void> Function() onRefresh;
  final void Function(Lead) onLeadSelected;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadListBloc, LeadListState>(
      builder: (context, state) {
        final noItems = state.items.isEmpty;

        if (state.status == LeadListStatus.initial ||
            (state.status == LeadListStatus.loading && noItems)) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.status == LeadListStatus.failure && noItems) {
          return _ErrorView(
            message: state.failure?.message ?? 'Something went wrong',
            onRetry: () =>
                context.read<LeadListBloc>().add(const LeadListStarted()),
          );
        }

        if (noItems) {
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Text(
                    state.query.isEmpty
                        ? 'No leads yet'
                        : 'No leads match "${state.query}"',
                  ),
                ),
              ],
            ),
          );
        }

        final hasFooter = state.isLoadingMore || state.loadMoreFailure != null;
        return RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.builder(
            controller: scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: state.items.length + (hasFooter ? 1 : 0),
            itemBuilder: (context, index) {
              if (index < state.items.length) {
                return _LeadTile(
                  lead: state.items[index],
                  onTap: () => onLeadSelected(state.items[index]),
                );
              }
              if (state.isLoadingMore) {
                return const Padding(
                  padding: EdgeInsets.all(16),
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
            },
          ),
        );
      },
    );
  }
}

class _LeadTile extends StatelessWidget {
  const _LeadTile({required this.lead, required this.onTap});

  final Lead lead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = lead.name.trim();
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
      ),
      title: Text(lead.name),
      subtitle: Text('${lead.company}\n${lead.phone} · ${lead.assignedTo}'),
      isThreeLine: true,
      trailing: Chip(
        label: Text(_label(lead.status)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  String _label(LeadStatus status) =>
      status.apiValue[0].toUpperCase() + status.apiValue.substring(1);
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
