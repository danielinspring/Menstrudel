import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:menstrudel/controllers/plan_ui_controller.dart';
import 'package:menstrudel/l10n/app_localizations.dart';
import 'package:menstrudel/models/plans/plan.dart';
import 'package:menstrudel/models/plans/plan_anchor_enum.dart';
import 'package:menstrudel/models/plans/plan_recurrence_enum.dart';
import 'package:menstrudel/services/period_service.dart';
import 'package:menstrudel/services/plan_service.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cycle-relative reminders depend on the latest predictions; refresh them
    // whenever the screen is (re)opened.
    final l10n = AppLocalizations.of(context)!;
    context.read<PlanService>().rescheduleAllReminders(l10n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final planService = context.watch<PlanService>();
    // Rebuild when predictions change so cycle-relative dates stay current.
    context.watch<PeriodService>();

    if (planService.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final upcoming = planService.upcomingPlans;

    if (upcoming.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_note_outlined, size: 64, color: colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                l10n.plansScreen_empty,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: upcoming.length,
      itemBuilder: (context, index) {
        final entry = upcoming[index];
        return _buildPlanCard(context, l10n, colorScheme, entry.key, entry.value);
      },
    );
  }

  Widget _buildPlanCard(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
    Plan plan,
    DateTime resolvedDate,
  ) {
    final subtitleParts = <String>[
      DateFormat('EEE, dd MMM yyyy').format(resolvedDate),
    ];
    if (plan.anchor == PlanAnchor.cycleRelative) {
      subtitleParts.add(l10n.plan_anchorCycle);
    }
    if (plan.recurrence != PlanRecurrence.none) {
      subtitleParts.add(plan.recurrence.getDisplayName(l10n));
    }

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(
          plan.anchor == PlanAnchor.cycleRelative ? Icons.autorenew : Icons.event,
          color: colorScheme.primary,
        ),
        title: Text(
          plan.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [subtitleParts.join(' · '), if (plan.note != null) plan.note!]
              .join('\n'),
        ),
        isThreeLine: plan.note != null,
        trailing: plan.reminderEnabled
            ? Icon(Icons.notifications_active_outlined, color: colorScheme.primary)
            : null,
        onTap: () => context
            .read<PlanUIController>()
            .handleEditPlan(context: context, plan: plan),
        onLongPress: () => _confirmDelete(context, l10n, plan),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppLocalizations l10n,
    Plan plan,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(plan.title),
        content: Text(l10n.plan_deleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.back),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context
          .read<PlanUIController>()
          .handleDeletePlan(context: context, plan: plan);
    }
  }
}
