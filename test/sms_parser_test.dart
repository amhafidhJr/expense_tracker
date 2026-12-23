import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/sms_parser.dart';

// Mfumo ni wa SMS halisi, majina na namba si halisi
const received =
    '12231723AB Confirmed. You have received TZS 100,000.00 from ASHA JUMA ALI - NMB (*******1234) on 2026-12-23 14:16:07. Updated balance is TZS 128,448.73. Help 0800 000 000 / 0800 000 001';
const lipaConfirmed =
    '12231726C6 Confirmed. You have sent TZS 83,000.00 to LIPA JOHN PETER MUSHI - 51200000 on 2026-12-23 14:25:16. TIPS reference ABCDE123YC. Help 0800 000 000/ 0800 000 001';
const lipaAccepted =
    '12231726C6 Accepted. You have sent TZS 83,000.00 to LIPA JOHN PETER MUSHI - 51200000 on 2026-12-23 14:25:16. Charge is FREE. Transaction 7 of 150-Hello Mwezi. Updated balance is TZS 45,448.73. Help 0800 000 000 / 0800 000 001';
const sentAccepted =
    '1223170XYZ Accepted. Sent TZS 433,000.00 to DAUDI MOSHI - Mixx by Yas (0700000000) on 2026-12-23 11:51:28. Charge: FREE. Balance: TZS 93,448.73.';
const sentConfirmed =
    '1223170XYZ Confirmed. You have sent TZS 433,000.00 to DAUDI MOSHI - Mixx by Yas (0700000000) on 2026-12-23 11:51:28. TIPS reference 26800000000077. Help 0800 000 000/ 0800 000 001';

void main() {
  test('money received', () {
    final s = parseSms(received).single;
    expect(s.income, isTrue);
    expect(s.amount, 10000000);
    expect(s.name, 'Asha Juma Ali');
    expect(s.account, 'NMB (*******1234)');
    expect(s.date, DateTime(2026, 12, 23, 14, 16, 7));
    expect(s.ref, '12231723AB');
  });

  test('all four payment messages', () {
    for (final (text, amount, name, account, fee) in [
      (lipaConfirmed, 8300000, 'John Peter Mushi', '51200000', null),
      (lipaAccepted, 8300000, 'John Peter Mushi', '51200000', 0),
      (sentAccepted, 43300000, 'Daudi Moshi', 'Mixx by Yas (0700000000)', 0),
      (
        sentConfirmed,
        43300000,
        'Daudi Moshi',
        'Mixx by Yas (0700000000)',
        null,
      ),
    ]) {
      final s = parseSms(text).single;
      expect(s.income, isFalse);
      expect(s.amount, amount);
      expect(s.name, name);
      expect(s.account, account);
      expect(s.fee, fee);
    }
  });

  test('two messages of one payment become one', () {
    final s = parseSms('$lipaConfirmed\n\n$lipaAccepted').single;
    expect(s.ref, '12231726C6');
    expect(s.fee, 0);
  });

  test('different payments pasted together stay separate', () {
    final all = parseSms('$received\n$lipaAccepted\n$sentConfirmed');
    expect(all.map((s) => s.amount), [10000000, 8300000, 43300000]);
  });

  test('a paid charge is read and balance is never the fee', () {
    final text = lipaAccepted.replaceFirst('is FREE', 'is TZS 1,250.50');
    expect(parseSms(text).single.fee, 125050);
  });

  test('text without a payment gives nothing', () {
    expect(parseSms('Your balance is TZS 45,448.73'), isEmpty);
    expect(parseSms('Hello'), isEmpty);
    expect(parseSms(''), isEmpty);
  });
}
