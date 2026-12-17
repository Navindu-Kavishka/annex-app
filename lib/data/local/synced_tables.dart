import '../../models/chore.dart';
import '../../models/expense.dart';
import '../../models/issue.dart';
import '../../models/member.dart';
import '../../models/settlement.dart';
import '../../models/shopping_item.dart';

// row conversion function types
typedef JsonToRow = Map<String, Object?> Function(Map<String, dynamic> json);
typedef RowToJson = Map<String, dynamic> Function(Map<String, Object?> row);

// synced table description
class SyncedTable {
  const SyncedTable({
    required this.name,
    required this.apiPath,
    required this.jsonKey,
    required this.toRow,
    required this.toJson,
  });

  // sqflite table name
  final String name;

  // rest path segment
  final String apiPath;

  // changes response key
  final String jsonKey;

  // row and json converters
  final JsonToRow toRow;
  final RowToJson toJson;
}

// list of synced tables
class SyncedTables {
  const SyncedTables._();

  // shopping items table
  static final SyncedTable shoppingItems = SyncedTable(
    name: 'shopping_items',
    apiPath: 'shopping-items',
    jsonKey: 'shoppingItems',
    toRow: (Map<String, dynamic> json) => ShoppingItem.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => ShoppingItem.fromRow(row).toJson(),
  );

  // expenses synced table
  static final SyncedTable expenses = SyncedTable(
    name: 'expenses',
    apiPath: 'expenses',
    jsonKey: 'expenses',
    // convert between json and row
    toRow: (Map<String, dynamic> json) => Expense.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => Expense.fromRow(row).toJson(),
  );

  // members table sync setup
  static final SyncedTable members = SyncedTable(
    name: 'members',
    apiPath: 'members',
    jsonKey: 'members',
    // convert member json and rows
    toRow: (Map<String, dynamic> json) => Member.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => Member.fromRow(row).toJson(),
  );
  static final SyncedTable settlements = SyncedTable(
    name: 'settlements',
    apiPath: 'settlements',
    jsonKey: 'settlements',
    toRow: (Map<String, dynamic> json) => Settlement.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => Settlement.fromRow(row).toJson(),
  );
  static final SyncedTable chores = SyncedTable(
    name: 'chores',
    apiPath: 'chores',
    jsonKey: 'chores',
    // convert chore json and rows
    toRow: (Map<String, dynamic> json) => Chore.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => Chore.fromRow(row).toJson(),
  );
  // read-only chore logs
  static final SyncedTable choreLogs = SyncedTable(
    name: 'chore_logs',
    apiPath: 'chores',
    jsonKey: 'choreLogs',
    // convert chore log json and rows
    toRow: (Map<String, dynamic> json) => ChoreLog.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => ChoreLog.fromRow(row).toJson(),
  );
  static final SyncedTable issues = SyncedTable(
    name: 'issues',
    apiPath: 'issues',
    jsonKey: 'issues',
    // convert between json and row
    toRow: (Map<String, dynamic> json) => Issue.fromJson(json).toRow(),
    toJson: (Map<String, Object?> row) => Issue.fromRow(row).toJson(),
  );
  static final List<SyncedTable> all = <SyncedTable>[
    shoppingItems,
    expenses,
    members,
    // register settlements table
    settlements,
    // register chore tables
    chores,
    choreLogs,
    issues,
  ];

  // find table by name
  static SyncedTable? byName(String name) {
    for (final SyncedTable table in all) {
      if (table.name == name) return table;
    }
    return null;
  }
}