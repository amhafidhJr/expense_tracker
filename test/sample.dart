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
    );

final sampleEntries = [
  _e(1, 'Salary', 'salary', 1200000, 'SMS'),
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

Future<Store> sampleStore() async {
  final store = Store(clock: () => DateTime(2026, 12, 23, 15));
  for (final e in sampleEntries) {
    await store.save(e);
  }
  return store;
}
