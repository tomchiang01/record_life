import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:record_life/db/app_db.dart';

void main() {
  group('AppDatabase tests', () {
    late AppDatabase db;

    setUp(() async {
      // in-memory NativeDatabase for fast, isolated tests
      db = AppDatabase.test(NativeDatabase.memory());
      // Do not call ensureInitialized here; tests will create explicit
      // accounts/categories to keep the DB state isolated and deterministic.
    });

    tearDown(() async {
      // ensure DB closed between tests
      await db.close();
    });

    test('insert, update (replace), delete and undo transaction', () async {
      // create an account and category explicitly for this test with unique names
      final suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final accName = 'AccTest-$suffix';
      final catName = 'CatTest-$suffix';
      await db.insertAccount(AccountsCompanion.insert(name: accName, initialBalance: Value(0.0)));
      final accs = await db.getAccounts();
      final accId = accs.firstWhere((a) => a.name == accName).id;

      await db.insertCategory(CategoriesCompanion.insert(name: catName, type: Value('expense')));
      final cats = await db.getCategories();
      final catId = cats.firstWhere((c) => c.name == catName).id;

      // create a transaction
      final now = DateTime.now();
      final entry = TransactionsCompanion.insert(
        amount: 42.5,
        accountId: Value(accId),
        categoryId: Value(catId),
        date: now,
        note: Value('Test insert'),
      );

      await db.insertTransaction(entry);

      final all = await db.getAllTransactions();
      expect(all.length, 1);
      final t = all.first;
      expect(t.amount, 42.5);

      // update via insert with same id (replace)
      final updated = TransactionsCompanion(
        id: Value(t.id),
        amount: Value(100.0),
        accountId: t.accountId == null ? const Value.absent() : Value(t.accountId),
        categoryId: t.categoryId == null ? const Value.absent() : Value(t.categoryId),
        date: Value(t.date),
        note: Value('Updated'),
      );
      await db.insertTransaction(updated);

      final afterUpdate = await db.getAllTransactions();
      expect(afterUpdate.length, 1);
      expect(afterUpdate.first.amount, 100.0);

      // delete
      await (db.delete(db.transactions)..where((tbl) => tbl.id.equals(t.id))).go();
      final afterDelete = await db.getAllTransactions();
      expect(afterDelete, isEmpty);

      // undo (re-insert with same id)
      await db.insertTransaction(TransactionsCompanion(
        id: Value(t.id),
        amount: Value(100.0),
        accountId: Value(t.accountId),
        categoryId: Value(t.categoryId),
        date: Value(t.date),
        note: Value('Updated'),
      ));

      final afterUndo = await db.getAllTransactions();
      expect(afterUndo.length, 1);
      expect(afterUndo.first.amount, 100.0);
    });
  });
}
