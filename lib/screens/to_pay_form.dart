import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class ToPayFormScreen extends StatefulWidget {
  const ToPayFormScreen({super.key, this.item});
  final ToPay? item;

  @override
  State<ToPayFormScreen> createState() => _ToPayFormScreenState();
}

class _ToPayFormScreenState extends State<ToPayFormScreen> {
  late final _amount = TextEditingController(text: _amountText(widget.item));
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _note = TextEditingController(text: widget.item?.note ?? '');
  late String? _category = widget.item?.categoryId;
  late DateTime? _due = widget.item?.due;
  late bool _monthly = widget.item?.monthly ?? false;
  bool _tried = false;
  bool _saving = false;

  static String _amountText(ToPay? t) =>
      t == null || t.amount == 0 ? '' : money(t.amount);

  @override
  void dispose() {
    _amount.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  int? _monthlyDay(DateTime now) {
    if (!_monthly) return null;
    final old = widget.item;
    // Usipoteze tarehe 31 kwa sababu ya mwezi mfupi
    if (old != null && old.monthly && old.due == _due) return old.monthlyDay;
    return (_due ?? now).day;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _tried = true);
    final name = _name.text.trim();
    if (name.isEmpty || _category == null) {
      HapticFeedback.mediumImpact();
      return;
    }
    _saving = true;
    final store = StoreScope.read(context);
    final item = ToPay(
      id: widget.item?.id ?? store.newId(),
      name: name,
      categoryId: _category!,
      amount: parseMoney(_amount.text) ?? 0,
      due: _due,
      note: _note.text.trim(),
      monthlyDay: _monthlyDay(store.now),
    );
    final ok = await trySave(context, store.saveToPay(item));
    if (!mounted) return;
    if (!ok) {
      _saving = false;
      return;
    }
    await showSuccess(
      context,
      widget.item == null ? 'Added to your list' : 'Changes saved',
      item.amount == 0 ? name : '$name, TSh ${money(item.amount)}',
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete(ToPay item) async {
    final store = StoreScope.read(context);
    final yes = await confirm(
      context,
      title: 'Delete from list?',
      text: item.monthly
          ? '${item.name}. It will not come back next month.'
          : item.name,
      action: 'Delete',
    );
    if (!yes || !mounted) return;
    final ok = await trySave(context, store.deleteToPay(item.id));
    if (!ok || !mounted) return;
    await showSuccess(context, 'Deleted from list');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final item = widget.item;
    final noName = _tried && _name.text.trim().isEmpty;
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: Column(
              children: [
                TopBar(
                  item == null ? 'Add to list' : 'Edit',
                  back: true,
                  actions: [
                    if (item != null)
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: () => _delete(item),
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
                AmountField(controller: _amount, onChanged: () {}),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LabeledField(
                  label: noName ? 'Write what to pay' : 'What to pay',
                  child: TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: 14),
                CategoryPicker(
                  label: 'Category',
                  categories: store.categories(income: false),
                  selected: _category,
                  missing: _tried && _category == null,
                  onPick: (id) => setState(() => _category = id),
                ),
                const SizedBox(height: 10),
                DateField(
                  label: 'Pay by',
                  value: _due,
                  last: DateTime(store.now.year + 30),
                  onPick: (d) => setState(() => _due = d),
                  onClear: () => setState(() => _due = null),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _monthly,
                  onChanged: (v) => setState(() => _monthly = v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Every month'),
                ),
                const SizedBox(height: 4),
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
                  child: const Text('Save'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
