import 'format.dart';

class ParsedSms {
  const ParsedSms({
    required this.income,
    required this.amount,
    required this.name,
    this.fee,
    this.account = '',
    this.date,
    this.ref,
  });

  final bool income;
  final int amount;
  final int? fee;
  final String name;
  final String account;
  final DateTime? date;
  final String? ref;

  // SMS mbili za malipo mamoja: chukua taarifa kutoka zote
  ParsedSms merge(ParsedSms other) => ParsedSms(
    income: income,
    amount: amount,
    fee: fee ?? other.fee,
    name: name.isNotEmpty ? name : other.name,
    account: account.isNotEmpty ? account : other.account,
    date: date ?? other.date,
    ref: ref,
  );
}

const _cash = r'(?:TZS|TSHS?|TSH\.)\s*([\d,]+(?:\.\d{1,2})?)';

final _header = RegExp(
  r'\b([A-Z0-9]{8,14})\s+(?:Confirmed|Accepted)\b',
  caseSensitive: false,
);
final _received = RegExp(
  r'\b(?:received|umepokea|credited)\b[^.]*?' + _cash,
  caseSensitive: false,
);
final _sent = RegExp(
  r'\b(?:sent|paid|withdrawn|bought|umetuma|umelipa|umetoa|debited)\b[^.]*?' +
      _cash,
  caseSensitive: false,
);
final _isoDate = RegExp(
  r'\b(\d{4})-(\d{2})-(\d{2})(?:\s+(\d{2}):(\d{2})(?::(\d{2}))?)?',
);
final _slashDate = RegExp(
  r'\b(\d{1,2})/(\d{1,2})/(\d{4})(?:\s+(?:at\s+)?(\d{1,2}):(\d{2}))?',
);
final _party = RegExp(
  r'\b(?:from|to|kutoka|kwa)\s+(.+?)\s+(?:on|at|tarehe)\s+\d',
  caseSensitive: false,
);
final _fee = RegExp(
  r'\b(?:charges?|fee|ada|makato)\b\s*(?:is|:|ni)?\s*(?:(free|bure)|' +
      _cash +
      ')',
  caseSensitive: false,
);

/// Inasoma SMS moja au nyingi zilizobandikwa pamoja.
List<ParsedSms> parseSms(String text) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final heads = _header.allMatches(clean).toList();
  if (heads.isEmpty) {
    final one = _parseOne(clean, null);
    return one == null ? [] : [one];
  }
  final found = <String, ParsedSms>{};
  for (var i = 0; i < heads.length; i++) {
    final end = i + 1 < heads.length ? heads[i + 1].start : clean.length;
    final ref = heads[i].group(1)!.toUpperCase();
    final one = _parseOne(clean.substring(heads[i].start, end), ref);
    if (one == null) continue;
    found[ref] = found[ref]?.merge(one) ?? one;
  }
  return found.values.toList();
}

ParsedSms? _parseOne(String text, String? ref) {
  final inMatch = _received.firstMatch(text);
  final outMatch = _sent.firstMatch(text);
  if (inMatch == null && outMatch == null) return null;
  final income =
      outMatch == null || (inMatch != null && inMatch.start < outMatch.start);
  final match = income ? inMatch! : outMatch;
  final amount = parseMoney(match.group(1)!);
  if (amount == null || amount == 0) return null;

  final (name, account) = _splitParty(
    _party.firstMatch(text.substring(match.end))?.group(1) ?? '',
  );
  final fee = _fee.firstMatch(text);
  return ParsedSms(
    income: income,
    amount: amount,
    fee: fee == null
        ? null
        : (fee.group(1) != null ? 0 : parseMoney(fee.group(2)!)),
    name: name,
    account: account,
    date: _readDate(text),
    ref: ref,
  );
}

(String, String) _splitParty(String raw) {
  final cut = raw.indexOf(' - ');
  var name = cut < 0 ? raw : raw.substring(0, cut);
  final account = cut < 0 ? '' : raw.substring(cut + 3).trim();
  // "LIPA" ni aina ya malipo, si jina
  name = name.replaceFirst(RegExp(r'^LIPA\s+(?=\S)'), '').trim();
  return (_titleCase(name), account);
}

String _titleCase(String s) => s
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');

DateTime? _readDate(String text) {
  int n(RegExpMatch m, int g) => int.parse(m.group(g) ?? '0');
  final iso = _isoDate.firstMatch(text);
  if (iso != null) {
    return _validDate(
      n(iso, 1),
      n(iso, 2),
      n(iso, 3),
      n(iso, 4),
      n(iso, 5),
      n(iso, 6), //
    );
  }
  final slash = _slashDate.firstMatch(text);
  if (slash != null) {
    return _validDate(
      n(slash, 3),
      n(slash, 2),
      n(slash, 1),
      n(slash, 4),
      n(slash, 5),
      0, //
    );
  }
  return null;
}

DateTime? _validDate(int y, int mo, int d, int h, int mi, int s) {
  final date = DateTime(y, mo, d, h, mi, s);
  return date.month == mo && date.day == d ? date : null;
}
