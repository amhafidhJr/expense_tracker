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

Future<void> _choose(WidgetTester t, String source) async {
  await t.ensureVisible(find.byTooltip('Paid from'));
  await t.tap(find.byTooltip('Paid from'));
  await t.pumpAndSettle();
  await t.tap(find.text(source).last);
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  await expectLater(
    find.byType(MyExpensesApp),
    matchesGoldenFile('screens/$name.png'),
  );
}

Future<Store> _start(
  WidgetTester t, {
  bool empty = false,
  bool loans = false,
  bool toPay = false,
}) async {
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final store = empty
      ? Store(clock: () => DateTime(2026, 12, 23, 15))
      : await sampleStore();
  if (toPay) {
    for (final p in sampleToPay) {
      await store.saveToPay(p);
    }
  }
  if (loans) {
    for (final l in sampleLoans) {
      await store.saveLoan(l);
    }
  }
  await t.pumpWidget(MyExpensesApp(store: store));
  await t.pumpAndSettle();
  return store;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('wrong PIN stays locked, right PIN opens', (t) async {
    await _start(t, loans: true, toPay: true);
    await _shot(t, '01-pin');
    await _pin(t, '1111');
    expect(find.text('Recent'), findsNothing);
    await _pin(t, _right);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('1,450,000'), findsOneWidget);
    expect(find.text('811,500'), findsOneWidget);
    expect(find.text('638,500'), findsNothing);
    expect(find.text('37%'), findsOneWidget);
    expect(find.text('110,000'), findsOneWidget);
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
    await t.tap(find.text('Reports'));
    await _shot(t, '08-charts');
    await t.tap(find.text('Table'));
    await _shot(t, '09-table');
    await t.tap(find.text('Home'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Settings'));
    await _shot(t, '10-settings');
    await t.tap(find.text('Categories'));
    await _shot(t, '07-categories');
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    await t.tap(find.text('Backup and restore'));
    await _shot(t, '14-backup');
  });

  testWidgets('pasted SMS is saved once', (t) async {
    final store = await _start(t, empty: true);
    await _pin(t, _right);
    await _shot(t, '11-empty');
    await t.tap(find.text('SMS'));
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
    await t.ensureVisible(find.byType(TextField).last);
    await t.enterText(find.byType(TextField).last, 'Food for the guests');
    await _shot(t, '03-paste-sms');
    await t.tap(find.text('Save expense'));
    await _shot(t, '15-saved');
    await _done(t, 'Expense saved');
    expect(store.entries.single.total, 8300000);
    expect(store.entries.single.note, 'Food for the guests, 51200000');

    // SMS ya pili ya malipo hayo hayo
    await t.tap(find.text('SMS'));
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
    expect(store.report(DateTime(2026, 12)).received, 120000000);
    expect(store.report(DateTime(2026, 12)).spent, 3000000);
  });

  testWidgets('give a loan by hand, then get paid in parts', (t) async {
    final store = await _start(t, empty: true);
    await _pin(t, _right);
    await t.tap(find.text('Loan'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), '100000');
    await t.tap(find.text('Save loan'));
    await t.pumpAndSettle();
    expect(find.text('Write the name of the person'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(1), 'Juma');
    await t.tap(find.text('Mobile money'));
    await _shot(t, '20-new-loan');
    await t.tap(find.text('Save loan'));
    await _done(t, 'Loan saved');
    expect(store.loans.single.given, isTrue);
    expect(store.report(DateTime(2026, 12)).spent, 0);

    await t.tap(find.text('Loans'));
    await t.pumpAndSettle();
    await t.tap(find.text('Juma'));
    await t.pumpAndSettle();
    await t.tap(find.text('Add payment'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '150000');
    await t.tap(find.text('Save payment'));
    await t.pumpAndSettle();
    expect(find.text('Only 100,000 is left'), findsOneWidget);
    await t.enterText(find.byType(TextField), '40000');
    await _shot(t, '21-payment');
    await t.tap(find.text('Save payment'));
    await _done(t, 'Payment saved');
    expect(store.loans.single.left, 6000000);
    await t.tap(find.text('Add payment'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save payment'));
    await _done(t, 'Loan fully paid');
    expect(store.loans.single.done, isTrue);
    expect(find.text('Add payment'), findsNothing);
    expect(store.report(DateTime(2026, 12)).received, 0);
  });

  testWidgets('loan screens, delete payment and loan', (t) async {
    final store = await _start(t, loans: true);
    await _pin(t, _right);
    await t.tap(find.text('Loans'));
    await _shot(t, '19-loans');
    await t.tap(find.text('Juma'));
    await _shot(t, '22-loan-details');
    await t.tap(find.byTooltip('Delete payment').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await _done(t, 'Payment deleted');
    expect(store.findLoan('l-juma')!.left, 7500000);
    await t.tap(find.byTooltip('Delete loan'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await _done(t, 'Loan deleted');
    expect(store.findLoan('l-juma'), isNull);
    expect(find.text('I borrowed'), findsOneWidget);
  });

  testWidgets('SMS can be a loan and a payment', (t) async {
    final store = await _start(t, empty: true);
    await _pin(t, _right);
    Future<void> paste(String text) async {
      await t.tap(find.text('SMS'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), text);
      await t.pumpAndSettle();
    }

    await paste(sms.sentAccepted.replaceFirst(': FREE', ': TZS 1,500.00'));
    expect(find.text('Paying back my loan'), findsNothing);
    await t.ensureVisible(find.text('Loan I gave'));
    await t.tap(find.text('Loan I gave'));
    await t.ensureVisible(find.byType(TextField).last);
    await t.enterText(find.byType(TextField).last, 'For his shop');
    await _shot(t, '23-sms-loan');
    await t.tap(find.text('Save loan'));
    await _done(t, 'Loan saved');
    expect(store.loans.single.person, 'Daudi Moshi');
    expect(store.loans.single.amount, 43300000);
    expect(store.loans.single.note, startsWith('For his shop, '));
    // Makato tu ndiyo matumizi
    expect(store.report(DateTime(2026, 12)).spent, 150000);

    await paste(sms.sentConfirmed);
    expect(find.text('Already saved'), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();

    await paste(sms.received);
    await t.ensureVisible(find.text('Paid back to me'));
    await t.tap(find.text('Paid back to me'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save payment'));
    await _done(t, 'Payment saved');
    expect(store.loans.single.left, 33300000);
    expect(store.report(DateTime(2026, 12)).received, 0);
  });

  testWidgets('tick asks, not yet keeps it, paid records it', (t) async {
    final store = await _start(t, toPay: true);
    final count = store.entries.length;
    await _pin(t, _right);
    await t.tap(find.text('See all 4'));
    await _shot(t, '24-to-pay');
    Finder box(String name) => find.bySemanticsLabel('Paid $name');
    final semantics = t.ensureSemantics();
    await t.tap(box('Internet bundle'));
    await _shot(t, '25-did-you-pay');
    await t.tap(find.text('Not yet'));
    await t.pumpAndSettle();
    expect(store.entries.length, count);
    expect(store.toPay.length, 4);

    await t.tap(box('Internet bundle'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '36000');
    await t.tap(find.text('Mobile money'));
    await t.tap(find.text('Yes, paid'));
    await t.pumpAndSettle();
    expect(find.text('Choose where the money came from'), findsOneWidget);
    await _choose(t, 'TRA');
    await t.tap(find.text('Yes, paid'));
    await _done(t, 'Expense saved');
    expect(store.entries.first.source, 'TRA');
    expect(find.text('Internet bundle'), findsNothing);
    expect(store.entries.first.amount, 3600000);
    expect(store.entries.first.method, 'Mobile money');

    // Bila kiasi haiwezi kurekodiwa
    await t.tap(box('New shoes'));
    await t.pumpAndSettle();
    await t.tap(find.text('Yes, paid'));
    await t.pumpAndSettle();
    expect(find.text('Write the amount you paid'), findsOneWidget);
    await t.tap(find.text('Not yet'));
    await t.pumpAndSettle();
    expect(store.entries.length, count + 1);
    semantics.dispose();
  });

  testWidgets('tick, mobile money, paste the SMS', (t) async {
    final store = await _start(t, toPay: true);
    await _pin(t, _right);
    final semantics = t.ensureSemantics();
    await t.tap(find.bySemanticsLabel('Paid Internet bundle'));
    await t.pumpAndSettle();
    expect(find.text('Payment SMS'), findsNothing);
    await t.tap(find.text('Mobile money'));
    await t.pumpAndSettle();
    expect(find.text('Payment SMS'), findsOneWidget);

    // SMS ya kupokea haikubaliki
    await t.enterText(find.byType(TextField).first, sms.received);
    await t.pumpAndSettle();
    expect(find.text('This SMS is for money you received'), findsOneWidget);
    await _choose(t, 'TRA');
    await t.tap(find.text('Yes, paid'));
    await t.pumpAndSettle();
    expect(store.toPay.length, 4);

    await t.enterText(
      find.byType(TextField).first,
      sms.lipaAccepted.replaceFirst('is FREE', 'is TZS 500.00'),
    );
    await t.pumpAndSettle();
    expect(find.text('83,000'), findsOneWidget);
    await _shot(t, '34-tick-sms');
    await t.tap(find.text('Yes, paid'));
    await _done(t, 'Expense saved');
    final e = store.findByRef('12231726C6')!;
    expect(e.name, 'Internet bundle');
    expect(e.method, 'Mobile money');
    expect(e.total, 8350000);
    expect(e.source, 'TRA');
    expect(e.date, DateTime(2026, 12, 23, 14, 25, 16));
    expect(store.toPay.length, 3);

    // SMS hiyo hiyo haiwezi kulipa kitu kingine
    await t.tap(find.bySemanticsLabel('Paid January rent'));
    await t.pumpAndSettle();
    await t.tap(find.text('Bank'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, sms.lipaConfirmed);
    await t.pumpAndSettle();
    expect(find.text('This SMS is already saved'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('months side by side and reports of who was paid', (t) async {
    final store = await _start(t);
    for (final e in olderEntries) {
      await store.save(e);
    }
    await _pin(t, _right);
    await t.tap(find.text('Reports'));
    await _shot(t, '35-months-chart');
    expect(find.text('Month by month'), findsOneWidget);
    await t.tap(find.text('Table'));
    await _shot(t, '36-months-table');
    await t.tap(find.text('Paid to'));
    await _shot(t, '37-paid-to');
    await t.tap(find.text('All time'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Rent'));
    await t.pumpAndSettle();
    await t.tap(find.text('Rent'));
    await _shot(t, '38-paid-to-rent');
    expect(find.text('Fuel'), findsNothing);
    await t.tap(find.text('House rent'));
    await _shot(t, '39-house-rent');
    expect(find.text('900,000'), findsOneWidget);
  });

  testWidgets('add to the list, then pay it by SMS', (t) async {
    final store = await _start(t, empty: true);
    await _pin(t, _right);
    await t.tap(find.text('Add something to pay'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), '83000');
    await t.enterText(find.byType(TextField).at(1), 'Shop');
    await t.tap(find.text('Food'));
    await t.ensureVisible(find.text('Every month'));
    await t.tap(find.text('Every month'));
    await _shot(t, '26-add-to-list');
    await t.tap(find.text('Save'));
    await _done(t, 'Added to your list');
    expect(store.toPay.single.monthlyDay, 23);
    expect(store.entries, isEmpty);

    await t.tap(find.text('SMS'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), sms.lipaAccepted);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('From my to pay list'));
    await t.tap(find.text('From my to pay list'));
    await _shot(t, '27-sms-to-pay');
    await t.tap(find.text('Save expense'));
    await _done(t, 'Expense saved');
    expect(store.entries.single.name, 'Shop');
    expect(store.entries.single.ref, '12231726C6');
    expect(store.toPay.single.due, DateTime(2027, 1, 23));
  });

  testWidgets('cash asks where the money came from', (t) async {
    final store = await _start(t);
    await _pin(t, _right);
    await t.tap(find.text('Cash'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), '1000');
    await t.enterText(find.byType(TextField).at(1), 'Water');
    await t.tap(find.text('Food'));
    await t.tap(find.text('Save expense'));
    await t.pumpAndSettle();
    expect(find.text('Choose where the money came from'), findsOneWidget);
    await t.tap(find.byTooltip('Paid from'));
    await _shot(t, '28-choose-source');
    await t.tap(find.text('TRA'));
    await _shot(t, '29-cash-source');
    await t.tap(find.text('Save expense'));
    await _done(t, 'Expense saved');
    expect(store.entries.first.source, 'TRA');

    await t.tap(find.text('Reports'));
    await t.pumpAndSettle();
    await t.tap(find.text('Money from'));
    await _shot(t, '30-money-from');
    expect(find.text('660,500'), findsOneWidget);
    await t.tap(find.text('TRA'));
    await _shot(t, '31-tra');
    expect(find.text('Water'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    await t.tap(find.text('Not chosen'));
    await t.pumpAndSettle();
    expect(find.text('Airtime and data'), findsOneWidget);
  });

  testWidgets('SMS asks where the money came from', (t) async {
    final store = await _start(t);
    await _pin(t, _right);
    await t.tap(find.text('SMS'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), sms.lipaAccepted);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Food'));
    await t.tap(find.text('Food'));
    await t.tap(find.text('Save expense'));
    await t.pumpAndSettle();
    expect(store.entries.any((e) => e.ref == '12231726C6'), isFalse);
    await _choose(t, 'Extra work');
    await _shot(t, '32-sms-source');
    await t.tap(find.text('Save expense'));
    await _done(t, 'Expense saved');
    expect(store.findByRef('12231726C6')!.source, 'Extra work');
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
    for (final tab in ['Records', 'Loans', 'Reports']) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Money from'));
    await _shot(t, '33-small-sources');
    await t.tap(find.text('Table'));
    await _shot(t, '12-small-phone');
  });
}
