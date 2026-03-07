import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers.dart';
import '../db/app_db.dart';
import 'transaction_detail_screen.dart';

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

                String catName(String? id) {
                  if (id == null) return 'Misc';
                  final f = cats.firstWhere((c) => c.id == id, orElse: () => Category(id: 'misc', name: 'Misc', type: 'expense'));
                  return f.name;
                }

                bool isIncomeForTransaction(Transaction t) {
                  if (t.categoryId == null) return false;
                  final f = cats.firstWhere((c) => c.id == t.categoryId, orElse: () => Category(id: 'misc', name: 'Misc', type: 'expense'));
                  return f.type == 'income';
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final t = filtered[filtered.length - 1 - i];
                    return ListTile(
                      title: Text(t.note ?? 'No description'),
                      subtitle: Text(catName(t.categoryId)),
                      trailing: Text((t.amount).toStringAsFixed(2), style: TextStyle(color: isIncomeForTransaction(t) ? Colors.green : Colors.red)),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TransactionDetailScreen(tx: t)));
                      },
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
