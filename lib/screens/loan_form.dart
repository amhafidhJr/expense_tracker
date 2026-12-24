import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../photos.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class LoanFormScreen extends StatefulWidget {
  const LoanFormScreen({super.key, this.loan});
  final Loan? loan;

  @override
  State<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends State<LoanFormScreen> {
  late bool _given = widget.loan?.given ?? true;
  late final _amount = TextEditingController(
    text: widget.loan == null ? '' : money(widget.loan!.amount),
  );
  late final _person = TextEditingController(text: widget.loan?.person ?? '');
  late final _note = TextEditingController(text: widget.loan?.note ?? '');
  late String _method = widget.loan?.method ?? payMethods.first;
  late DateTime _date = widget.loan?.date ?? StoreScope.read(context).now;
  late DateTime? _due = widget.loan?.due;
  late String? _source = widget.loan == null
      ? null
      : (widget.loan?.source ?? '');
  late List<String> _photos = widget.loan?.photos ?? const [];
  bool _tried = false;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _person.dispose();
    _note.dispose();
    super.dispose();
  }

  int get _cents => parseMoney(_amount.text) ?? 0;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _tried = true);
    final person = _person.text.trim();
    final noSource = _given && sourceMissing(StoreScope.read(context), _source);
    if (_cents == 0 || person.isEmpty || noSource) {
      HapticFeedback.mediumImpact();
      return;
    }
    final old = widget.loan;
    if (old != null && _cents < old.paid) {
      await showAlert(
        context,
        'Amount is too small',
        'TSh ${money(old.paid)} is already paid on this loan.',
      );
      return;
    }
    _saving = true;
    final store = StoreScope.read(context);
    final loan = Loan(
      id: old?.id ?? store.newId(),
      given: _given,
      person: person,
      amount: _cents,
      date: _date,
      due: _due,
      method: _method,
      note: _note.text.trim(),
      ref: old?.ref,
      source: _given ? sourceToSave(_source) : null,
      photos: _photos,
      payments: old?.payments ?? const [],
    );
    final ok = await trySave(context, store.saveLoan(loan));
    if (!mounted) return;
    if (!ok) {
      _saving = false;
      return;
    }
    await showSuccess(
      context,
      'Loan saved',
      _given
          ? '$person owes you TSh ${money(loan.left)}'
          : 'You owe $person TSh ${money(loan.left)}',
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final noPerson = _tried && _person.text.trim().isEmpty;
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: Column(
              children: [
                TopBar(
                  widget.loan == null ? 'New loan' : 'Edit loan',
                  back: true,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      style: segmentStyle,
                      segments: const [
                        ButtonSegment(value: true, label: Text('I gave')),
                        ButtonSegment(value: false, label: Text('I borrowed')),
                      ],
                      selected: {_given},
                      onSelectionChanged: (s) =>
                          setState(() => _given = s.first),
                    ),
                  ),
                ),
                AmountField(
                  controller: _amount,
                  autofocus: widget.loan == null,
                  missing: _tried && _cents == 0,
                  onChanged: () => setState(() {}),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LabeledField(
                  label: noPerson ? 'Write the name of the person' : 'Person',
                  child: TextField(
                    controller: _person,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_given) ...[
                  const SizedBox(height: 14),
                  SourceField(
                    value: _source,
                    missing: _tried && sourceMissing(store, _source),
                    onPick: (v) => setState(() => _source = v),
                  ),
                ],
                const SizedBox(height: 14),
                MethodPicker(
                  label: _given ? 'Sent by' : 'Received by',
                  selected: _method,
                  onPick: (m) => setState(() => _method = m),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DateField(
                        label: 'Date',
                        value: _date,
                        last: store.now,
                        onPick: (d) => setState(() => _date = d),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DateField(
                        label: 'Pay back by',
                        value: _due,
                        last: DateTime(store.now.year + 30),
                        onPick: (d) => setState(() => _due = d),
                        onClear: () => setState(() => _due = null),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                PhotoField(
                  photos: _photos,
                  onChanged: (p) => setState(() => _photos = p),
                ),
                const SizedBox(height: 14),
                LabeledField(
                  label: 'Note',
                  child: TextField(
                    controller: _note,
                    textCapitalization: TextCapitalization.sentences,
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
                  child: const Text('Save loan'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
