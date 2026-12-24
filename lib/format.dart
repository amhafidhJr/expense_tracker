const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

// Pesa zote zinahifadhiwa kwa senti
String money(int cents) {
  final v = cents.abs();
  final whole = groupDigits((v ~/ 100).toString());
  final rest = v % 100;
  final text = rest == 0 ? whole : '$whole.${rest.toString().padLeft(2, '0')}';
  return cents < 0 ? '−$text' : text;
}

/// Fupi kwa chati, k.m. "12k" au "1.5M".
String shortMoney(int cents) {
  String cut(double v) =>
      v.toStringAsFixed(v < 10 ? 1 : 0).replaceFirst(RegExp(r'\.0$'), '');
  final v = cents / 100;
  if (v >= 999500) return '${cut(v / 1000000)}M';
  if (v >= 1000) return '${cut(v / 1000)}k';
  return cut(v);
}

String groupDigits(String digits) =>
    digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// Inarudisha null kama si namba sahihi.
int? parseMoney(String text) {
  final clean = text.replaceAll(',', '').trim();
  final m = RegExp(r'^(\d{1,12})(?:\.(\d{0,2}))?$').firstMatch(clean);
  if (m == null) return null;
  final cents = (m.group(2) ?? '').padRight(2, '0');
  return int.parse(m.group(1)!) * 100 + int.parse(cents);
}

String shortDay(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)}';
String fullDay(DateTime d) => '${shortDay(d)} ${d.year}';
String monthName(DateTime d) => '${_months[d.month - 1]} ${d.year}';
String shortMonth(DateTime d) =>
    '${_months[d.month - 1].substring(0, 3)} ${d.year}';
String two(int n) => n.toString().padLeft(2, '0');
String clockTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
DateTime monthOf(DateTime d) => DateTime(d.year, d.month);
int lastDay(DateTime month) => DateTime(month.year, month.month + 1, 0).day;
