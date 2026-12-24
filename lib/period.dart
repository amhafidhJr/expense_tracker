import 'format.dart';

/// Tarehe za ripoti, [from] na [to] zote zinahesabiwa.
class Period {
  Period(DateTime from, DateTime to)
    : from = _day(from.isAfter(to) ? to : from),
      to = _day(from.isAfter(to) ? from : to);

  Period.month(DateTime d)
    : from = DateTime(d.year, d.month),
      to = DateTime(d.year, d.month + 1, 0);

  final DateTime from;
  final DateTime to;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  bool contains(DateTime d) =>
      !d.isBefore(from) && d.isBefore(DateTime(to.year, to.month, to.day + 1));

  bool get isMonth => this == Period.month(from);

  // UTC, ili saa za majira zisipunguze siku
  int get days =>
      DateTime.utc(
        to.year,
        to.month,
        to.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
      1;

  /// Sehemu ya kila mwezi, mpya kwanza.
  List<Period> get months => [
    for (
      var m = monthOf(to);
      !m.isBefore(monthOf(from));
      m = DateTime(m.year, m.month - 1)
    )
      Period(
        m.isBefore(from) ? from : m,
        monthOf(m) == monthOf(to) ? to : Period.month(m).to,
      ),
  ];

  /// K.m. "Dec 2026", "10–20 Dec" au "28 Nov – 5 Dec".
  String label(DateTime now) {
    if (isMonth) return shortMonth(from);
    final year = from.year != now.year || to.year != now.year;
    return _range(year: year);
  }

  String get fullLabel => isMonth ? monthName(from) : _range(year: true);

  String _range({required bool year}) {
    final end = year ? fullDay(to) : shortDay(to);
    if (from == to) return end;
    if (monthOf(from) == monthOf(to)) return '${from.day}–$end';
    final start = from.year == to.year ? shortDay(from) : fullDay(from);
    return '$start – $end';
  }

  String get none =>
      isMonth ? 'No records this month' : 'No records on these dates';

  @override
  bool operator ==(Object other) =>
      other is Period && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}
