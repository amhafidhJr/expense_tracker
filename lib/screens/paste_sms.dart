import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../photos.dart';
import '../sms_parser.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_form.dart';

enum _SaveAs { record, toPay, loan, payback }

class PasteSmsScreen extends StatefulWidget {
  const PasteSmsScreen({super.key});

  @override
  State<PasteSmsScreen> createState() => _PasteSmsScreenState();
}

class _PasteSmsScreenState extends State<PasteSmsScreen> {
  final _text = TextEditingController();
  final _note = TextEditingController();
  List<ParsedSms> _found = [];
  int _at = 0;
  String? _category;
  _SaveAs _as = _SaveAs.record;
  String? _loanId;
  String? _toPayId;
  String? _source;
  DateTime? _due;
  List<String> _photos = const [];
  bool _tried = false;
  bool _saving = false;

  ParsedSms? get _sms => _at < _found.length ? _found[_at] : null;

  @override
  void dispose() {
    _text.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      await showAlert(
        context,
        'Nothing to paste',
        'Copy the SMS first, then press Paste.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    _text.text = text;
    _read(text);
  }

  void _read(String text) => setState(() {
    _found = parseSms(text);
    _at = 0;
    _prepare();
  });

  void _prepare() {
    _tried = false;
    _as = _SaveAs.record;
    _loanId = null;
    _toPayId = null;
    _source = null;
    _note.clear();
    _due = null;
    _photos = const [];
    final sms = _sms;
    _category = sms == null
        ? null
        : StoreScope.read(
            context,
          ).lastCategoryFor(sms.name, income: sms.income);
  }

  void _next() {
    if (_at + 1 < _found.length) {
      setState(() {
        _at++;
        _prepare();
      });
    } else {
      Navigator.pop(context);
    }
  }

  // Pesa iliyotoka tu ndiyo inaulizwa chanzo
  bool _noSource(Store store, ParsedSms sms) {
    if (sms.income || _as == _SaveAs.payback) return false;
    if (!sourceMissing(store, _source)) return false;
    HapticFeedback.mediumImpact();
    setState(() => _tried = true);
    return true;
  }

  // Maneno yako kwanza, kisha akaunti ya kwenye SMS
  String _fullNote(List<String> more) =>
      [_note.text.trim(), ...more].where((s) => s.isNotEmpty).join(', ');

  // Mikopo ambayo SMS hii inaweza kuilipa
  List<Loan> _openLoans(Store store, ParsedSms sms) =>
      store.loans.where((l) => !l.done && l.given == sms.income).toList();

  void _pickAs(Store store, ParsedSms sms, _SaveAs as) => setState(() {
    _as = as;
    _tried = false;
    if (as == _SaveAs.toPay) {
      // Kiasi sawa au kimoja tu: kichague chenyewe
      final same = store.toPay.where((t) => t.amount == sms.amount);
      if (same.isNotEmpty) {
        _toPayId = same.first.id;
      } else if (store.toPay.length == 1) {
        _toPayId = store.toPay.single.id;
      }
    }
    if (as != _SaveAs.payback) return;
    final open = _openLoans(store, sms);
    final words = sms.name.toLowerCase().split(' ');
    for (final l in open) {
      final same = l.person.toLowerCase().split(' ').any(words.contains);
      if (same || open.length == 1) {
        _loanId = l.id;
        break;
      }
    }
  });

  Future<void> _saveToPay(ParsedSms sms) async {
    if (_saving) return;
    final store = StoreScope.read(context);
    if (_noSource(store, sms)) return;
    final found = store.toPay.where((t) => t.id == _toPayId);
    if (found.isEmpty) {
      await showAlert(context, 'Choose what you paid');
      return;
    }
    final item = found.first;
    final (name, note) = item.paidAs(
      who: sms.name,
      account: sms.account,
      typed: _note.text.trim(),
    );
    final entry = Entry(
      id: store.newId(),
      income: false,
      amount: sms.amount,
      fee: sms.fee ?? 0,
      name: name,
      categoryId: item.categoryId,
      method: 'SMS',
      date: sms.date ?? store.now,
      note: note,
      ref: sms.ref,
      source: sourceToSave(_source),
      photos: _photos,
    );
    _saving = true;
    final ok = await trySave(context, store.payItem(item, entry));
    if (!mounted) return;
    if (ok) {
      await showSuccess(
        context,
        'Expense saved',
        '$name, TSh ${money(entry.total)}',
      );
    }
    _saving = false;
    if (ok && mounted) _next();
  }

  Future<void> _saveLoan(ParsedSms sms) async {
    if (_saving) return;
    final store = StoreScope.read(context);
    if (_noSource(store, sms)) return;
    final date = sms.date ?? store.now;
    final feeCents = sms.income ? 0 : (sms.fee ?? 0);
    final fee = feeCents == 0
        ? null
        : Entry(
            id: store.newId(),
            income: false,
            amount: feeCents,
            name: 'Loan fee',
            categoryId: otherExpense,
            method: 'SMS',
            date: date,
            note: sms.name,
            source: sourceToSave(_source),
          );
    final Future<void> Function() work;
    final String title;
    if (_as == _SaveAs.loan) {
      title = 'Loan saved';
      work = () => store.saveLoan(
        Loan(
          id: store.newId(),
          given: !sms.income,
          person: sms.name.isEmpty ? 'No name' : sms.name,
          amount: sms.amount,
          date: date,
          due: _due,
          method: 'Mobile money',
          note: _fullNote([sms.account]),
          ref: sms.ref,
          source: sms.income ? null : sourceToSave(_source),
          photos: _photos,
        ),
        fee: fee,
      );
    } else {
      final loan = store.findLoan(_loanId ?? '');
      if (loan == null) {
        await showAlert(context, 'Choose the loan');
        return;
      }
      if (sms.amount > loan.left) {
        await showAlert(
          context,
          'More than the loan',
          'Only TSh ${money(loan.left)} is left on this loan.',
        );
        return;
      }
      title = 'Payment saved';
      work = () => store.addPayment(
        loan,
        LoanPayment(
          id: store.newId(),
          amount: sms.amount,
          date: date,
          method: 'Mobile money',
          ref: sms.ref,
          photos: _photos,
        ),
        fee: fee,
      );
    }
    _saving = true;
    final ok = await trySave(context, work());
    if (!mounted) return;
    if (ok) {
      await showSuccess(
        context,
        title,
        'TSh ${money(sms.amount)}${sms.name.isEmpty ? '' : ', ${sms.name}'}',
      );
    }
    _saving = false;
    if (ok && mounted) _next();
  }

  Future<void> _save(ParsedSms sms, Entry? old) async {
    if (_saving) return;
    final store = StoreScope.read(context);
    if (old == null) {
      final noSource = _noSource(store, sms);
      if (noSource || _category == null) {
        HapticFeedback.mediumImpact();
        setState(() => _tried = true);
        return;
      }
    }
    _saving = true;
    final entry =
        old?.copyWith(fee: sms.fee) ??
        Entry(
          id: store.newId(),
          income: sms.income,
          amount: sms.amount,
          fee: sms.fee ?? 0,
          name: sms.name,
          categoryId: _category!,
          method: 'SMS',
          date: sms.date ?? store.now,
          note: _fullNote([sms.account]),
          ref: sms.ref,
          source: sms.income ? null : sourceToSave(_source),
          photos: _photos,
        );
    final ok = await trySave(context, store.save(entry));
    if (!mounted) return;
    if (ok) {
      await showSuccess(
        context,
        old != null
            ? 'Fee added'
            : (sms.income ? 'Income saved' : 'Expense saved'),
        'TSh ${money(entry.total)}${sms.name.isEmpty ? '' : ', ${sms.name}'}',
      );
    }
    _saving = false;
    if (ok && mounted) _next();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final sms = _sms;
    final old = store.findByRef(sms?.ref);
    final used = store.isRefUsed(sms?.ref);
    // SMS ya pili inaweza kuleta makato ambayo ya kwanza haikuwa nayo
    final addFee =
        old != null && !old.income && old.fee == 0 && (sms?.fee ?? 0) > 0;
    return Scaffold(
      body: Column(
        children: [
          const YellowTop(child: TopBar('Paste SMS', back: true)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LabeledField(
                  label: 'Payment SMS',
                  child: TextField(
                    controller: _text,
                    // Ikishasomeka punguza, ili note ionekane
                    minLines: sms == null ? 4 : 2,
                    maxLines: sms == null ? 6 : 2,
                    onChanged: _read,
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PressScale(
                    child: OutlinedButton.icon(
                      onPressed: _paste,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 44),
                        textStyle: const TextStyle(
                          fontFamily: appFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: const Icon(Icons.content_paste, size: 17),
                      label: const Text('Paste'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: motion(context, 380),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(
                      scale: Tween(begin: .88, end: 1.0).animate(a),
                      child: child,
                    ),
                  ),
                  child: _result(sms, used),
                ),
                if (sms != null && !used) ..._choices(store, sms),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: _button(sms, old, used, addFee),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _choices(Store store, ParsedSms sms) {
    final open = _openLoans(store, sms);
    return [
      if (!sms.income && _as != _SaveAs.payback) ...[
        const SizedBox(height: 14),
        SourceField(
          value: _source,
          missing: _tried && sourceMissing(store, _source),
          onPick: (v) => setState(() => _source = v),
        ),
      ],
      // Malipo ya mkopo hayana note
      if (_as != _SaveAs.payback) ...[
        const SizedBox(height: 14),
        LabeledField(
          label: 'Note',
          child: TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
          ),
        ),
      ],
      const SizedBox(height: 14),
      ChoiceRow<_SaveAs>(
        label: 'Save as',
        selected: _as,
        onPick: (v) => _pickAs(store, sms, v),
        options: [
          (
            _SaveAs.record,
            sms.income ? 'Income' : 'Expense',
            Icons.receipt_long_outlined,
          ),
          if (!sms.income && store.toPay.isNotEmpty)
            (_SaveAs.toPay, 'From my to pay list', Icons.checklist),
          (
            _SaveAs.loan,
            sms.income ? 'Loan I took' : 'Loan I gave',
            Icons.swap_horiz,
          ),
          if (open.isNotEmpty)
            (
              _SaveAs.payback,
              sms.income ? 'Paid back to me' : 'Paying back my loan',
              Icons.check_circle_outline,
            ),
        ],
      ),
      const SizedBox(height: 10),
      switch (_as) {
        _SaveAs.record => CategoryPicker(
          label: sms.income ? 'Type' : 'Category',
          categories: store.categories(income: sms.income),
          selected: _category,
          missing: _tried && _category == null,
          onPick: (id) => setState(() => _category = id),
        ),
        _SaveAs.toPay => ChoiceRow<String>(
          label: 'What did you pay',
          selected: _toPayId,
          onPick: (id) => setState(() => _toPayId = id),
          options: [
            for (final t in store.toPay)
              (
                t.id,
                t.amount == 0 ? t.name : '${t.name}, ${money(t.amount)}',
                Icons.check_box_outline_blank,
              ),
          ],
        ),
        _SaveAs.loan => DateField(
          label: 'Pay back by',
          value: _due,
          last: DateTime(store.now.year + 30),
          onPick: (d) => setState(() => _due = d),
          onClear: () => setState(() => _due = null),
        ),
        _SaveAs.payback => ChoiceRow<String>(
          label: 'Which loan',
          selected: _loanId,
          onPick: (id) => setState(() => _loanId = id),
          options: [
            for (final l in open)
              (
                l.id,
                '${l.person}, ${money(l.left)} left',
                Icons.person_outline,
              ),
          ],
        ),
      },
      const SizedBox(height: 14),
      PhotoField(
        photos: _photos,
        onChanged: (p) => setState(() => _photos = p),
      ),
    ];
  }

  Widget _button(ParsedSms? sms, Entry? old, bool used, bool addFee) {
    var label = 'Save';
    VoidCallback? action;
    if (sms != null && addFee) {
      label = 'Add fee';
      action = () => _save(sms, old);
    } else if (sms != null && used) {
      label = _at + 1 < _found.length ? 'Next' : 'Close';
      action = _next;
    } else if (sms != null) {
      switch (_as) {
        case _SaveAs.record:
          label = sms.income ? 'Save income' : 'Save expense';
          action = () => _save(sms, null);
        case _SaveAs.toPay:
          label = 'Save expense';
          action = () => _saveToPay(sms);
        case _SaveAs.loan:
          label = 'Save loan';
          action = () => _saveLoan(sms);
        case _SaveAs.payback:
          label = 'Save payment';
          action = () => _saveLoan(sms);
      }
    }
    return FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      child: Text(label),
    );
  }

  Widget _result(ParsedSms? sms, bool used) {
    if (sms == null) {
      if (_text.text.trim().isEmpty) {
        return const SizedBox(width: double.infinity);
      }
      return SizedBox(
        key: const ValueKey('none'),
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No amount found in this SMS.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                SlideRoute<void>(const EntryFormScreen(income: false)),
              ),
              style: TextButton.styleFrom(
                foregroundColor: black,
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              child: const Text(
                'Write it myself',
                style: TextStyle(
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final fee = sms.income ? 0 : (sms.fee ?? 0);
    final many = _found.length > 1 ? ' (${_at + 1} of ${_found.length})' : '';
    final title = used
        ? 'Already saved'
        : (sms.income ? 'Money received' : 'Money sent');
    return Container(
      key: ValueKey('$_at ${sms.ref} ${sms.amount} ${sms.fee} $used'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: lightYellow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title$many',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const Text(
                  'TSh ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                CountUp(
                  sms.amount + fee,
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (sms.name.isNotEmpty)
            _line(sms.income ? 'From' : 'Paid to', sms.name),
          if (sms.account.isNotEmpty) _line('Account', sms.account),
          if (fee > 0) _line('Payment', money(sms.amount)),
          if (!sms.income && sms.fee != null)
            _line('Fee', fee == 0 ? 'Free' : money(fee)),
          if (sms.date != null)
            _line('Date', '${fullDay(sms.date!)}, ${clockTime(sms.date!)}'),
          if (sms.ref != null) _line('Reference', sms.ref!),
        ],
      ),
    );
  }

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: const TextStyle(fontSize: 14, color: grey)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              fontFeatures: figures,
            ),
          ),
        ),
      ],
    ),
  );
}
