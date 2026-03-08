import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_db.g.dart';

class Accounts extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get name => text().withLength(min: 1, max: 64)();
  RealColumn get initialBalance => real().withDefault(const Constant(0.0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get name => text().withLength(min: 1, max: 64)();
  TextColumn get type => text().withDefault(const Constant('expense'))(); // 'income' or 'expense'

  @override
  Set<Column> get primaryKey => {id};
}

class Transactions extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  RealColumn get amount => real()();
  TextColumn get accountId => text().nullable().customConstraint('NULL REFERENCES accounts(id)')();
  TextColumn get categoryId => text().nullable().customConstraint('NULL REFERENCES categories(id)')();
  DateTimeColumn get date => dateTime()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// Simple UUID helper to avoid extra package just for ids
class Uuid {
  const Uuid();
  String v4() => '${DateTime.now().microsecondsSinceEpoch}-${_rand.nextInt(1 << 32)}';
  static final Random _rand = Random();
}

@DriftDatabase(tables: [Accounts, Categories, Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection()) {
    // fire-and-forget ensure initial data
    ensureInitialized();
  }

  /// Test constructor that accepts a custom [QueryExecutor] (eg. an in-memory
  /// database) so unit tests can instantiate the DB without touching disk.
  AppDatabase.test(QueryExecutor e) : super(e) {
    // Do NOT auto-initialize in test constructor to avoid insert races.
    // Tests should call ensureInitialized() explicitly when they need seeded data.
  }

  @override
  int get schemaVersion => 1;

  Future<void> ensureInitialized() async {
    final accs = await select(accounts).get();
    if (accs.isEmpty) {
      await into(accounts).insert(AccountsCompanion.insert(name: 'Cash', initialBalance: Value(0.0)));
    }
    final cats = await select(categories).get();
    if (cats.isEmpty) {
      // ensure a Misc category exists for convenience
      await into(categories).insert(CategoriesCompanion.insert(name: 'Misc', type: Value('expense')));
      await into(categories).insert(CategoriesCompanion.insert(name: 'General', type: Value('expense')));
      await into(categories).insert(CategoriesCompanion.insert(name: 'Salary', type: Value('income')));
    } else {
      // Defensive: ensure key categories exist (avoid duplicate id insert attempts in tests)
      final names = cats.map((c) => c.name).toSet();
      if (!names.contains('Misc')) {
        await into(categories).insert(CategoriesCompanion.insert(name: 'Misc', type: Value('expense')));
      }
      if (!names.contains('General')) {
        await into(categories).insert(CategoriesCompanion.insert(name: 'General', type: Value('expense')));
      }
      if (!names.contains('Salary')) {
        await into(categories).insert(CategoriesCompanion.insert(name: 'Salary', type: Value('income')));
      }
    }
    // seed sample transactions for first-run preview
    final txs = await select(transactions).get();
    if (txs.isEmpty) {
      final accountsList = await select(accounts).get();
      final categoriesList = await select(categories).get();
      final accId = accountsList.isNotEmpty ? accountsList.first.id : null;
      final catExpense = categoriesList.firstWhere((c) => c.type == 'expense', orElse: () => categoriesList.first).id;
      final catIncome = categoriesList.firstWhere((c) => c.type == 'income', orElse: () => categoriesList.first).id;

      final now = DateTime.now();
      // create transactions across last 10 days
      for (var i = 10; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        final amt = (i % 3 == 0) ? 150.0 : -20.0 * (i % 5 + 1);
        await into(transactions).insert(TransactionsCompanion.insert(
          amount: amt,
          accountId: Value(accId),
          categoryId: Value(amt > 0 ? catIncome : catExpense),
          date: d,
          note: Value(amt > 0 ? 'Salary' : 'Coffee'),
        ));
      }
    }
  }

  Future<List<Transaction>> getAllTransactions() => select(transactions).get();

  Stream<List<Transaction>> watchAllTransactions() => select(transactions).watch();

  Future<void> insertTransaction(TransactionsCompanion entry) async {
    // ensure amount is stored with proper sign (positive for income, negative for expense)
    // Use replace mode when id is present to allow updates via insert with id
    if (entry.id.present) {
      await into(transactions).insert(entry, mode: InsertMode.replace);
    } else {
      await into(transactions).insert(entry);
    }
  }

  Stream<List<Account>> watchAccounts() => select(accounts).watch();
  Future<List<Account>> getAccounts() => select(accounts).get();
  Future<void> insertAccount(AccountsCompanion entry) async => into(accounts).insert(entry);

  Stream<List<Category>> watchCategories() => select(categories).watch();
  Future<List<Category>> getCategories() => select(categories).get();
  Future<void> insertCategory(CategoriesCompanion entry) async => into(categories).insert(entry);

  /// Returns list of daily cumulative balances from [start] to [end], inclusive.
  Future<List<Map<String, Object>>> getDailySeries(DateTime start, DateTime end) async {
    // normalize start/end to dates at midnight
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);

    // sum of initial balances
    final accs = await select(accounts).get();
    double starting = accs.fold(0.0, (p, a) => p + a.initialBalance);

    // transactions before start
    final before = await (select(transactions)..where((t) => t.date.isSmallerThanValue(s))).get();
    starting += before.fold(0.0, (p, t) => p + t.amount);

    // transactions in range
    final inRange = await (select(transactions)
          ..where((t) => t.date.isBiggerOrEqualValue(s) & t.date.isSmallerThanValue(e.add(const Duration(days: 1)))))
        .get();

    // aggregate by day
    final Map<DateTime, double> daySums = {};
    for (final t in inRange) {
      final d = DateTime(t.date.year, t.date.month, t.date.day);
      daySums[d] = (daySums[d] ?? 0) + t.amount;
    }

    final List<Map<String, Object>> out = [];
    double running = starting;
    for (var dt = s; !dt.isAfter(e); dt = dt.add(const Duration(days: 1))) {
      running += (daySums[dt] ?? 0.0);
      out.add({'date': dt, 'balance': running});
    }

    return out;
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'record_life.sqlite'));
    return NativeDatabase(file);
  });
}
