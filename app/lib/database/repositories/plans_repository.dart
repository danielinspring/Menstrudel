import 'package:menstrudel/database/app_database.dart';
import 'package:menstrudel/models/plans/plan.dart';

const String plansDbName = 'plans';

class PlansRepository {
  final dbProvider = AppDatabase.instance;

  Future<int> createPlan(Plan plan) async {
    final db = await dbProvider.database;
    return db.insert(plansDbName, plan.toMap()..remove('id'));
  }

  Future<List<Plan>> getAllPlans() async {
    final db = await dbProvider.database;
    final maps = await db.query(plansDbName, orderBy: 'id DESC');
    return maps.map((map) => Plan.fromMap(map)).toList();
  }

  Future<Plan?> getPlanById(int id) async {
    final db = await dbProvider.database;
    final maps = await db.query(plansDbName, where: 'id = ?', whereArgs: [id]);
    return maps.isNotEmpty ? Plan.fromMap(maps.first) : null;
  }

  Future<void> updatePlan(Plan plan) async {
    final db = await dbProvider.database;
    await db.update(
      plansDbName,
      plan.toMap(),
      where: 'id = ?',
      whereArgs: [plan.id],
    );
  }

  Future<void> deletePlan(int id) async {
    final db = await dbProvider.database;
    await db.delete(plansDbName, where: 'id = ?', whereArgs: [id]);
  }
}
