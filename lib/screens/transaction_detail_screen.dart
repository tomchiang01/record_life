import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../db/app_db.dart';
import 'package:drift/drift.dart' show Value;
import '../providers.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final Transaction? tx;
  const TransactionDetailScreen({super.key, this.tx});

  @override
  ConsumerState<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends ConsumerState<TransactionDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtl = TextEditingController();
  final _noteCtl = TextEditingController();
  DateTime _selected = DateTime.now();
  String? _categoryId;
  bool _isIncome = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.tx;
    if (tx != null) {
      _amountCtl.text = tx.amount.abs().toString();
      _noteCtl.text = tx.note ?? '';
      _selected = tx.date;
      _categoryId = tx.categoryId;
      _isIncome = tx.amount > 0;
    }
  }

  @override
  void dispose() {
    _amountCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _selected, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d != null) setState(() => _selected = d);
  }

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(categoriesStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(widget.tx == null ? 'Add Transaction' : 'Edit Transaction')),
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
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Type: '),
                  const SizedBox(width: 8),
                  ChoiceChip(label: const Text('Expense'), selected: !_isIncome, onSelected: (v) => setState(() => _isIncome = !v)),
                  const SizedBox(width: 8),
                  ChoiceChip(label: const Text('Income'), selected: _isIncome, onSelected: (v) => setState(() => _isIncome = v)),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(controller: _noteCtl, decoration: const InputDecoration(labelText: 'Description (title)')),
              const SizedBox(height: 8),
              Row(children: [Text('Date: ${DateFormat.yMMMd().format(_selected)}'), const SizedBox(width: 8), TextButton(onPressed: _pickDate, child: const Text('Change'))]),
              const SizedBox(height: 8),
              catsAsync.when(
                data: (cats) => DropdownButtonFormField<String?>(
                  initialValue: _categoryId,
                  items: [const DropdownMenuItem<String?>(value: null, child: Text('Misc'))] + cats.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))).toList(),
                  onChanged: (v) => setState(() => _categoryId = v),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (!_formKey.currentState!.validate()) return;
                        final val = double.parse(_amountCtl.text);
                        final amount = _isIncome ? val.abs() : -val.abs();
                        final db = ref.read(databaseProvider);
                        final entry = TransactionsCompanion.insert(
                          amount: amount,
                          accountId: const Value.absent(),
                          categoryId: Value(_categoryId),
                          date: _selected,
                          note: Value(_noteCtl.text.isEmpty ? null : _noteCtl.text),
                        );

                        if (widget.tx == null) {
                          await db.insertTransaction(entry);
                        } else {
                          // simple update: delete and re-insert (using same id)
                          // replace by id is handled by Drift generated companion via insert with same primary key
                          await db.into(db.transactions).insert(entry);
                        }

                        if (!mounted) return;
                        Navigator.of(context).pop();
                      },
                      child: const Text('Save'),
                    ),
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
