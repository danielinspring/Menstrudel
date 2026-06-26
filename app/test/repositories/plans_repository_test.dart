import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/database/app_database.dart';
import 'package:menstrudel/database/repositories/plans_repository.dart';
import 'package:menstrudel/models/period_prediction_result.dart';
import 'package:menstrudel/models/plans/plan.dart';
import 'package:menstrudel/models/plans/plan_anchor_enum.dart';
import 'package:menstrudel/models/plans/plan_recurrence_enum.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Plan _fixedPlan({int? id, String title = 'Doctor appointment'}) {
  return Plan(
    id: id,
    title: title,
    note: 'Bring insurance card',
    anchor: PlanAnchor.fixedDate,
    date: DateTime(2026, 7, 1),
    recurrence: PlanRecurrence.none,
    reminderEnabled: true,
    reminderTime: const TimeOfDay(hour: 8, minute: 30),
    reminderDaysBefore: 1,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  databaseFactory = databaseFactoryFfi;
  sqfliteFfiInit();

  group('PlansRepository Tests', () {
    late PlansRepository repository;
    late AppDatabase dbProvider;

    setUp(() async {
      dbProvider = AppDatabase.instance;
      await dbProvider.init(inMemory: true);
      repository = PlansRepository();
    });

    tearDown(() async {
      await dbProvider.close();
    });

    test('createPlan stores a plan and assigns an id', () async {
      final id = await repository.createPlan(_fixedPlan());
      expect(id, greaterThan(0));

      final plans = await repository.getAllPlans();
      expect(plans.length, 1);
      expect(plans.first.title, 'Doctor appointment');
      expect(plans.first.anchor, PlanAnchor.fixedDate);
      expect(plans.first.reminderEnabled, isTrue);
      expect(plans.first.reminderTime.hour, 8);
      expect(plans.first.reminderTime.minute, 30);
    });

    test('updatePlan persists changes', () async {
      final id = await repository.createPlan(_fixedPlan());
      final stored = await repository.getPlanById(id);

      await repository.updatePlan(stored!.copyWith(title: 'Dentist'));

      final updated = await repository.getPlanById(id);
      expect(updated!.title, 'Dentist');
    });

    test('deletePlan removes the plan', () async {
      final id = await repository.createPlan(_fixedPlan());
      await repository.deletePlan(id);
      expect(await repository.getAllPlans(), isEmpty);
    });

    test('cycle-relative plan resolves relative to the predicted start', () {
      final plan = Plan(
        title: 'Start supplement',
        anchor: PlanAnchor.cycleRelative,
        cycleOffsetDays: -2,
      );
      final prediction = PeriodPredictionResult(
        estimatedStartDate: DateTime(2026, 7, 10),
        estimatedEndDate: DateTime(2026, 7, 15),
        daysUntilDue: 14,
        averageCycleLength: 28,
        averagePeriodDuration: 5,
      );

      final resolved = plan.resolveNextDate(prediction, null, DateTime(2026, 6, 26));
      expect(resolved, DateTime(2026, 7, 8));
    });

    test('monthly fixed plan advances past dates to the next occurrence', () {
      final plan = Plan(
        title: 'Refill',
        anchor: PlanAnchor.fixedDate,
        date: DateTime(2026, 1, 5),
        recurrence: PlanRecurrence.monthly,
      );

      final resolved = plan.resolveNextDate(null, null, DateTime(2026, 6, 26));
      expect(resolved, DateTime(2026, 7, 5));
    });
  });
}
