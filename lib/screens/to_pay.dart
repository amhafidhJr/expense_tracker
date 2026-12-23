import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'to_pay_form.dart';

class ToPayScreen extends StatelessWidget {
  const ToPayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.toPay;
    final late = all.where((t) => t.isLate(store.now)).toList();
    final next = all
        .where((t) => t.due != null && !t.isLate(store.now))
        .toList();
    final open = all.where((t) => t.due == null).toList();
    return Scaffold(
      body: Column(
        children: [
          const YellowTop(child: TopBar('To pay', back: true)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              children: [
                _total(all),
                if (all.isEmpty) const EmptyNote('Nothing to pay'),
                for (final (title, list) in [
                  ('Late', late),
                  ('Next', next),
                  ('No date', open),
                ])
                  if (list.isNotEmpty) ...[
                    SectionTitle(title),
                    ToPayCard(list),
                  ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: PressScale(
                child: FilledButton.icon(
                  onPressed: () => openPage(context, const ToPayFormScreen()),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add to list'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _total(List<ToPay> all) {
    const soft = TextStyle(fontSize: 13, color: Color(0xFFF5EBCB));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      decoration: BoxDecoration(
        color: black,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Still to pay', style: soft)),
              Text(
                all.length == 1 ? '1 item' : '${all.length} items',
                style: soft,
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                const Text(
                  'TSh ',
                  style: TextStyle(
                    fontSize: 15,
                    color: gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                CountUp(
                  all.fold(0, (sum, t) => sum + t.amount),
                  style: const TextStyle(
                    fontSize: 29,
                    height: 1.3,
                    color: gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ToPayCard extends StatelessWidget {
  const ToPayCard(this.items, {super.key});
  final List<ToPay> items;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        for (final (i, t) in items.indexed)
          FadeIn(
            key: ValueKey(t.id),
            index: i,
            child: _ToPayRow(t, last: i == items.length - 1),
          ),
      ],
    ),
  );
}

class _ToPayRow extends StatefulWidget {
  const _ToPayRow(this.item, {required this.last});
  final ToPay item;
  final bool last;

  @override
  State<_ToPayRow> createState() => _ToPayRowState();
}

class _ToPayRowState extends State<_ToPayRow> {
  bool _ticked = false;

  Future<void> _tick() async {
    if (_ticked) return;
    final item = widget.item;
    final store = StoreScope.read(context);
    setState(() => _ticked = true);
    final paid = await showDialog<(int, String, String?)>(
      context: context,
      builder: (_) => _PaidDialog(item),
    );
    if (!mounted) return;
    if (paid == null) {
      setState(() => _ticked = false);
      return;
    }
    final (amount, method, source) = paid;
    // Safu hii inaweza kuondoka baada ya kuhifadhi
    final page = Navigator.of(context).context;
    final entry = Entry(
      id: store.newId(),
      income: false,
      amount: amount,
      name: item.name,
      categoryId: item.categoryId,
      method: method,
      date: store.now,
      note: item.note,
      source: source,
    );
    final ok = await trySave(context, store.payItem(item, entry));
    if (mounted) setState(() => _ticked = false);
    if (!ok || !page.mounted) return;
    final next = item.monthly ? item.nextMonth(store.now).due : null;
    await showSuccess(
      page,
      'Expense saved',
      '${item.name}, TSh ${money(amount)}'
          '${next == null ? '' : '\nNext: ${fullDay(next)}'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.item;
    final store = StoreScope.of(context);
    final late = t.isLate(store.now);
    final category = store.category(t.categoryId, income: false).name;
    final due = t.due;
    final when = due == null
        ? ''
        : ' · ${late ? 'Late, ' : ''}${shortDay(due)}';
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      margin: const EdgeInsets.only(left: 4, right: 14),
      decoration: BoxDecoration(
        border: widget.last
            ? null
            : const Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          Semantics(
            checked: _ticked,
            label: 'Paid ${t.name}',
            child: InkResponse(
              onTap: _tick,
              radius: 24,
              child: SizedBox.square(
                dimension: 46,
                child: Center(child: _box()),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => openPage(context, ToPayFormScreen(item: t)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              text: category,
                              children: [
                                TextSpan(
                                  text: when,
                                  style: late
                                      ? const TextStyle(
                                          color: black,
                                          fontWeight: FontWeight.w700,
                                        )
                                      : null,
                                ),
                                if (t.monthly)
                                  const TextSpan(text: ' · Monthly'),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: grey),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      t.amount == 0 ? 'No amount' : money(t.amount),
                      style: TextStyle(
                        fontSize: t.amount == 0 ? 13 : 15,
                        color: t.amount == 0 ? grey : black,
                        fontWeight: t.amount == 0
                            ? FontWeight.w500
                            : FontWeight.w700,
                        fontFeatures: figures,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box() => AnimatedContainer(
    duration: motion(context, 180),
    width: 23,
    height: 23,
    decoration: BoxDecoration(
      color: _ticked ? yellow : Colors.white,
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: black, width: 1.6),
    ),
    child: AnimatedScale(
      scale: _ticked ? 1 : 0,
      duration: motion(context, 220),
      curve: Curves.easeOutBack,
      child: const Icon(Icons.check, size: 16),
    ),
  );
}

class _PaidDialog extends StatefulWidget {
  const _PaidDialog(this.item);
  final ToPay item;

  @override
  State<_PaidDialog> createState() => _PaidDialogState();
}

class _PaidDialogState extends State<_PaidDialog> {
  late final _amount = TextEditingController(
    text: widget.item.amount == 0 ? '' : money(widget.item.amount),
  );
  String _method = payMethods.first;
  String? _source;
  bool _missing = false;
  bool _noSource = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _paid() {
    final cents = parseMoney(_amount.text) ?? 0;
    final noSource = sourceMissing(StoreScope.read(context), _source);
    if (cents == 0 || noSource) {
      setState(() {
        _missing = cents == 0;
        _noSource = noSource;
      });
      return;
    }
    Navigator.pop(context, (cents, _method, sourceToSave(_source)));
  }

  @override
  Widget build(BuildContext context) => ModalCard(
    icon: Icons.check,
    title: 'Did you pay?',
    text: widget.item.name,
    extra: SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabeledField(
            label: _missing ? 'Write the amount you paid' : 'Amount paid',
            child: TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [MoneyInput()],
              onChanged: (_) => setState(() => _missing = false),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                fontFeatures: figures,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SourceField(
            value: _source,
            missing: _noSource,
            onPick: (v) => setState(() {
              _source = v;
              _noSource = false;
            }),
          ),
          const SizedBox(height: 12),
          MethodPicker(
            label: 'Paid by',
            selected: _method,
            onPick: (m) => setState(() => _method = m),
          ),
        ],
      ),
    ),
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Not yet'),
      ),
      FilledButton(onPressed: _paid, child: const Text('Yes, paid')),
    ],
  );
}
