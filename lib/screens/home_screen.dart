import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import '../widgets/balance_chart.dart';
import 'package:intl/intl.dart';
// accounts_screen.dart removed from drawer intentionally
// import 'accounts_screen.dart';
import 'transactions_screen.dart';
import 'transaction_detail_screen.dart';
import 'categories_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('RecordLife')),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text('RecordLife', style: TextStyle(fontSize: 20))),
            // Accounts screen is not required for personal use; remove the entry
            ListTile(
              leading: const Icon(Icons.category),
              title: const Text('Categories'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('Transactions'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TransactionsScreen())),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(height: 220, child: BalanceChart(days: 30)),
          ),
          Expanded(
            child: transactionsAsync.when(
              data: (list) {
                if (list.isEmpty) return const Center(child: Text('No transactions yet'));
                return ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final t = list[list.length - 1 - i]; // newest first
                    return ListTile(
                      title: Text(t.note ?? 'No description'),
                      subtitle: Text(t.categoryId ?? 'Misc'),
                      trailing: Text(NumberFormat.currency(symbol: '', decimalDigits: 2).format(t.amount.abs())),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          )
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
