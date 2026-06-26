import 'package:flutter/material.dart';
import 'package:menstrudel/database/repositories/plans_repository.dart';
import 'package:menstrudel/l10n/app_localizations.dart';
import 'package:menstrudel/models/plans/plan.dart';
import 'package:menstrudel/services/notification_service.dart';
import 'package:menstrudel/services/period_service.dart';

/// Manages user-created [Plan]s: persistence, resolved dates (using the latest
/// cycle predictions) and reminder scheduling.
class PlanService extends ChangeNotifier {
  final PlansRepository _repo;
  final PeriodService _periodService;

  PlanService(this._repo, this._periodService) {
    loadPlans();
  }

  List<Plan> _plans = [];
  bool _isLoading = false;

  /// All stored plans (most recently created first).
  List<Plan> get plans => _plans;

  /// Whether a load is in progress.
  bool get isLoading => _isLoading;

  /// Plans paired with their next resolved occurrence date, ordered soonest
  /// first. Plans that cannot currently be resolved (e.g. a cycle-relative plan
  /// with no prediction) are omitted.
  List<MapEntry<Plan, DateTime>> get upcomingPlans {
    final now = DateTime.now();
    final resolved = <MapEntry<Plan, DateTime>>[];
    for (final plan in _plans) {
      final date = resolvedDateFor(plan, now);
      if (date != null) resolved.add(MapEntry(plan, date));
    }
    resolved.sort((a, b) => a.value.compareTo(b.value));
    return resolved;
  }

  /// Resolves the next occurrence date for [plan] using the current predictions.
  DateTime? resolvedDateFor(Plan plan, [DateTime? now]) {
    return plan.resolveNextDate(
      _periodService.upcomingPeriodPrediction,
      _periodService.followingPeriodPrediction,
      now ?? DateTime.now(),
    );
  }

  Future<void> loadPlans() async {
    _isLoading = true;
    notifyListeners();

    _plans = await _repo.getAllPlans();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> savePlan(Plan plan, AppLocalizations l10n) async {
    if (plan.id == null) {
      final id = await _repo.createPlan(plan);
      plan = plan.copyWith(id: id);
    } else {
      await _repo.updatePlan(plan);
    }
    await _scheduleReminderFor(plan, l10n);
    await loadPlans();
  }

  Future<void> deletePlan(int id, AppLocalizations l10n) async {
    await NotificationService.cancelPlanReminder(id);
    await _repo.deletePlan(id);
    await loadPlans();
  }

  /// Re-evaluates and reschedules reminders for every plan. Call this when the
  /// cycle predictions may have changed so cycle-relative reminders track them.
  Future<void> rescheduleAllReminders(AppLocalizations l10n) async {
    for (final plan in _plans) {
      await _scheduleReminderFor(plan, l10n);
    }
  }

  Future<void> _scheduleReminderFor(Plan plan, AppLocalizations l10n) async {
    if (plan.id == null) return;

    if (!plan.reminderEnabled) {
      await NotificationService.cancelPlanReminder(plan.id!);
      return;
    }

    final date = resolvedDateFor(plan);
    if (date == null) {
      await NotificationService.cancelPlanReminder(plan.id!);
      return;
    }

    try {
      await NotificationService.schedulePlanReminder(
        planId: plan.id!,
        planDate: date,
        time: plan.reminderTime,
        daysBefore: plan.reminderDaysBefore,
        title: plan.title,
        body: (plan.note != null && plan.note!.isNotEmpty)
            ? plan.note!
            : l10n.notification_planReminderBody,
      );
    } catch (e) {
      // e.g. the computed reminder time is already in the past.
      debugPrint('Error scheduling plan reminder: $e');
    }
  }
}
