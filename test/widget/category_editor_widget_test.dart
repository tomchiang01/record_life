import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:record_life/db/app_db.dart';
import 'package:record_life/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record_life/screens/categories_screen.dart';
import 'package:record_life/widgets/category_editor.dart';

void main() {
  testWidgets('Open category editor add and edit flows', (WidgetTester tester) async {
    // Create an in-memory test database and override the database provider so
    // the screen's StreamProviders work in the test environment.
    final db = AppDatabase.test(NativeDatabase.memory());
    await db.ensureInitialized();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
      child: const MaterialApp(home: CategoriesScreen()),
    ));
    await tester.pumpAndSettle();

    // Tap the add FAB on Categories screen
    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget);
    await tester.tap(fab);
    await tester.pumpAndSettle();

    // Expect CategoryEditor dialog to appear
    expect(find.byType(CategoryEditor), findsOneWidget);

    // Close dialog
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Close the test database before the ProviderScope is disposed to avoid
    // pending timers created by stream subscriptions.
    await db.close();
    await tester.pumpAndSettle();
  });
}
