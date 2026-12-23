import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../sms_parser.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_form.dart';

class PasteSmsScreen extends StatefulWidget {
  const PasteSmsScreen({super.key});

  @override
  State<PasteSmsScreen> createState() => _PasteSmsScreenState();
}

class _PasteSmsScreenState extends State<PasteSmsScreen> {
  final _text = TextEditingController();
  List<ParsedSms> _found = [];
  int _at = 0;
  String? _category;
  bool _tried = false;
  bool _saving = false;

  ParsedSms? get _sms => _at < _found.length ? _found[_at] : null;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      showMessage(context, 'Copy the SMS first, then press Paste.');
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
    final sms = _sms;
    _category = sms == null
        ? null
        : StoreScope.read(context).lastCategoryFor(sms.name, income: sms.income);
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

  Future<void> _save(ParsedSms sms, Entry? old) async {
    if (_saving) return;
    final store = StoreScope.read(context);
    if (old == null && _category == null) {
      HapticFeedback.mediumImpact();
      setState(() => _tried = true);
      return;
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
          note: sms.account,
          ref: sms.ref,
        );
    final ok = await trySave(context, store.save(entry));
    if (!mounted) return;
    _saving = false;
    if (!ok) return;
    showSaved(context);
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final sms = _sms;
    final old = store.findByRef(sms?.ref);
    // SMS ya pili inaweza kuleta makato ambayo ya kwanza haikuwa nayo
    final addFee =
        old != null && !old.income && old.fee == 0 && (sms?.fee ?? 0) > 0;
    return Scaffold(
      body: Column(
        children: [
          const YellowTop(child: TopBar('Paste SMS', back: true)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                LabeledField(
                  label: 'Payment SMS',
                  child: TextField(
                    controller: _text,
                    minLines: 4,
                    maxLines: 6,
                    onChanged: _read,
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PressScale(
                    child: OutlinedButton.icon(
                      onPressed: _paste,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 48),
                        textStyle: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: const Icon(Icons.content_paste, size: 20),
                      label: const Text('Paste'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                  child: _result(sms, old),
                ),
                if (sms != null && old == null) ...[
                  const SizedBox(height: 18),
                  CategoryPicker(
                    label: sms.income ? 'Received from' : 'Category',
                    categories: store.categories(income: sms.income),
                    selected: _category,
                    missing: _tried && _category == null,
                    onPick: (id) => setState(() => _category = id),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: _button(sms, old, addFee),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(ParsedSms? sms, Entry? old, bool addFee) {
    var label = 'Save';
    VoidCallback? action;
    if (sms != null && addFee) {
      label = 'Add fee';
      action = () => _save(sms, old);
    } else if (sms != null && old != null) {
      label = _at + 1 < _found.length ? 'Next' : 'Close';
      action = _next;
    } else if (sms != null) {
      label = sms.income ? 'Save income' : 'Save expense';
      action = () => _save(sms, null);
    }
    return FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
      child: Text(label),
    );
  }

  Widget _result(ParsedSms? sms, Entry? old) {
    if (sms == null) {
      if (_text.text.trim().isEmpty) return const SizedBox(width: double.infinity);
      return Column(
        key: const ValueKey('none'),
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
      );
    }
    final fee = sms.income ? 0 : (sms.fee ?? 0);
    final many = _found.length > 1 ? ' (${_at + 1} of ${_found.length})' : '';
    final title = old != null
        ? 'Already saved'
        : (sms.income ? 'Money received' : 'Money sent');
    return Container(
      key: ValueKey('$_at ${sms.ref} ${sms.amount} ${sms.fee} ${old == null}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                CountUp(
                  sms.amount + fee,
                  style: const TextStyle(
                    fontSize: 38,
                    height: 1.25,
                    fontWeight: FontWeight.w900,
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
          child: Text(label, style: const TextStyle(fontSize: 15, color: grey)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              fontFeatures: figures,
            ),
          ),
        ),
      ],
    ),
  );
}
