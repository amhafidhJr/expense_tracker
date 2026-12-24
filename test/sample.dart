import 'dart:io';

import 'package:my_expenses/models.dart';
import 'package:my_expenses/store.dart';

Entry _e(int day, String name, String category, int shillings, String method) =>
    Entry(
      id: 's${day.toString().padLeft(2, '0')}',
      income: category == 'salary' || category == 'work',
      amount: shillings * 100,
      name: name,
      categoryId: category,
      method: method,
      date: DateTime(2026, 12, day, 10),
      source: switch (name) {
        'TRA' || 'Extra work' || 'Airtime and data' => null,
        'Mama' || 'Juma' || 'Lunch' => 'Extra work',
        _ => 'TRA',
      },
    );

final sampleEntries = [
  _e(1, 'TRA', 'salary', 1200000, 'SMS'),
  _e(2, 'House rent', 'rent', 300000, 'SMS'),
  _e(3, 'Electricity', 'bills', 50000, 'SMS'),
  _e(5, 'Market', 'food', 85000, 'Cash'),
  _e(8, 'Fuel', 'transport', 60000, 'SMS'),
  _e(10, 'Mama', 'family', 100000, 'SMS'),
  _e(12, 'Extra work', 'work', 250000, 'SMS'),
  _e(14, 'Water bill', 'bills', 22000, 'SMS'),
  _e(15, 'City Supermarket', 'food', 64500, 'SMS'),
  _e(17, 'Pharmacy', 'health', 18000, 'SMS'),
  _e(19, 'Fuel', 'transport', 60000, 'SMS'),
  _e(21, 'Juma', 'family', 30000, 'Cash'),
  _e(22, 'Lunch', 'food', 12000, 'Cash'),
  _e(23, 'Airtime and data', 'bills', 10000, 'SMS'),
];

Future<Store> sampleStore({Directory? photoDir}) async {
  final store = Store(
    photoDir: photoDir,
    clock: () => DateTime(2026, 12, 23, 15),
  );
  for (final e in sampleEntries) {
    await store.save(e);
  }
  return store;
}

final sampleLoans = [
  Loan(
    id: 'l-asha',
    given: true,
    person: 'Asha',
    amount: 5000000,
    date: DateTime(2026, 12, 18, 10),
  ),
  Loan(
    id: 'l-juma',
    given: true,
    person: 'Juma',
    amount: 10000000,
    date: DateTime(2026, 12, 5, 10),
    due: DateTime(2026, 12, 31),
    method: 'Mobile money',
    note: 'For school fees',
    payments: [
      LoanPayment(id: 'p2', amount: 1500000, date: DateTime(2026, 12, 20)),
      LoanPayment(
        id: 'p1',
        amount: 2500000,
        date: DateTime(2026, 12, 12),
        method: 'Mobile money',
      ),
    ],
  ),
  Loan(
    id: 'l-bakari',
    given: false,
    person: 'Bakari',
    amount: 20000000,
    date: DateTime(2026, 12, 1, 10),
    due: DateTime(2027, 1, 15),
    method: 'Bank',
    payments: [
      LoanPayment(
        id: 'p3',
        amount: 5000000,
        date: DateTime(2026, 12, 15),
        method: 'Bank',
      ),
    ],
  ),
  Loan(
    id: 'l-neema',
    given: true,
    person: 'Neema',
    amount: 3000000,
    date: DateTime(2026, 11, 20),
    payments: [
      LoanPayment(id: 'p4', amount: 3000000, date: DateTime(2026, 12, 2)),
    ],
  ),
];

final sampleToPay = [
  const ToPay(id: 't4', name: 'New shoes', categoryId: 'other'),
  ToPay(
    id: 't3',
    name: 'School fees',
    categoryId: 'family',
    amount: 10000000,
    due: DateTime(2027, 1, 10),
  ),
  ToPay(
    id: 't2',
    name: 'January rent',
    categoryId: 'rent',
    amount: 30000000,
    due: DateTime(2027, 1, 2),
    monthlyDay: 2,
  ),
  ToPay(
    id: 't1',
    name: 'Internet bundle',
    categoryId: 'bills',
    amount: 3500000,
    due: DateTime(2026, 12, 20),
  ),
];

Entry _old(int month, String name, String category, int shillings) => Entry(
  id: 'o$month$name',
  income: category == 'salary',
  amount: shillings * 100,
  name: name,
  categoryId: category,
  date: DateTime(2026, month, 3, 9),
  source: category == 'salary' ? null : 'TRA',
);

final olderEntries = [
  _old(11, 'TRA', 'salary', 1200000),
  _old(11, 'House rent', 'rent', 300000),
  _old(11, 'Mama', 'family', 150000),
  _old(10, 'TRA', 'salary', 1150000),
  _old(10, 'House rent', 'rent', 300000),
  _old(10, 'Fuel', 'transport', 90000),
];

Map<String, dynamic> _tick(bool done) => {
  'insert': '\n',
  'attributes': {'list': done ? 'checked' : 'unchecked'},
};

List<dynamic> _list(List<(String, bool)> items) => [
  for (final (text, done) in items) ...[
    {'insert': text},
    _tick(done),
  ],
];

const _heading = {
  'insert': '\n',
  'attributes': {'header': 2},
};
const _bullet = {
  'insert': '\n',
  'attributes': {'list': 'bullet'},
};

final sampleNotes = [
  Note(
    id: 'n1',
    changed: DateTime(2026, 12, 23, 9, 20),
    title: 'Plans for 2027',
    group: 'Plans',
    pinned: true,
    content: [
      {'insert': 'House'},
      _heading,
      ..._list([
        ('Finish the roof', false),
        ('Paint two rooms', false),
        ('Pay the builder deposit', true),
      ]),
      {'insert': 'The builder said '},
      {
        'insert': '1,500,000',
        'attributes': {'bold': true},
      },
      {'insert': ' for the roof. '},
      {
        'insert': 'Ask for a receipt every time.',
        'attributes': {'italic': true},
      },
      {'insert': '\nFamily'},
      _heading,
      {'insert': 'School fees before 10 January'},
      _bullet,
      {'insert': 'Trip to Zanzibar in July'},
      _bullet,
    ],
  ),
  Note(
    id: 'n3',
    changed: DateTime(2026, 12, 23, 8),
    title: 'Shopping list',
    group: 'Shopping',
    content: _list([
      ('Rice, 10 kg', true),
      ('Cooking oil', false),
      ('Sugar', false),
      ('Soap', false),
    ]),
  ),
  Note(
    id: 'n2',
    changed: DateTime(2026, 12, 22, 18),
    title: 'Meeting with builder',
    group: 'Work',
    content: [
      {'insert': 'He will send the price for iron sheets on Monday.\n'},
    ],
  ),
  Note(
    id: 'n4',
    changed: DateTime(2026, 12, 20),
    title: 'Business idea',
    group: 'Plans',
    content: [
      {'insert': 'Start small, two items first. Check at Kariakoo.\n'},
    ],
  ),
  Note(
    id: 'n5',
    changed: DateTime(2026, 12, 18),
    title: 'Car service',
    content: [
      {'insert': 'Next service at 85,000 km\n'},
    ],
  ),
];
