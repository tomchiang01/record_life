import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../db/app_db.dart';
import '../providers.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtl = TextEditingController();
  final _noteCtl = TextEditingController();
  DateTime _selected = DateTime.now();
  String? _category;

  @override
  void dispose() {
    _amountCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Transaction')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _amountCtl,
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (s) => (s == null || double.tryParse(s) == null) ? 'Enter a valid number' : null,
              ),
              TextFormField(
                controller: _noteCtl,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Date: '),
                  Text(DateFormat.yMMMd().format(_selected)),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _selected,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setState(() => _selected = d);
                    },
                    child: const Text('Change'),
                  )
                ],
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;
                  final amount = double.parse(_amountCtl.text);
                  final db = ref.read(databaseProvider);
                  // pick first account as default if available
                  final accounts = await db.getAccounts();
                  final accId = accounts.isNotEmpty ? accounts.first.id : null;

                   final entry = TransactionsCompanion.insert(
                     amount: amount,
                     accountId: Value(accId),
                     categoryId: const Value.absent(),
                     date: _selected,
                     note: Value(_noteCtl.text.isEmpty ? null : _noteCtl.text),
                   );
                  await db.insertTransaction(entry);
                  if (!mounted) return;
                  Navigator.of(context).pop();
                },
                child: const Text('Save'),
              )
            ],
          ),
        ),
      ),
    );
  }
}
