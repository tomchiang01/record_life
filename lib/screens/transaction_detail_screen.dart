import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../db/app_db.dart';
import 'package:drift/drift.dart' show Value, InsertMode;
import '../providers.dart';
import '../utils/category_meta.dart';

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
      _amountCtl.text = tx.amount.abs().toStringAsFixed(2);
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
                  inputFormatters: [],
                  ),
              const SizedBox(height: 8),
              // Type is determined by the selected category. If no category is selected we default to Expense.
              const SizedBox(height: 8),
              TextFormField(controller: _noteCtl, decoration: const InputDecoration(labelText: 'Description (title)')),
              const SizedBox(height: 8),
              Row(children: [Text('Date: ${DateFormat.yMMMd().format(_selected)}'), const SizedBox(width: 8), TextButton(onPressed: _pickDate, child: const Text('Change'))]),
              const SizedBox(height: 8),
                catsAsync.when(
                  data: (cats) => DropdownButtonFormField<String?>(
                    initialValue: _categoryId,
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Row(children: [const Icon(Icons.more_horiz), const SizedBox(width: 8), const Text('Other')]),
                      )
                    ]
                        .followedBy(cats.map((c) {
                          final m = metaFor(c.name, iconKey: c.iconKey, colorHex: c.colorHex);
                          return DropdownMenuItem<String?>(
                            value: c.id,
                            child: Row(children: [Icon(m?.icon ?? Icons.label, color: m?.color), const SizedBox(width: 8), Text(c.name)]),
                          );
                        }))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _categoryId = v);
                      // update type according to category
                      final selected = cats.firstWhere((c) => c.id == v, orElse: () => Category(id: '', name: '', type: 'expense'));
                      setState(() => _isIncome = selected.type == 'income');
                    },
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

                        final companion = TransactionsCompanion(
                          id: widget.tx != null ? Value(widget.tx!.id) : const Value.absent(),
                          amount: Value(amount),
                          accountId: const Value.absent(),
                          categoryId: Value(_categoryId),
                          date: Value(_selected),
                          note: Value(_noteCtl.text.isEmpty ? null : _noteCtl.text),
                        );

                        if (widget.tx == null) {
                          await db.insertTransaction(companion);
                        } else {
                          // replace existing transaction by id
                          await db.into(db.transactions).insert(companion, mode: InsertMode.replace);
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
