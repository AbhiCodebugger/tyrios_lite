import 'package:core_common/core_common.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/entities/lead.dart';
import '../domain/entities/lead_status.dart';
import '../domain/repositories/lead_repository.dart';
import 'lead_copy.dart';
import 'lead_form_cubit.dart';
import 'lead_form_page.dart';
import 'lead_form_state.dart';

class LeadAccessPage extends StatelessWidget {
  const LeadAccessPage({
    super.key,
    required this.session,
    required this.lead,
    this.offline = false,
  });

  final UserSession session;
  final Lead lead;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LeadFormCubit(
        repository: context.read<LeadRepository>(),
        session: session,
        initial: lead,
      ),
      child: _LeadAccessView(session: session, lead: lead, offline: offline),
    );
  }
}

class _LeadAccessView extends StatelessWidget {
  const _LeadAccessView({
    required this.session,
    required this.lead,
    required this.offline,
  });

  final UserSession session;
  final Lead lead;
  final bool offline;

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LeadFormPage(session: session, lead: lead, offline: offline),
      ),
    );
    if (saved == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  void _closeAs(BuildContext context, LeadStatus status) {
    context.read<LeadFormCubit>().submit(
      name: lead.name,
      company: lead.company,
      phone: lead.phone,
      status: status,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.tyriosColors;
    final isManager = session.role.isManger;
    final statusColors = leadStatusColors(
      scheme,
      lead.status,
      successContainer: colors.successContainer,
      onSuccessContainer: colors.onSuccessContainer,
    );

    return BlocConsumer<LeadFormCubit, LeadFormState>(
      listener: (context, state) {
        if (state.status == LeadFormStatus.saved) {
          Navigator.of(context).pop(true);
        } else if (state.status == LeadFormStatus.failure &&
            state.failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final busy = state.status == LeadFormStatus.submitting;
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                TyriosHeader(
                  leading: TyriosIconButton(
                    tooltip: 'Back to lead list',
                    icon: Icons.arrow_back,
                    onPressed: busy ? null : () => Navigator.of(context).pop(),
                  ),
                  title: 'Lead Access',
                  trailing: [
                    TyriosPill(
                      label: rolePillLabel(session),
                      background: isManager
                          ? scheme.primary.withValues(alpha: 0.1)
                          : scheme.surfaceContainer,
                      foreground: isManager
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _SummaryCard(
                            lead: lead,
                            background: statusColors.background,
                            foreground: statusColors.foreground,
                          ),
                          const SizedBox(height: 16),
                          if (isManager)
                            TyriosBanner(
                              icon: Icons.verified_user_outlined,
                              title: 'Sales Manager access',
                              body: 'You can view all team leads and close this lead as Won or Lost.',
                              background: colors.successContainer,
                              foreground: colors.onSuccessContainer,
                            )
                          else
                            TyriosBanner(
                              icon: Icons.lock_outline,
                              title: 'Sales Rep access',
                              body: 'Only a Sales Manager can mark a lead as Won or Lost. You can still view and edit your own leads.',
                              background: scheme.surfaceContainerLow,
                              foreground: scheme.onSurface,
                              iconColor: scheme.primary,
                            ),
                          const SizedBox(height: 16),
                          _OutcomeCard(
                            isManager: isManager,
                            busy: busy,
                            onWon: () => _closeAs(context, LeadStatus.won),
                            onLost: () => _closeAs(context, LeadStatus.lost),
                            onEdit: () => _edit(context),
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
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.lead,
    required this.background,
    required this.foreground,
  });

  final Lead lead;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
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
                    Text(lead.name, style: theme.textTheme.headlineSmall),
                    Text(
                      lead.company,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TyriosPill(
                label: leadStatusLabel(lead.status),
                background: background,
                foreground: foreground,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Meta(
                  label: 'Mobile',
                  value: formatLeadPhone(lead.phone),
                  mono: true,
                ),
              ),
              Expanded(
                child: _Meta(
                  label: 'Assigned Rep',
                  value: assignedRepLabel(lead.assignedTo),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.label, required this.value, this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: mono
              ? context.tyriosMono.copyWith(color: scheme.onSurface)
              : theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _OutcomeCard extends StatelessWidget {
  const _OutcomeCard({
    required this.isManager,
    required this.busy,
    required this.onWon,
    required this.onLost,
    required this.onEdit,
  });

  final bool isManager;
  final bool busy;
  final VoidCallback onWon;
  final VoidCallback onLost;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.tyriosColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Final Outcome',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (!isManager)
                Text(
                  'Locked for Rep',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          if (isManager) ...[
            const SizedBox(height: 4),
            Text(
              'Select the closing status for this lead. Changes works offline and sync automatically.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            _OutcomeTile(
              icon: Icons.check_circle_outline,
              iconBackground: colors.successContainer,
              iconColor: colors.onSuccessContainer,
              title: 'Mark as Won',
              subtitle: 'Deal closed successfully',
              onPressed: busy ? null : onWon,
            ),
            const SizedBox(height: 8),
            _OutcomeTile(
              icon: Icons.cancel_outlined,
              iconBackground: scheme.errorContainer,
              iconColor: scheme.onErrorContainer,
              title: 'Mark as Lost',
              subtitle: 'Opportunity did not convert',
              onPressed: busy ? null : onLost,
            ),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: null,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.success,
                      disabledBackgroundColor: colors.success.withValues(
                        alpha: 0.45,
                      ),
                      disabledForegroundColor: colors.onSuccess.withValues(
                        alpha: 0.8,
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Mark Won'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: null,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.errorContainer,
                      foregroundColor: scheme.onErrorContainer,
                      disabledBackgroundColor: scheme.errorContainer.withValues(
                        alpha: 0.45,
                      ),
                      disabledForegroundColor: scheme.onErrorContainer
                          .withValues(alpha: 0.8),
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Mark Lost'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : onEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Lead Details'),
          ),
          if (busy) ...[
            const SizedBox(height: 12),
            const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OutcomeTile extends StatelessWidget {
  const _OutcomeTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
