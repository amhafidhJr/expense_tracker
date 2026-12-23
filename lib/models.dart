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
    this.source,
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

  /// Pesa ilitoka wapi, k.m. "TRA". null = haijachaguliwa.
  final String? source;

  // Makato yanahesabiwa kwenye matumizi tu
  int get total => income ? amount : amount + fee;

  Entry copyWith({
    int? amount,
    int? fee,
    String? name,
    String? categoryId,
    DateTime? date,
    String? note,
    String? Function()? source,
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
    source: source == null ? this.source : source(),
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
    if (source != null) 'source': source,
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
    source: j['source'] as String?,
  );
}

const payMethods = ['Cash', 'Mobile money', 'Bank'];

class LoanPayment {
  const LoanPayment({
    required this.id,
    required this.amount,
    required this.date,
    this.method = 'Cash',
    this.ref,
  });

  final String id;
  final int amount;
  final DateTime date;
  final String method;
  final String? ref;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'date': date.toIso8601String(),
    'method': method,
    if (ref != null) 'ref': ref,
  };

  factory LoanPayment.fromJson(Map<String, dynamic> j) => LoanPayment(
    id: j['id'] as String,
    amount: j['amount'] as int,
    date: DateTime.parse(j['date'] as String),
    method: j['method'] as String? ?? 'Cash',
    ref: j['ref'] as String?,
  );
}

/// Mkopo niliotoa (given) au niliokopa.
class Loan {
  const Loan({
    required this.id,
    required this.given,
    required this.person,
    required this.amount,
    required this.date,
    this.due,
    this.method = 'Cash',
    this.note = '',
    this.ref,
    this.source,
    this.payments = const [],
  });

  final String id;
  final bool given;
  final String person;
  final int amount;
  final DateTime date;
  final DateTime? due;
  final String method;
  final String note;
  final String? ref;
  final String? source;
  final List<LoanPayment> payments;

  int get paid => payments.fold(0, (sum, p) => sum + p.amount);
  int get left => amount - paid;
  bool get done => left <= 0;

  bool isLate(DateTime now) {
    final d = due;
    return !done &&
        d != null &&
        d.isBefore(DateTime(now.year, now.month, now.day));
  }

  Loan withPayments(List<LoanPayment> payments) => _copy(
    source,
    [...payments]..sort((a, b) => b.date.compareTo(a.date)),
  );

  Loan withSource(String? source) => _copy(source, payments);

  Loan _copy(String? source, List<LoanPayment> payments) => Loan(
    id: id,
    given: given,
    person: person,
    amount: amount,
    date: date,
    due: due,
    method: method,
    note: note,
    ref: ref,
    source: source,
    payments: payments,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'given': given,
    'person': person,
    'amount': amount,
    'date': date.toIso8601String(),
    if (due != null) 'due': due!.toIso8601String(),
    'method': method,
    'note': note,
    if (ref != null) 'ref': ref,
    if (source != null) 'source': source,
    'payments': [for (final p in payments) p.toJson()],
  };

  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
    id: j['id'] as String,
    given: j['given'] as bool,
    person: j['person'] as String,
    amount: j['amount'] as int,
    date: DateTime.parse(j['date'] as String),
    due: j['due'] == null ? null : DateTime.parse(j['due'] as String),
    method: j['method'] as String? ?? 'Cash',
    note: j['note'] as String? ?? '',
    ref: j['ref'] as String?,
    source: j['source'] as String?,
    payments: [
      for (final p in j['payments'] as List? ?? const [])
        LoanPayment.fromJson(p as Map<String, dynamic>),
    ],
  );
}

/// Kitu cha kulipa. Si matumizi mpaka kilipwe.
class ToPay {
  const ToPay({
    required this.id,
    required this.name,
    required this.categoryId,
    this.amount = 0,
    this.due,
    this.note = '',
    this.monthlyDay,
  });

  final String id;
  final String name;
  final String categoryId;

  /// 0 = kiasi hakijulikani bado.
  final int amount;
  final DateTime? due;
  final String note;

  /// Siku ya mwezi kama kinajirudia, au null.
  final int? monthlyDay;

  bool get monthly => monthlyDay != null;

  bool isLate(DateTime now) =>
      due != null && due!.isBefore(DateTime(now.year, now.month, now.day));

  ToPay copyWith({String? categoryId, DateTime? due}) => ToPay(
    id: id,
    name: name,
    categoryId: categoryId ?? this.categoryId,
    amount: amount,
    due: due ?? this.due,
    note: note,
    monthlyDay: monthlyDay,
  );

  // Tarehe 31 kwenye mwezi mfupi inakuwa siku ya mwisho
  ToPay nextMonth(DateTime paidOn) {
    final from = due ?? paidOn;
    final last = DateTime(from.year, from.month + 2, 0).day;
    final day = monthlyDay! > last ? last : monthlyDay!;
    return copyWith(due: DateTime(from.year, from.month + 1, day));
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': categoryId,
    'amount': amount,
    if (due != null) 'due': due!.toIso8601String(),
    'note': note,
    if (monthlyDay != null) 'monthlyDay': monthlyDay,
  };

  factory ToPay.fromJson(Map<String, dynamic> j) => ToPay(
    id: j['id'] as String,
    name: j['name'] as String,
    categoryId: j['category'] as String,
    amount: j['amount'] as int? ?? 0,
    due: j['due'] == null ? null : DateTime.parse(j['due'] as String),
    note: j['note'] as String? ?? '',
    monthlyDay: j['monthlyDay'] as int?,
  );
}
