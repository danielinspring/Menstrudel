import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:menstrudel/l10n/app_localizations.dart';
import 'package:menstrudel/models/plans/plan.dart';
import 'package:menstrudel/services/plan_service.dart';
import 'package:menstrudel/widgets/sheets/plan_entry_sheet.dart';

/// Orchestrates creating, editing and deleting user plans.
class PlanUIController extends ChangeNotifier {
  Future<void> handleCreatePlan({required BuildContext context}) async {
    final result = await showModalBottomSheet<Plan>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const PlanEntrySheet(),
    );

    if (result == null || !context.mounted) return;

    final planService = context.read<PlanService>();
    final l10n = AppLocalizations.of(context)!;

    try {
      await planService.savePlan(result, l10n);
      if (context.mounted) _showSuccess(context, l10n.plan_savedMessage);
    } catch (_) {
      if (context.mounted) _showError(context, l10n.plan_saveErrorMessage);
    }
  }

  Future<void> handleEditPlan({
    required BuildContext context,
    required Plan plan,
  }) async {
    final result = await showModalBottomSheet<Plan>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PlanEntrySheet(existingPlan: plan),
    );

    if (result == null || !context.mounted) return;

    final planService = context.read<PlanService>();
    final l10n = AppLocalizations.of(context)!;

    try {
      await planService.savePlan(result, l10n);
      if (context.mounted) _showSuccess(context, l10n.plan_savedMessage);
    } catch (_) {
      if (context.mounted) _showError(context, l10n.plan_saveErrorMessage);
    }
  }

  Future<void> handleDeletePlan({
    required BuildContext context,
    required Plan plan,
  }) async {
    if (plan.id == null) return;
    final planService = context.read<PlanService>();
    final l10n = AppLocalizations.of(context)!;
    await planService.deletePlan(plan.id!, l10n);
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  void _showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
