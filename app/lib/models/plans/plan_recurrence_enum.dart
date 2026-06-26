import 'package:menstrudel/l10n/app_localizations.dart';

/// How often a [Plan] repeats.
enum PlanRecurrence {
  /// The plan happens once and does not repeat.
  none,
  /// The plan repeats every cycle (re-anchored to each predicted period).
  everyCycle,
  /// The plan repeats every month on the same day.
  monthly;

  /// Converts a database string back into a [PlanRecurrence].
  static PlanRecurrence fromDbName(String value) {
    return PlanRecurrence.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlanRecurrence.none,
    );
  }

  /// Returns the localised display name for the UI.
  String getDisplayName(AppLocalizations l10n) {
    switch (this) {
      case PlanRecurrence.none:
        return l10n.plan_recurrenceNone;
      case PlanRecurrence.everyCycle:
        return l10n.plan_recurrenceEveryCycle;
      case PlanRecurrence.monthly:
        return l10n.plan_recurrenceMonthly;
    }
  }
}
