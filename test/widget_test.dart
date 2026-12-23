import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/main.dart';
import 'package:my_expenses/store.dart';

import 'sample.dart';
import 'sms_parser_test.dart' as sms;

const _right = '1212';

Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final f in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(f['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _pin(WidgetTester t, String pin) async {
  for (final d in pin.split('')) {
    await t.tap(find.text(d));
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pumpAndSettle();
}

Future<void> _done(WidgetTester t, String title) async {
  await t.pumpAndSettle();
  expect(find.text(title), findsOneWidget);
  await t.tap(find.text('Done'));
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  await expectLater(
    find.byType(MyExpensesApp),
    matchesGoldenFile('screens/$name.png'),
  );
}

Future<Store> _start(WidgetTester t, {bool empty = false}) async {
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final store = empty
      ? Store(clock: () => DateTime(2026, 12, 23, 15))
      : await sampleStore();
  await t.pumpWidget(MyExpensesApp(store: store));
  await t.pumpAndSettle();
  return store;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('wrong PIN stays locked, right PIN opens', (t) async {
    await _start(t);
    await _shot(t, '01-pin');
    await _pin(t, '1111');
    expect(find.text('Recent'), findsNothing);
    await _pin(t, _right);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('638,500'), findsOneWidget);
    await _shot(t, '02-home');
  });

  testWidgets('five wrong PINs must wait', (t) async {
    await _start(t);
    for (var i = 0; i < 5; i++) {
      await _pin(t, '9999');
    }
    expect(find.textContaining('Try again in'), findsOneWidget);
    await t.pump(const Duration(seconds: 31));
    for (var i = 0; i < 31; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await _pin(t, _right);
    expect(find.text('Recent'), findsOneWidget);
  });

  testWidgets('PIN can be changed', (t) async {
    final store = await _start(t);
    await _pin(t, _right);
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    await t.tap(find.text('Change PIN'));
    await t.pumpAndSettle();
    await _pin(t, '9999');
    expect(find.text('Current PIN'), findsNothing);
    await _pin(t, _right);
    expect(find.text('New PIN'), findsOneWidget);
    await _shot(t, '13-new-pin');
    await _pin(t, '4680');
    await _pin(t, '4681');
    expect(store.isPin(_right), isTrue);
    await _pin(t, '4680');
    await _done(t, 'PIN changed');
    expect(find.text('Settings'), findsOneWidget);
    expect(store.isPin('4680'), isTrue);
    expect(store.isPin(_right), isFalse);
  });

  testWidgets('every tab opens', (t) async {
    await _start(t);
    await _pin(t, _right);
    await t.tap(find.text('Records'));
    await _shot(t, '06-records');
    await t.tap(find.text('Categories'));
    await _shot(t, '07-categories');
    await t.tap(find.text('Reports'));
    await _shot(t, '08-charts');
    await t.tap(find.text('Table'));
    await _shot(t, '09-table');
    await t.tap(find.text('Home'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Settings'));
    await _shot(t, '10-settings');
    await t.tap(find.text('Backup and restore'));
    await _shot(t, '14-backup');
  });

  testWidgets('pasted SMS is saved once', (t) async {
    final store = await _start(t, empty: true);
    await _pin(t, _right);
    await _shot(t, '11-empty');
    await t.tap(find.text('Paste SMS'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), sms.lipaAccepted);
    await t.pumpAndSettle();
    expect(find.text('83,000'), findsOneWidget);

    // Bila aina haihifadhi
    await t.tap(find.text('Save expense'));
    await t.pumpAndSettle();
    expect(store.entries, isEmpty);

    await t.ensureVisible(find.text('Food'));
    await t.tap(find.text('Food'));
    await _shot(t, '03-paste-sms');
    await t.tap(find.text('Save expense'));
    await _shot(t, '15-saved');
    await _done(t, 'Expense saved');
    expect(store.entries.single.total, 8300000);

    // SMS ya pili ya malipo hayo hayo
    await t.tap(find.text('Paste SMS'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), sms.lipaConfirmed);
    await t.pumpAndSettle();
    expect(find.text('Already saved'), findsOneWidget);
    await _shot(t, '04-already-saved');
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(store.entries.length, 1);
  });

  testWidgets('cash and income by hand', (t) async {
    final store = await _start(t, empty: true);
    await _pin(t, _right);
    await t.tap(find.text('Cash'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), '30000');
    await t.enterText(find.byType(TextField).at(1), 'Juma');
    await t.tap(find.text('Family'));
    await _shot(t, '05-cash');
    expect(find.text('30,000'), findsOneWidget);
    await t.tap(find.text('Save expense'));
    await _done(t, 'Expense saved');
    expect(store.entries.single.amount, 3000000);

    await t.tap(find.text('Income'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), '1200000');
    await t.tap(find.text('Salary'));
    await t.tap(find.text('Save income'));
    await _done(t, 'Income saved');
    expect(store.report(DateTime(2026, 12)).balance, 117000000);
  });

  testWidgets('delete all data asks first, then clears', (t) async {
    final store = await _start(t);
    await store.addCategory('Clothes');
    await _pin(t, _right);
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete all data'));
    await _shot(t, '16-delete-all');
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(store.entries, isNotEmpty);

    await t.tap(find.text('Delete all data'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await _done(t, 'All data deleted');
    expect(store.entries, isEmpty);
    expect(store.hasOwnCategories, isFalse);
    expect(store.isPin(_right), isTrue);
  });

  testWidgets('tapping a record shows its note, then edit and delete', (
    t,
  ) async {
    final store = await _start(t);
    final lunch = store.entries.firstWhere((e) => e.name == 'Lunch');
    await store.save(lunch.copyWith(note: 'With the team after training'));
    await _pin(t, _right);
    await t.tap(find.text('Lunch'));
    await _shot(t, '18-details');
    expect(find.text('With the team after training'), findsOneWidget);
    await t.tap(find.text('Edit'));
    await t.pumpAndSettle();
    expect(find.text('Edit expense'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();

    await t.tap(find.text('Records'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lunch'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(find.text('Delete record?'), findsOneWidget);
    await t.tap(find.text('Delete'));
    await _done(t, 'Record deleted');
    expect(find.text('Lunch'), findsNothing);
  });

  testWidgets('swipe deletes only after the modal', (t) async {
    final store = await _start(t);
    final count = store.entries.length;
    await _pin(t, _right);
    await t.tap(find.text('Records'));
    await t.pumpAndSettle();
    await t.drag(find.text('Lunch'), const Offset(-400, 0));
    await t.pumpAndSettle();
    expect(store.entries.length, count);
    await t.tap(find.text('Delete'));
    await _done(t, 'Record deleted');
    expect(store.entries.length, count - 1);
    expect(find.text('Lunch'), findsNothing);
  });

  testWidgets('the add button opens every form', (t) async {
    await _start(t);
    await _pin(t, _right);
    await t.tap(find.byTooltip('Add record'));
    await _shot(t, '17-add');
    await t.tap(find.text('New income'));
    await t.pumpAndSettle();
    expect(find.text('Save income'), findsOneWidget);
  });

  testWidgets('small phone with large text does not overflow', (t) async {
    await _start(t);
    t.view.physicalSize = const Size(640, 1136);
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    for (final d in _right.split('')) {
      await t.ensureVisible(find.text(d));
      await t.tap(find.text(d));
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pumpAndSettle();
    for (final tab in ['Records', 'Categories', 'Reports']) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Table'));
    await _shot(t, '12-small-phone');
  });
}
