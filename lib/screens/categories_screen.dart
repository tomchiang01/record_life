import 'package:flutter/material.dart';
// removed unused import: drift Value
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers.dart';
import '../db/app_db.dart';
import '../utils/category_meta.dart';
import '../widgets/category_editor.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catsAsync = ref.watch(categoriesStreamProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: catsAsync.when(
        data: (list) {
          if (list.isEmpty) return const Center(child: Text('No categories'));
           return ListView.separated(
             itemCount: list.length,
             separatorBuilder: (_, __) => const Divider(height: 1),
             itemBuilder: (context, i) {
                final c = list[i];
                final m = metaFor(c.name, iconKey: c.iconKey, colorHex: c.colorHex);
                return ListTile(
                  leading: Icon(m?.icon ?? Icons.label, color: m?.color),
                  title: Text(c.name),
                  subtitle: Text(c.type),
                  onTap: () => _editCategory(context, ref, c),
                );
             },
           );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCategory(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddCategory(BuildContext context, WidgetRef ref) {
    // open the category editor dialog for creation
    showDialog(
      context: context,
      builder: (ctx) => const CategoryEditor(),
    );
  }

  void _editCategory(BuildContext context, WidgetRef ref, Category c) async {
    final res = await showDialog(
      context: context,
      builder: (ctx) => CategoryEditor(category: c),
    );
    if (res is CategoryEditorResult) {
      // refresh or no-op (stream provider will update)
    }
  }
}
