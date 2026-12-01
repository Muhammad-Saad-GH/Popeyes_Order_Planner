import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/food_item.dart';
import '../models/order_plan.dart'; // Order plan models
import '../utils/formatters.dart'; // Date format used in the database
import 'seed_data.dart';

/// Single access point for the app's SQLite database.
/// Uses a singleton so the whole app shares one open connection.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _databaseName = 'popeyes_order_planner.db';
  static const int _databaseVersion = 1;

  static const String foodItemsTable = 'food_items';
  static const String orderPlansTable = 'order_plans';
  static const String orderPlanItemsTable = 'order_plan_items';

  Database? _database;

  /// Returns the open database, opening it on first use.
  Future<Database> get database async {
    _database ??= await _openDatabase();
    return _database!;
  }

  /// Opens the database file, creating and seeding it if it doesn't exist yet.
  Future<Database> _openDatabase() async {
    final String path = join(await getDatabasesPath(), _databaseName);
    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  /// SQLite has foreign keys off by default, so turn them on for every connection.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Runs only once, on a fresh install: creates all tables and seeds the menu.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $foodItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        cost REAL NOT NULL
      )
    ''');

    // plan_date is stored as yyyy-MM-dd text so sorting by it sorts by date.
    await db.execute('''
      CREATE TABLE $orderPlansTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_date TEXT NOT NULL UNIQUE,
        target_cost REAL NOT NULL
      )
    ''');

    // Each row is one selected item in a plan. The item's name and cost are copied
    // in so a saved plan stays accurate even if the menu item is edited or deleted.
    await db.execute('''
      CREATE TABLE $orderPlanItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_id INTEGER NOT NULL,
        food_item_id INTEGER,
        item_name TEXT NOT NULL,
        item_cost REAL NOT NULL,
        FOREIGN KEY (plan_id) REFERENCES $orderPlansTable (id) ON DELETE CASCADE,
        FOREIGN KEY (food_item_id) REFERENCES $foodItemsTable (id) ON DELETE SET NULL
      )
    ''');

    await _seedFoodItems(db);
  }

  /// Inserts the default Popeyes menu in a single batch.
  Future<void> _seedFoodItems(Database db) async {
    final Batch batch = db.batch();
    for (final FoodItem item in seedFoodItems) {
      batch.insert(foodItemsTable, item.toMap());
    }
    await batch.commit(noResult: true);
  }

  /// Returns every food item, sorted alphabetically by name.
  Future<List<FoodItem>> getFoodItems() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      foodItemsTable,
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(FoodItem.fromMap).toList();
  }

  /// Inserts a new food item and returns its generated id.
  Future<int> insertFoodItem(FoodItem item) async {
    final Database db = await database;
    return db.insert(foodItemsTable, item.toMap());
  }

  /// Updates the name and cost of an existing food item, matched by id.
  Future<int> updateFoodItem(FoodItem item) async {
    final Database db = await database;
    return db.update(
      foodItemsTable,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Deletes a food item by id. Saved plans keep their own copy of its name and cost.
  Future<int> deleteFoodItem(int id) async {
    final Database db = await database;
    return db.delete(foodItemsTable, where: 'id = ?', whereArgs: [id]);
  }

  /// Returns true if a plan already uses this date, ignoring [excludePlanId]
  /// so a plan being edited doesn't conflict with itself.
  Future<bool> isPlanDateTaken(DateTime date, {int? excludePlanId}) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      orderPlansTable,
      columns: ['id'],
      where: excludePlanId == null ? 'plan_date = ?' : 'plan_date = ? AND id != ?',
      whereArgs: excludePlanId == null
          ? [toDatabaseDate(date)]
          : [toDatabaseDate(date), excludePlanId],
    );
    return rows.isNotEmpty;
  }

  /// Saves a plan and all its items in one transaction, so a plan is never
  /// stored without its items. Returns the new plan's id.
  Future<int> insertOrderPlan(OrderPlan plan) async {
    final Database db = await database;
    return db.transaction((txn) async {
      final int planId = await txn.insert(orderPlansTable, plan.toMap());
      await _insertPlanItems(txn, planId, plan.items);
      return planId;
    });
  }

  /// Inserts each item of a plan as a row linked to the given plan id.
  Future<void> _insertPlanItems(
      DatabaseExecutor executor,
      int planId,
      List<OrderPlanItem> items,
      ) async {
    final Batch batch = executor.batch();
    for (final OrderPlanItem item in items) {
      batch.insert(orderPlanItemsTable, item.toMap(planId));
    }
    await batch.commit(noResult: true);
  }

  /// Returns every saved plan with its items, ordered by date with the newest first.
  /// Items are loaded in one query and grouped by plan id instead of one query per plan.
  Future<List<OrderPlan>> getOrderPlans() async {
    final Database db = await database;
    final List<Map<String, Object?>> planRows = await db.query(
      orderPlansTable,
      orderBy: 'plan_date DESC',
    );
    final List<Map<String, Object?>> itemRows = await db.query(
      orderPlanItemsTable,
      orderBy: 'id',
    );

    final Map<int, List<OrderPlanItem>> itemsByPlanId = {};
    for (final Map<String, Object?> row in itemRows) {
      itemsByPlanId.putIfAbsent(row['plan_id'] as int, () => []).add(OrderPlanItem.fromMap(row));
    }

    return planRows
        .map((row) => OrderPlan.fromMap(row, itemsByPlanId[row['id'] as int] ?? []))
        .toList();
  }

  /// Returns the plan saved for the given date, or null if there isn't one.
  Future<OrderPlan?> getOrderPlanByDate(DateTime date) async {
    final Database db = await database;
    final List<Map<String, Object?>> planRows = await db.query(
      orderPlansTable,
      where: 'plan_date = ?',
      whereArgs: [toDatabaseDate(date)],
      limit: 1,
    );
    if (planRows.isEmpty) {
      return null;
    }
    final Map<String, Object?> planRow = planRows.first;
    final List<OrderPlanItem> items = await _getPlanItems(db, planRow['id'] as int);
    return OrderPlan.fromMap(planRow, items);
  }

  /// Returns the items that belong to one plan, in the order they were added.
  Future<List<OrderPlanItem>> _getPlanItems(DatabaseExecutor executor, int planId) async {
    final List<Map<String, Object?>> rows = await executor.query(
      orderPlanItemsTable,
      where: 'plan_id = ?',
      whereArgs: [planId],
      orderBy: 'id',
    );
    return rows.map(OrderPlanItem.fromMap).toList();
  }

  /// Updates a plan's date and target cost and replaces its items, all in one
  /// transaction so the plan is never left with a partial set of items.
  Future<void> updateOrderPlan(OrderPlan plan) async {
    final Database db = await database;
    await db.transaction((txn) async {
      await txn.update(
        orderPlansTable,
        plan.toMap(),
        where: 'id = ?',
        whereArgs: [plan.id],
      );
      await txn.delete(orderPlanItemsTable, where: 'plan_id = ?', whereArgs: [plan.id]);
      await _insertPlanItems(txn, plan.id!, plan.items);
    });
  }

  /// Deletes a plan by id. Its rows in order_plan_items are removed
  /// automatically by the ON DELETE CASCADE foreign key.
  Future<int> deleteOrderPlan(int id) async {
    final Database db = await database;
    return db.delete(orderPlansTable, where: 'id = ?', whereArgs: [id]);
  }
}