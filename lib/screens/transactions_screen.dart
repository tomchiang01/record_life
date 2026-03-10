import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' show Value;
import '../providers.dart';
import '../db/app_db.dart';
import 'transaction_detail_screen.dart';
import '../utils/category_meta.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  DateTime _selected = DateTime.now();

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _selected = d);
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsStreamProvider);
    final catsAsync = ref.watch(categoriesStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(onPressed: _pickDate, icon: const Icon(Icons.date_range)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                const Text('Showing: '),
                Text(DateFormat.yMMMd().format(_selected), style: const TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(onPressed: () => setState(() => _selected = DateTime.now()), child: const Text('Today')),
              ],
            ),
          ),
          Expanded(
            child: txAsync.when(
              data: (list) {
                // filter to selected date
                final filtered = list.where((t) {
                  final d = DateTime(t.date.year, t.date.month, t.date.day);
                  final s = DateTime(_selected.year, _selected.month, _selected.day);
                  return d == s;
                }).toList();

                if (filtered.isEmpty) return const Center(child: Text('No transactions for this date'));

                // build category map
                final cats = catsAsync.maybeWhen(data: (c) => c, orElse: () => <Category>[]);

                // Helper functions removed: replaced by direct Category lookups in item rendering

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final t = filtered[filtered.length - 1 - i];
                    return Dismissible(
                      key: Key(t.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (direction) async {
                        // show confirmation dialog
                        return await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete transaction'),
                                content: const Text('Are you sure you want to delete this transaction?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                                  TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
                                ],
                              ),
                            ) ?? false;
                      },
                      onDismissed: (direction) async {
                        // perform delete and show undo
                        final db = ref.read(databaseProvider);
                        await (db.delete(db.transactions)..where((tbl) => tbl.id.equals(t.id))).go();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: const Text('Transaction deleted'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () async {
                              // re-insert the transaction using DB helper to respect replace semantics
                              final entry = TransactionsCompanion(
                                id: Value(t.id),
                                amount: Value(t.amount),
                                accountId: t.accountId == null ? const Value.absent() : Value(t.accountId),
                                categoryId: t.categoryId == null ? const Value.absent() : Value(t.categoryId),
                                date: Value(t.date),
                                note: t.note == null ? const Value.absent() : Value(t.note),
                              );
                              await db.insertTransaction(entry);
                            },
                          ),
                        ));
                      },
                        child: ListTile(
                          leading: Builder(builder: (_) {
                            final cat = cats.firstWhere((c) => c.id == t.categoryId, orElse: () => Category(id: 'misc', name: 'Misc', type: 'expense'));
                            final m = metaFor(cat.name, iconKey: cat.iconKey, colorHex: cat.colorHex);
                            return Icon(m?.icon ?? Icons.label, color: m?.color);
                          }),
                          title: Text(t.note ?? 'No description'),
                          subtitle: Builder(builder: (_) {
                            final cat = cats.firstWhere((c) => c.id == t.categoryId, orElse: () => Category(id: 'misc', name: 'Misc', type: 'expense'));
                            return Text(cat.name);
                          }),
                          trailing: Builder(builder: (_) {
                            final cat = cats.firstWhere((c) => c.id == t.categoryId, orElse: () => Category(id: 'misc', name: 'Misc', type: 'expense'));
                            return Text(NumberFormat.currency(symbol: '', decimalDigits: 2).format(t.amount.abs()), style: TextStyle(color: cat.type == 'income' ? Colors.green : Colors.red));
                          }),
                          onTap: () async {
                            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TransactionDetailScreen(tx: t)));
                          },
                        ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransactionDetailScreen()));
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
