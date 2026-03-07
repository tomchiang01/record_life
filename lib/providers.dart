import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'db/app_db.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final transactionsStreamProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllTransactions();
});

final accountsStreamProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAccounts();
});

final categoriesStreamProvider = StreamProvider.autoDispose((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchCategories();
});

/// Provides a daily series of balances for the past [days] days (inclusive)
final dailySeriesProvider = FutureProvider.family.autoDispose<List<Map<String, Object>>, int>((ref, days) async {
  final db = ref.watch(databaseProvider);
  final now = DateTime.now();
  final end = DateTime(now.year, now.month, now.day);
  final start = end.subtract(Duration(days: days - 1));
  return db.getDailySeries(start, end);
});
