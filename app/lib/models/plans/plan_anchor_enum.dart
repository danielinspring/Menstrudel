import 'package:menstrudel/l10n/app_localizations.dart';

/// How a [Plan]'s date is anchored.
enum PlanAnchor {
  /// The plan is tied to a fixed calendar date.
  fixedDate,
  /// The plan is anchored relative to the predicted next period start.
  cycleRelative;

  /// Converts a database string back into a [PlanAnchor].
  static PlanAnchor fromDbName(String value) {
    return PlanAnchor.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PlanAnchor.fixedDate,
    );
  }

  /// Returns the localised display name for the UI.
  String getDisplayName(AppLocalizations l10n) {
    switch (this) {
      case PlanAnchor.fixedDate:
        return l10n.plan_anchorFixed;
      case PlanAnchor.cycleRelative:
        return l10n.plan_anchorCycle;
    }
  }
}
