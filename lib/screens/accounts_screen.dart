import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import '../db/app_db.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsStreamProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: accountsAsync.when(
        data: (list) {
          if (list.isEmpty) return const Center(child: Text('No accounts'));
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final a = list[i];
              return ListTile(
                title: Text(a.name),
                trailing: Text(a.initialBalance.toStringAsFixed(2)),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddAccount(context, ref),
        child: const Icon(Icons.add_chart),
      ),
    );
  }

  void _showAddAccount(BuildContext context, WidgetRef ref) {
    final _nameCtl = TextEditingController();
    final _balCtl = TextEditingController(text: '0.0');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nameCtl, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: _balCtl, decoration: const InputDecoration(labelText: 'Initial balance'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = _nameCtl.text.trim();
              final bal = double.tryParse(_balCtl.text) ?? 0.0;
              if (name.isEmpty) return;
              final db = ref.read(databaseProvider);
              await db.insertAccount(AccountsCompanion.insert(name: name, initialBalance: Value(bal)));
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          )
        ],
      ),
    );
  }
}
