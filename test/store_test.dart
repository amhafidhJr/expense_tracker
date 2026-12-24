import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/format.dart';
import 'package:my_expenses/models.dart';
import 'package:my_expenses/pdf_report.dart';
import 'package:my_expenses/period.dart';
import 'package:my_expenses/store.dart';

import 'sample.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('expenses'));
  tearDown(() => dir.delete(recursive: true));

  test('money format', () {
    expect(money(12844873), '128,448.73');
    expect(money(120000000), '1,200,000');
    expect(money(-5), '−0.05');
    expect(parseMoney('1,200.5'), 120050);
    expect(parseMoney('abc'), isNull);
    expect(parseMoney('1.234'), isNull);
  });

  test('report totals agree', () async {
    final store = await sampleStore();
    final r = store.report(Period.month(DateTime(2026, 12)));
    expect(r.received, 145000000);
    expect(r.spent, 81150000);
    expect(r.steps, [
      ('1–7', 43500000),
      ('8–14', 18200000),
      ('15–21', 17250000),
      ('22–31', 2200000),
    ]);
    expect(r.byCategory.fold(0, (s, c) => s + c.$2), r.spent);
    expect(r.byCategory.first.$1.name, 'Rent');
  });

  test('fee counts as spending', () async {
    final store = Store();
    await store.save(
      Entry(
        id: '1',
        income: false,
        amount: 6400000,
        fee: 50000,
        name: 'Shop',
        categoryId: 'food',
        date: DateTime(2026, 12, 1),
      ),
    );
    expect(store.report(Period.month(DateTime(2026, 12))).spent, 6450000);
  });

  test('records survive a restart', () async {
    final a = Store(dir: dir);
    for (final e in sampleEntries) {
      a.save(e);
    }
    await a.addCategory('Clothes');
    final b = Store(dir: dir);
    await b.load();
    expect(b.entries.length, sampleEntries.length);
    expect(b.categoryExists('clothes'), isTrue);
  });

  test('new PIN survives a restart and stays out of backups', () async {
    final a = Store(dir: dir);
    expect(a.isPin('1212'), isTrue);
    await a.setPin('4680');
    final b = Store(dir: dir);
    await b.load();
    expect(b.isPin('4680'), isTrue);
    expect(b.exportJson().contains('4680'), isFalse);
  });

  test('delete all leaves nothing on the phone except the PIN', () async {
    final a = Store(dir: dir);
    await a.setPin('4680');
    await a.setLockMinutes(5);
    for (final e in sampleEntries) {
      a.save(e);
    }
    await a.addCategory('Clothes');
    await a.createBackup();
    await a.deleteAll(backups: false);
    expect(a.backups, hasLength(1));
    await a.deleteAll(backups: true);
    expect(a.backups, isEmpty);
    await for (final f in dir.list(recursive: true)) {
      if (f is File) {
        expect(await f.readAsString(), isNot(contains('City Supermarket')));
      }
    }
    final b = Store(dir: dir);
    await b.load();
    expect(b.entries, isEmpty);
    expect(b.hasOwnCategories, isFalse);
    expect(b.isPin('4680'), isTrue);
    expect(b.lockMinutes, 5);
  });

  test('loans never change what I received or spent', () async {
    final store = await sampleStore();
    final before = store.report(Period.month(DateTime(2026, 12)));
    for (final l in sampleLoans) {
      await store.saveLoan(l);
    }
    final after = store.report(Period.month(DateTime(2026, 12)));
    expect(after.received, before.received);
    expect(after.spent, before.spent);
    expect(store.loansLeft(given: true), 11000000);
    expect(store.loansLeft(given: false), 15000000);
    expect(sampleLoans[1].isLate(DateTime(2026, 12, 31, 20)), isFalse);
    expect(sampleLoans[1].isLate(DateTime(2027, 1, 1)), isTrue);
  });

  test('loans survive a restart, backup and old backups', () async {
    final a = Store(dir: dir);
    for (final l in sampleLoans) {
      await a.saveLoan(l);
    }
    final b = Store(dir: dir);
    await b.load();
    expect(b.loans.length, sampleLoans.length);
    expect(b.findLoan('l-juma')!.left, 6000000);
    expect(b.findLoan('l-juma')!.payments.length, 2);
    final text = b.exportJson();
    await b.deleteAll(backups: false);
    expect(b.loans, isEmpty);
    await b.restore(text);
    expect(b.loansLeft(given: true), 11000000);
    // Backup ya toleo la zamani haina mikopo
    final old = Store.readJson(
      '{"app":"my_expenses","categories":[],"entries":[]}',
    );
    expect(old.loans, isEmpty);
  });

  test('to pay counts only after paying', () async {
    final store = await sampleStore();
    for (final t in sampleToPay) {
      await store.saveToPay(t);
    }
    expect(store.toPay.map((t) => t.id), ['t1', 't2', 't3', 't4']);
    final month = Period.month(DateTime(2026, 12));
    final before = store.report(month).spent;
    Entry paid(ToPay t) => Entry(
      id: 'paid-${t.id}',
      income: false,
      amount: t.amount,
      name: t.name,
      categoryId: t.categoryId,
      date: store.now,
    );
    await store.payItem(store.toPay[0], paid(store.toPay[0]));
    expect(store.report(month).spent, before + 3500000);
    expect(store.toPay.length, 3);
    // Cha kila mwezi kinabaki, tarehe inasogea
    await store.payItem(store.toPay[0], paid(store.toPay[0]));
    expect(store.toPay.length, 3);
    expect(
      store.toPay.firstWhere((t) => t.id == 't2').due,
      DateTime(2027, 2, 2),
    );
    await store.deleteCategory('family');
    expect(
      store.toPay.firstWhere((t) => t.id == 't3').categoryId,
      otherExpense,
    );
    final back = Store.readJson(store.exportJson());
    expect(back.toPay.length, 3);
    expect(back.toPay.firstWhere((t) => t.id == 't2').monthlyDay, 2);
  });

  test('day 31 returns after a short month', () {
    var t = ToPay(
      id: 'a',
      name: 'Rent',
      categoryId: 'rent',
      due: DateTime(2027, 1, 31),
      monthlyDay: 31,
    );
    t = t.nextMonth(DateTime(2027, 1, 31));
    expect(t.due, DateTime(2027, 2, 28));
    t = t.nextMonth(DateTime(2027, 2, 28));
    expect(t.due, DateTime(2027, 3, 31));
    final dec = t.copyWith(due: DateTime(2027, 12, 31));
    expect(dec.nextMonth(DateTime(2027, 12, 31)).due, DateTime(2028, 1, 31));
  });

  test('money from: received, used, rename and loans', () async {
    final store = await sampleStore();
    final month = Period.month(DateTime(2026, 12));
    expect(store.sources.map((s) => s.$1), ['Extra work', 'TRA']);
    var tra = store.sourceReports(month).first;
    expect(tra.name, 'TRA');
    expect(tra.received, 120000000);
    expect(tra.used, 65950000);
    expect(tra.count, 8);
    expect(store.sourceReport('extra WORK', month).used, 14200000);
    expect(store.sourceReport(null, month).used, 1000000);

    // Mkopo niliotoa unahesabiwa kwenye chanzo, si kwenye Spent
    final spent = store.report(month).spent;
    await store.saveLoan(
      Loan(
        id: 'x',
        given: true,
        person: 'Juma',
        amount: 5000000,
        date: DateTime(2026, 12, 20),
        source: 'TRA',
      ),
    );
    expect(store.report(month).spent, spent);
    expect(store.sourceReport('TRA', month).used, 70950000);

    // Kubadilisha jina la mapato kunabadilisha kote
    final income = store.entries.firstWhere((e) => e.name == 'TRA');
    await store.save(income.copyWith(name: 'TRA salary'));
    tra = store.sourceReport('TRA salary', month);
    expect(tra.used, 70950000);
    expect(tra.loans.single.source, 'TRA salary');
    expect(store.sourceReport('TRA', month).count, 0);

    final back = Store.readJson(store.exportJson());
    expect(back.loans.single.source, 'TRA salary');
    expect(back.entries.where((e) => e.source == 'TRA salary').length, 8);

    // Mapato yakifutwa matumizi bado yanaonekana
    await store.delete(income.id);
    expect(store.sourceReports(month).last.used, 70950000);
  });

  test('payees and months', () async {
    final store = await sampleStore();
    for (final e in olderEntries) {
      await store.save(e);
    }
    final dec = Period.month(DateTime(2026, 12));
    expect(store.payees(period: dec).first.name, 'House rent');
    expect(store.payee('fuel', period: dec).total, 12000000);
    expect(store.payee('Fuel').total, 21000000);
    expect(store.payees(period: dec, categoryId: 'bills').map((p) => p.name), [
      'Electricity',
      'Water bill',
      'Airtime and data',
    ]);
    final months = store.compare(dec);
    expect(months.map((m) => m.period.from.month), [12, 11, 10]);
    expect(months[1].received, 120000000);
    expect(months[2].spent, 39000000);

    final bytes = await buildPayeePdf(
      store,
      store.payee('House rent'),
      'All time',
    );
    final out = File('test/screens/payee.pdf');
    await out.parent.create(recursive: true);
    await out.writeAsBytes(bytes);
    await File(
      'test/screens/report-months.pdf',
    ).writeAsBytes(await buildReportPdf(store, store.report(dec)));
  });

  test('a report of chosen dates', () async {
    final store = await sampleStore();
    for (final e in olderEntries) {
      await store.save(e);
    }
    // Siku ya mwisho nzima inahesabiwa, zilizo nje hazihesabiwi
    for (final (id, d) in [
      ('in', DateTime(2026, 12, 20, 23, 59)),
      ('late', DateTime(2026, 12, 21)),
      ('early', DateTime(2026, 12, 9, 23, 59)),
    ]) {
      await store.save(
        Entry(
          id: id,
          income: false,
          amount: 100,
          name: id,
          categoryId: 'food',
          date: d,
        ),
      );
    }
    final p = Period(DateTime(2026, 12, 20, 15), DateTime(2026, 12, 10));
    final r = store.report(p);
    final ids = r.entries.map((e) => e.id);
    expect(ids, contains('in'));
    expect(ids, isNot(contains('late')));
    expect(ids, isNot(contains('early')));
    expect(p.days, 11);
    expect(r.steps, hasLength(11));
    expect(r.steps.fold(0, (sum, s) => sum + s.$2), r.spent);
    expect(p.label(store.now), '10–20 Dec');
    expect(p.fullLabel, '10–20 Dec 2026');
    expect(store.payees(period: p).fold(0, (sum, x) => sum + x.total), r.spent);
    expect(store.compare(p), hasLength(1));

    final year = Period(DateTime(2026, 11, 28), store.now);
    expect(year.label(store.now), '28 Nov – 23 Dec');
    final whole = store.report(year);
    expect(whole.steps.fold(0, (sum, s) => sum + s.$2), whole.spent);
    expect(whole.steps.first.$1, '28–4');
    // Miezi iliyokatwa inajumlisha sawa na ripoti nzima
    final parts = store.compare(year);
    expect(parts.map((m) => m.period.label(store.now)), [
      '1–23 Dec',
      '28–30 Nov',
    ]);
    expect(parts.fold(0, (sum, m) => sum + m.spent), whole.spent);
    expect(Period(DateTime(2026, 12), DateTime(2026, 12, 31)).isMonth, isTrue);
    expect(
      Period(DateTime(2025, 12, 30), DateTime(2026, 1, 2)).label(store.now),
      '30 Dec 2025 – 2 Jan 2026',
    );
    expect(shortMoney(1250000), '13k');
    expect(shortMoney(150000), '1.5k');
    expect(shortMoney(120000000), '1.2M');
    await Directory('test/screens').create(recursive: true);
    await File(
      'test/screens/report-dates.pdf',
    ).writeAsBytes(await buildReportPdf(store, r));
  });

  test('paid item takes the SMS name, its title goes to the note', () {
    const item = ToPay(
      id: 'a',
      name: 'Internet bundle',
      categoryId: 'bills',
      note: 'For home',
    );
    expect(item.paidAs(), ('Internet bundle', 'For home'));
    expect(item.paidAs(who: 'John Mushi', account: '0712', typed: 'Dec'), (
      'John Mushi',
      'Internet bundle, Dec, For home, 0712',
    ));
    expect(item.paidAs(who: 'INTERNET BUNDLE').$2, 'For home');
  });

  test('data saved by the first version still opens', () async {
    await File('${dir.path}/data.json').writeAsString(
      '{"app":"my_expenses","version":1,"savedAt":"2026-12-23T15:00:00.000",'
      '"categories":[{"id":"food","name":"Food","icon":"food","income":false},'
      '{"id":"other","name":"Other","icon":"other","income":false},'
      '{"id":"other-income","name":"Other","icon":"other","income":true}],'
      '"entries":[{"id":"a","income":false,"amount":100000,"fee":0,'
      '"name":"Lunch","category":"food","method":"Cash",'
      '"date":"2026-12-22T10:00:00.000","note":"Old note"}]}',
    );
    await File('${dir.path}/pin.txt').writeAsString('4680');
    final store = Store(dir: dir);
    await store.load();
    expect(store.entries.single.note, 'Old note');
    expect(store.entries.single.source, isNull);
    expect(store.isPin('4680'), isTrue);
    // Hifadhi mpya haipotezi rekodi ya zamani
    await store.save(sampleEntries.first);
    final again = Store(dir: dir);
    await again.load();
    expect(again.entries.length, 2);
  });

  test('a damaged file falls back to the previous one', () async {
    final a = Store(dir: dir);
    await a.save(sampleEntries[0]);
    await a.save(sampleEntries[1]);
    await File('${dir.path}/data.json').writeAsString('{"app":');
    final b = Store(dir: dir);
    await b.load();
    expect(b.entries.length, 1);
  });

  test('backup and restore', () async {
    final a = Store(dir: dir);
    for (final e in sampleEntries) {
      a.save(e);
    }
    final file = await a.createBackup();
    final text = await file!.readAsString();
    await a.delete(sampleEntries.first.id);
    await a.restore(text);
    expect(a.entries.length, sampleEntries.length);
    expect(() => Store.readJson('{"app":"x"}'), throwsFormatException);
    expect(() => Store.readJson('[]'), throwsFormatException);
    expect(a.restore('junk'), throwsFormatException);
    expect(a.entries.length, sampleEntries.length);
  });

  test('notes survive a restart and a backup', () async {
    final a = Store(dir: dir);
    for (final n in sampleNotes) {
      await a.saveNote(n);
    }
    final b = Store(dir: dir);
    await b.load();
    expect(b.notes.map((n) => n.id), ['n1', 'n3', 'n2', 'n4', 'n5']);
    expect(b.notes.first.content, sampleNotes.first.content);
    expect(
      b.notes[1].plainText,
      'Shopping list\n☑ Rice, 10 kg\n☐ Cooking oil\n☐ Sugar\n☐ Soap',
    );
    expect(b.notes.where((n) => n.matches('ZANZIBAR')), hasLength(1));
    final text = b.exportJson();
    await b.deleteAll(backups: false);
    expect(b.notes, isEmpty);
    await b.restore(text);
    expect(b.notes, hasLength(5));
    expect(
      Store.readJson(
        '{"app":"my_expenses","categories":[],"entries":[]}',
      ).notes,
      isEmpty,
    );
  });

  test('receipts go into the backup and come back', () async {
    final a = Store(dir: dir);
    final before = await File('test/receipt.jpg').readAsBytes();
    final one = a.addPhoto('test/receipt.jpg');
    final two = a.addPhoto('test/receipt.jpg');
    final three = a.addPhoto('test/receipt.jpg');
    final left = a.addPhoto('test/receipt.jpg');
    await a.save(sampleEntries[1].copyWith(photos: [one]));
    await a.saveLoan(
      Loan(
        id: 'l',
        given: true,
        person: 'Asha',
        amount: 500,
        date: DateTime(2026, 12, 1),
        photos: [two],
        payments: [
          LoanPayment(
            id: 'p',
            amount: 100,
            date: DateTime(2026, 12, 2),
            photos: [three],
          ),
        ],
      ),
    );
    final file = (await a.createBackup())!;
    expect(file.path, endsWith('.zip'));
    // Nakala nje ya app, kama mtumiaji angefanya
    final copy = await file.copy('${dir.path}/copy.zip');
    await a.deleteAll(backups: true);
    expect(await a.photo(one).exists(), isFalse);

    await a.restoreFile(copy);
    final b = Store(dir: dir);
    await b.load();
    expect(b.entries.single.photos, [one]);
    expect(b.loans.single.payments.single.photos, [three]);
    for (final name in [one, two, three]) {
      expect(await b.photo(name).readAsBytes(), before);
    }
    expect(await b.photo(left).exists(), isFalse);
  });

  test('pictures nobody uses are removed at the next start', () async {
    final a = Store(dir: dir);
    final keep = a.addPhoto('test/receipt.jpg');
    final drop = a.addPhoto('test/receipt.jpg');
    await a.save(sampleEntries[1].copyWith(photos: [keep]));
    final b = Store(dir: dir);
    await b.load();
    expect(await b.photo(keep).exists(), isTrue);
    expect(await b.photo(drop).exists(), isFalse);
  });

  test(
    'only three backups with pictures stay, oldest can be restored',
    () async {
      var day = 0;
      final a = Store(dir: dir, clock: () => DateTime(2026, 12, ++day));
      final name = a.addPhoto('test/receipt.jpg');
      await a.save(sampleEntries[1].copyWith(photos: [name]));
      for (var i = 0; i < 5; i++) {
        await a.createBackup();
      }
      expect(a.backups, hasLength(3));
      // Ya zamani zaidi inaondolewa wakati wa kurejesha, lakini data inafika
      await a.save(sampleEntries[2]);
      await a.restoreFile(a.backups.last.file);
      expect(a.entries, hasLength(1));
      expect(await a.photo(name).exists(), isTrue);
    },
  );

  test('old my-expenses backup file still works', () async {
    final file = File('${dir.path}/backups/my-expenses-2026-12-23-150000.json');
    await file.create(recursive: true);
    await file.writeAsString(
      '{"app":"my_expenses","version":1,"categories":[],"entries":['
      '{"id":"a","income":false,"amount":500,"name":"Fuel",'
      '"category":"other","date":"2026-12-01T10:00:00.000"}]}',
    );
    final a = Store(dir: dir);
    await a.load();
    expect(a.backups, hasLength(1));
    await a.restoreFile(a.backups.single.file);
    expect(a.entries.single.name, 'Fuel');
    expect(a.entries.single.photos, isEmpty);
    final other = File('${dir.path}/other.zip');
    await other.writeAsBytes([0x50, 0x4B, 1, 2, 3]);
    await expectLater(a.restoreFile(other), throwsA(anything));
    expect(a.entries, hasLength(1));
  });

  test('deleting a category keeps its records', () async {
    final store = await sampleStore();
    await store.deleteCategory('food');
    final r = store.report(Period.month(DateTime(2026, 12)));
    expect(r.spent, 81150000);
    expect(r.byCategory.any((c) => c.$1.id == otherExpense), isTrue);
  });

  test('printed report is made, also with many records', () async {
    final store = await sampleStore();
    for (var i = 0; i < 150; i++) {
      await store.save(
        Entry(
          id: 'x$i',
          income: false,
          amount: 100000,
          name: 'Item $i',
          categoryId: 'food',
          date: DateTime(2026, 12, 20),
        ),
      );
    }
    final bytes = await buildReportPdf(
      store,
      store.report(Period.month(DateTime(2026, 12))),
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    final out = File('test/screens/report.pdf');
    await out.parent.create(recursive: true);
    final small = await sampleStore();
    await out.writeAsBytes(
      await buildReportPdf(
        small,
        small.report(Period.month(DateTime(2026, 12))),
      ),
    );
  });
}
