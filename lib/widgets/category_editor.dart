import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value, InsertMode;
import '../db/app_db.dart';
import '../providers.dart';
import '../utils/category_meta.dart';

class CategoryEditorResult {
  final CategoriesCompanion entry;
  CategoryEditorResult(this.entry);
}

class CategoryEditor extends ConsumerStatefulWidget {
  final Category? category;
  const CategoryEditor({super.key, this.category});

  @override
  ConsumerState<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<CategoryEditor> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtl;
  String? _iconKey;
  String? _colorHex;
  String _type = 'expense';

  @override
  void initState() {
    super.initState();
    _nameCtl = TextEditingController(text: widget.category?.name ?? '');
    _iconKey = widget.category?.iconKey;
    _colorHex = widget.category?.colorHex;
    _type = widget.category?.type ?? 'expense';
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // defaultCategoryMeta used below to render choices
    return AlertDialog(
      title: Text(widget.category == null ? 'Add Category' : 'Edit Category'),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(controller: _nameCtl, decoration: const InputDecoration(labelText: 'Name'), validator: (s) => (s == null || s.trim().isEmpty) ? 'Enter a name' : null),
                const SizedBox(height: 12),
                // Category type selector (expense / income)
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'expense', child: Text('Expense')),
                    DropdownMenuItem(value: 'income', child: Text('Income')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _type = v);
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: defaultCategoryMeta.map((m) {
                    final selected = _iconKey == null ? false : _iconKey == _keyForIcon(m.icon);
                    return ChoiceChip(
                      label: Row(children: [Icon(m.icon, size: 16), const SizedBox(width: 6), Text(m.name)]),
                      selected: selected,
                      onSelected: (_) => setState(() => _iconKey = _keyForIcon(m.icon)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  const Text('Color: '),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: _colorHex ?? '',
                      decoration: const InputDecoration(hintText: '#RRGGBB'),
                      onChanged: (v) => _colorHex = v,
                      validator: (s) {
                        if (s == null || s.isEmpty) return null;
                        final hex = s.startsWith('#') ? s.substring(1) : s;
                        if (hex.length != 6 || int.tryParse(hex, radix: 16) == null) return 'Enter a valid hex like #RRGGBB';
                        return null;
                      },
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        if (widget.category != null)
          TextButton(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete category'),
                  content: const Text('Are you sure you want to delete this category? Transactions referencing it will be left unchanged.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
                  ],
                ),
              );
              if (confirm != true) return;
              final db = ref.read(databaseProvider);
              // Safe delete: nullify categoryId on transactions that reference this category
              await (db.update(db.transactions)..where((t) => t.categoryId.equals(widget.category!.id))).write(TransactionsCompanion(categoryId: const Value(null)));
              await (db.delete(db.categories)..where((t) => t.id.equals(widget.category!.id))).go();
              if (!mounted) return;
              Navigator.of(context).pop();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ElevatedButton(onPressed: _save, child: const Text('Save'))
      ],
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    final db = ref.read(databaseProvider);
    final name = _nameCtl.text.trim();
    final companion = CategoriesCompanion(
      id: widget.category != null ? Value(widget.category!.id) : const Value.absent(),
      name: Value(name),
      type: Value(_type),
      iconKey: _iconKey == null ? const Value.absent() : Value(_iconKey!),
      colorHex: _colorHex == null || _colorHex!.isEmpty ? const Value.absent() : Value(_colorHex!),
    );
    await db.into(db.categories).insert(companion, mode: InsertMode.replace);
    if (!mounted) return;
    Navigator.of(context).pop(CategoryEditorResult(companion));
  }

  // derive a small key string for known icons
  String _keyForIcon(IconData icon) {
    // map by matching default meta list
    final found = defaultCategoryMeta.firstWhere((m) => m.icon == icon, orElse: () => defaultCategoryMeta.first);
    switch (found.name) {
      case 'Food':
        return 'restaurant';
      case 'Beverages':
        return 'local_cafe';
      case 'Transportation':
        return 'directions_car';
      case 'Shopping':
        return 'shopping_bag';
      case 'Entertainment':
        return 'movie';
      case 'Home':
        return 'home';
      case 'Electronics':
        return 'devices';
      case 'Medical':
        return 'local_hospital';
      case 'Other':
        return 'more_horiz';
      case 'Salary':
        return 'attach_money';
      default:
        return 'label';
    }
  }
}
