import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Kuandika au kurekebisha matumizi na mapato.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, required this.income, this.entry});

  final bool income;
  final Entry? entry;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  late final Entry? _old = widget.entry;
  late final _amount = TextEditingController(
    text: _amountText(widget.entry),
  );
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _note = TextEditingController(text: _old?.note ?? '');
  late String? _category = _old?.categoryId;
  late DateTime _date = _old?.date ?? StoreScope.read(context).now;
  bool _tried = false;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  static String _amountText(Entry? e) => e == null ? '' : money(e.amount);

  int get _cents => parseMoney(_amount.text) ?? 0;

  String get _title {
    if (_old != null) return widget.income ? 'Edit income' : 'Edit expense';
    return widget.income ? 'Income' : 'Cash expense';
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = StoreScope.read(context).now;
    final last = _date.isAfter(now) ? _date : now;
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _date.year < 2015 ? DateTime(_date.year) : DateTime(2015),
      lastDate: last,
    );
    if (d == null || !mounted) return;
    setState(
      () => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _tried = true);
    if (_cents == 0 || _category == null) {
      HapticFeedback.mediumImpact();
      return;
    }
    _saving = true;
    final store = StoreScope.read(context);
    final old = _old;
    final entry = old == null
        ? Entry(
            id: store.newId(),
            income: widget.income,
            amount: _cents,
            name: _name.text.trim(),
            categoryId: _category!,
            date: _date,
            note: _note.text.trim(),
          )
        : old.copyWith(
            amount: _cents,
            name: _name.text.trim(),
            categoryId: _category,
            date: _date,
            note: _note.text.trim(),
          );
    final ok = await trySave(context, store.save(entry));
    if (!mounted) return;
    if (!ok) {
      _saving = false;
      return;
    }
    await showSuccess(
      context,
      widget.income ? 'Income saved' : 'Expense saved',
      'TSh ${money(entry.total)}, ${fullDay(entry.date)}',
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final old = _old;
    if (old == null) return;
    final store = StoreScope.read(context);
    final yes = await confirm(
      context,
      title: 'Delete record?',
      text: 'This record will be removed from your reports.',
      action: 'Delete',
    );
    if (!yes || !mounted) return;
    final ok = await trySave(context, store.delete(old.id));
    if (!ok || !mounted) return;
    await showSuccess(context, 'Record deleted');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final fee = _old?.fee ?? 0;
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: Column(
              children: [
                TopBar(
                  _title,
                  back: true,
                  actions: [
                    if (_old != null)
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
                _amountField(),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                if (fee > 0) ...[
                  Text(
                    'Fee ${money(fee)}, total ${money(_cents + fee)}',
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 14),
                ],
                FadeIn(
                  child: LabeledField(
                    label: widget.income ? 'Details' : 'Given to',
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FadeIn(
                  index: 1,
                  child: CategoryPicker(
                    label: widget.income ? 'Received from' : 'Category',
                    categories: store.categories(income: widget.income),
                    selected: _category,
                    missing: _tried && _category == null,
                    onPick: (id) => setState(() => _category = id),
                  ),
                ),
                const SizedBox(height: 14),
                FadeIn(
                  index: 2,
                  child: LabeledField(
                    label: 'Date',
                    child: OutlinedButton(
                      onPressed: _pickDate,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 15,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(fullDay(_date))),
                          const Icon(Icons.calendar_today_outlined, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FadeIn(
                  index: 3,
                  child: LabeledField(
                    label: 'Note',
                    child: TextField(
                      controller: _note,
                      textCapitalization: TextCapitalization.sentences,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: PressScale(
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(widget.income ? 'Save income' : 'Save expense'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountField() {
    final missing = _tried && _cents == 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            missing ? 'Write the amount' : 'Amount',
            style: TextStyle(
              fontSize: missing ? 15 : 13,
              fontWeight: missing ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          TextField(
            controller: _amount,
            autofocus: _old == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [MoneyInput()],
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontSize: 34,
              height: 1.2,
              fontWeight: FontWeight.w900,
              fontFeatures: figures,
            ),
            decoration: const InputDecoration(
              filled: false,
              prefixText: 'TSh ',
              prefixStyle: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: black,
              ),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: '0',
              contentPadding: EdgeInsets.symmetric(vertical: 4),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: black, width: 1.5),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: black, width: 2.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inaweka koma wakati unaandika: 1200000 → 1,200,000
class MoneyInput extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(',', '');
    if (raw.isEmpty) return const TextEditingValue();
    if (!RegExp(r'^\d{1,12}(\.\d{0,2})?$').hasMatch(raw)) return oldValue;
    final parts = raw.split('.');
    final whole = groupDigits(int.parse(parts[0]).toString());
    final text = parts.length > 1 ? '$whole.${parts[1]}' : whole;

    // Acha cursor ilipokuwa ukihesabu kutoka mwisho
    final end = newValue.selection.end;
    final after = end < 0 ? 0 : newValue.text.length - end;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: (text.length - after).clamp(0, text.length),
      ),
    );
  }
}
