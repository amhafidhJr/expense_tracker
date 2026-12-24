import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../photos.dart';
import '../store.dart';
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
  late final _amount = TextEditingController(text: _amountText(widget.entry));
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _note = TextEditingController(text: _old?.note ?? '');
  late String? _category = _old?.categoryId;
  late String? _source = _old == null ? null : (_old.source ?? '');
  late List<String> _photos = _old?.photos ?? const [];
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

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _tried = true);
    final noSource =
        !widget.income && sourceMissing(StoreScope.read(context), _source);
    if (_cents == 0 || _category == null || noSource) {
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
            source: sourceToSave(_source),
            photos: _photos,
          )
        : old.copyWith(
            amount: _cents,
            name: _name.text.trim(),
            categoryId: _category,
            date: _date,
            note: _note.text.trim(),
            source: () => sourceToSave(_source),
            photos: _photos,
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
                AmountField(
                  controller: _amount,
                  autofocus: _old == null,
                  missing: _tried && _cents == 0,
                  onChanged: () => setState(() {}),
                ),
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
                    label: widget.income ? 'Who is it from' : 'Given to',
                    child: TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ),
                if (!widget.income) ...[
                  const SizedBox(height: 14),
                  FadeIn(
                    index: 1,
                    child: SourceField(
                      value: _source,
                      missing: _tried && sourceMissing(store, _source),
                      onPick: (v) => setState(() => _source = v),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FadeIn(
                  index: 1,
                  child: CategoryPicker(
                    label: widget.income ? 'Type' : 'Category',
                    categories: store.categories(income: widget.income),
                    selected: _category,
                    missing: _tried && _category == null,
                    onPick: (id) => setState(() => _category = id),
                  ),
                ),
                const SizedBox(height: 14),
                FadeIn(
                  index: 2,
                  child: PhotoField(
                    photos: _photos,
                    onChanged: (p) => setState(() => _photos = p),
                  ),
                ),
                const SizedBox(height: 14),
                FadeIn(
                  index: 2,
                  child: DateField(
                    label: 'Date',
                    value: _date,
                    last: store.now,
                    onPick: (d) => setState(() => _date = d),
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
}
