import 'package:flutter/material.dart';
import 'package:menstrudel/models/period_prediction_result.dart';
import 'package:menstrudel/models/plans/plan_anchor_enum.dart';
import 'package:menstrudel/models/plans/plan_recurrence_enum.dart';

/// A user-created plan or event, optionally anchored to the cycle and/or
/// carrying a reminder notification.
class Plan {
  int? id;
  final String title;
  final String? note;
  final PlanAnchor anchor;

  /// Set when [anchor] is [PlanAnchor.fixedDate].
  final DateTime? date;

  /// Set when [anchor] is [PlanAnchor.cycleRelative]. Negative means before the
  /// predicted period start (e.g. -2 = "2 days before next period").
  final int? cycleOffsetDays;

  final PlanRecurrence recurrence;
  final bool reminderEnabled;
  final TimeOfDay reminderTime;
  final int reminderDaysBefore;

  Plan({
    this.id,
    required this.title,
    this.note,
    required this.anchor,
    this.date,
    this.cycleOffsetDays,
    this.recurrence = PlanRecurrence.none,
    this.reminderEnabled = false,
    this.reminderTime = const TimeOfDay(hour: 9, minute: 0),
    this.reminderDaysBefore = 0,
  });

  /// Resolves the next upcoming occurrence date for this plan, or null if it
  /// cannot be resolved (e.g. a cycle-relative plan with no prediction yet).
  ///
  /// This is the single source of truth used by both the calendar overlay and
  /// the notification scheduler.
  DateTime? resolveNextDate(
    PeriodPredictionResult? upcoming,
    PeriodPredictionResult? following,
    DateTime now,
  ) {
    final today = DateUtils.dateOnly(now);

    switch (anchor) {
      case PlanAnchor.cycleRelative:
        final offset = cycleOffsetDays ?? 0;
        // Prefer the immediate next period; fall back to the following one if
        // the offset has already passed for this cycle.
        for (final prediction in [upcoming, following]) {
          if (prediction == null) continue;
          final candidate = DateUtils.dateOnly(
            prediction.estimatedStartDate.add(Duration(days: offset)),
          );
          if (!candidate.isBefore(today)) {
            return candidate;
          }
        }
        return null;

      case PlanAnchor.fixedDate:
        if (date == null) return null;
        DateTime candidate = DateUtils.dateOnly(date!);
        if (recurrence == PlanRecurrence.monthly) {
          // Advance month-by-month until the date is today or later.
          while (candidate.isBefore(today)) {
            candidate = DateTime(
              candidate.year,
              candidate.month + 1,
              candidate.day,
            );
          }
        }
        return candidate;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'note': note,
      'anchor': anchor.name,
      'date': date?.toIso8601String(),
      'cycle_offset_days': cycleOffsetDays,
      'recurrence': recurrence.name,
      'reminder_enabled': reminderEnabled ? 1 : 0,
      'reminder_time': '${reminderTime.hour}:${reminderTime.minute}',
      'reminder_days_before': reminderDaysBefore,
    };
  }

  static Plan fromMap(Map<String, dynamic> map) {
    final timeParts = (map['reminder_time'] as String? ?? '9:0').split(':');
    return Plan(
      id: map['id'] as int?,
      title: map['title'] as String,
      note: map['note'] as String?,
      anchor: PlanAnchor.fromDbName(map['anchor'] as String),
      date: map['date'] != null ? DateTime.parse(map['date'] as String) : null,
      cycleOffsetDays: map['cycle_offset_days'] as int?,
      recurrence: PlanRecurrence.fromDbName(map['recurrence'] as String),
      reminderEnabled: (map['reminder_enabled'] as int? ?? 0) == 1,
      reminderTime: TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      ),
      reminderDaysBefore: map['reminder_days_before'] as int? ?? 0,
    );
  }

  Plan copyWith({
    int? id,
    String? title,
    String? note,
    PlanAnchor? anchor,
    DateTime? date,
    int? cycleOffsetDays,
    PlanRecurrence? recurrence,
    bool? reminderEnabled,
    TimeOfDay? reminderTime,
    int? reminderDaysBefore,
  }) {
    return Plan(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      anchor: anchor ?? this.anchor,
      date: date ?? this.date,
      cycleOffsetDays: cycleOffsetDays ?? this.cycleOffsetDays,
      recurrence: recurrence ?? this.recurrence,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
    );
  }
}
