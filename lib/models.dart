class Category {
  const Category(this.id, this.name, {this.icon = 'tag', this.income = false});

  final String id;
  final String name;
  final String icon;
  final bool income;

  Category rename(String name) =>
      Category(id, name, icon: icon, income: income);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'income': income,
  };

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    j['id'] as String,
    j['name'] as String,
    icon: j['icon'] as String? ?? 'tag',
    income: j['income'] as bool? ?? false,
  );
}

const otherExpense = 'other';
const otherIncome = 'other-income';

const defaultCategories = [
  Category('food', 'Food', icon: 'food'),
  Category('transport', 'Transport', icon: 'transport'),
  Category('bills', 'Bills', icon: 'bills'),
  Category('family', 'Family', icon: 'family'),
  Category('rent', 'Rent', icon: 'rent'),
  Category('health', 'Health', icon: 'health'),
  Category(otherExpense, 'Other', icon: 'other'),
  Category('salary', 'Salary', icon: 'salary', income: true),
  Category('work', 'Work', icon: 'work', income: true),
  Category('business', 'Business', icon: 'business', income: true),
  Category('gift', 'Gift', icon: 'gift', income: true),
  Category(otherIncome, 'Other', icon: 'other', income: true),
];

class Entry {
  const Entry({
    required this.id,
    required this.income,
    required this.amount,
    required this.name,
    required this.categoryId,
    required this.date,
    this.fee = 0,
    this.method = 'Cash',
    this.note = '',
    this.ref,
  });

  final String id;
  final bool income;
  final int amount;
  final int fee;
  final String name;
  final String categoryId;
  final String method;
  final DateTime date;
  final String note;
  final String? ref;

  // Makato yanahesabiwa kwenye matumizi tu
  int get total => income ? amount : amount + fee;

  Entry copyWith({
    int? amount,
    int? fee,
    String? name,
    String? categoryId,
    DateTime? date,
    String? note,
  }) => Entry(
    id: id,
    income: income,
    amount: amount ?? this.amount,
    fee: fee ?? this.fee,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    method: method,
    date: date ?? this.date,
    note: note ?? this.note,
    ref: ref,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'income': income,
    'amount': amount,
    'fee': fee,
    'name': name,
    'category': categoryId,
    'method': method,
    'date': date.toIso8601String(),
    'note': note,
    if (ref != null) 'ref': ref,
  };

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
    id: j['id'] as String,
    income: j['income'] as bool,
    amount: j['amount'] as int,
    fee: j['fee'] as int? ?? 0,
    name: j['name'] as String,
    categoryId: j['category'] as String,
    method: j['method'] as String? ?? 'Cash',
    date: DateTime.parse(j['date'] as String),
    note: j['note'] as String? ?? '',
    ref: j['ref'] as String?,
  );
}
