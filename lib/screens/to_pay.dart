import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../photos.dart';
import '../sms_parser.dart';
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
                    SectionTitle(
                      title,
                      trailing: Text(
                        toPayTotal(list) == 0 ? '' : money(toPayTotal(list)),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFeatures: figures,
                        ),
                      ),
                    ),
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
              const Expanded(child: Text('Total to pay', style: soft)),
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
                  toPayTotal(all),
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
          if (_noAmount(all) case final text?) Text(text, style: soft),
        ],
      ),
    );
  }
}

int toPayTotal(List<ToPay> items) => items.fold(0, (sum, t) => sum + t.amount);

// Bila hii mtumiaji angedhani total ni kamili
String? _noAmount(List<ToPay> items) {
  final count = items.where((t) => t.amount == 0).length;
  if (count == 0) return null;
  return count == 1 ? '1 item has no amount' : '$count items have no amount';
}

class ToPayCard extends StatelessWidget {
  const ToPayCard(this.items, {super.key, this.totalOf});
  final List<ToPay> items;

  /// List nzima, kama total ionyeshwe chini ya kadi.
  final List<ToPay>? totalOf;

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
        if (totalOf case final all?) _total(all),
      ],
    ),
  );

  Widget _total(List<ToPay> all) => Container(
    color: lightYellow,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total to pay',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              if (_noAmount(all) case final text?)
                Text(text, style: const TextStyle(fontSize: 12, color: grey)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        CountUp(
          toPayTotal(all),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
    final paid = await showDialog<_Paid>(
      context: context,
      builder: (_) => _PaidDialog(item),
    );
    if (!mounted) return;
    if (paid == null) {
      setState(() => _ticked = false);
      return;
    }
    // Safu hii inaweza kuondoka baada ya kuhifadhi
    final page = Navigator.of(context).context;
    final sms = paid.sms;
    final (name, note) = item.paidAs(
      who: sms?.name ?? '',
      account: sms?.account ?? '',
    );
    final entry = Entry(
      id: store.newId(),
      income: false,
      amount: paid.amount,
      fee: sms?.fee ?? 0,
      name: name,
      categoryId: item.categoryId,
      method: paid.method,
      date: sms?.date ?? store.now,
      note: note,
      ref: sms?.ref,
      source: paid.source,
      photos: paid.photos,
    );
    final ok = await trySave(context, store.payItem(item, entry));
    if (mounted) setState(() => _ticked = false);
    if (!ok || !page.mounted) return;
    final next = item.monthly ? item.nextMonth(entry.date).due : null;
    await showSuccess(
      page,
      'Expense saved',
      '$name, TSh ${money(entry.total)}'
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

/// Majibu ya "Did you pay?".
class _Paid {
  const _Paid(this.amount, this.method, this.source, this.sms, this.photos);
  final int amount;
  final String method;
  final String? source;
  final ParsedSms? sms;
  final List<String> photos;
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
  final _text = TextEditingController();
  String _method = payMethods.first;
  String? _source;
  List<String> _photos = const [];
  ParsedSms? _found;
  String? _problem;
  bool _missing = false;
  bool _noSource = false;

  bool get _cash => _method == payMethods.first;

  // Ukirudi kwenye cash, SMS haihesabiwi
  ParsedSms? get _sms => _cash ? null : _found;

  @override
  void dispose() {
    _amount.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      setState(() => _problem = 'Copy the SMS first, then press Paste');
      return;
    }
    FocusScope.of(context).unfocus();
    _text.text = text;
    _read(text);
  }

  void _read(String text) {
    final list = parseSms(text);
    final sms = list.length == 1 ? list.single : null;
    String? problem;
    if (text.trim().isEmpty) {
      problem = null;
    } else if (list.isEmpty) {
      problem = 'No amount found in this SMS';
    } else if (sms == null) {
      problem = 'Paste the SMS of one payment only';
    } else if (sms.income) {
      problem = 'This SMS is for money you received';
    } else if (StoreScope.read(context).isRefUsed(sms.ref)) {
      problem = 'This SMS is already saved';
    }
    setState(() {
      _problem = problem;
      _found = problem == null ? sms : null;
      if (_found != null) {
        _amount.text = money(_found!.amount);
        _missing = false;
      }
    });
  }

  void _paid() {
    final cents = parseMoney(_amount.text) ?? 0;
    final noSource = sourceMissing(StoreScope.read(context), _source);
    final badSms = !_cash && _problem != null && _text.text.trim().isNotEmpty;
    if (cents == 0 || noSource || badSms) {
      HapticFeedback.mediumImpact();
      setState(() {
        _missing = cents == 0;
        _noSource = noSource;
      });
      return;
    }
    Navigator.pop(
      context,
      _Paid(cents, _method, sourceToSave(_source), _sms, _photos),
    );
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
          MethodPicker(
            label: 'Paid by',
            selected: _method,
            onPick: (m) => setState(() => _method = m),
          ),
          AnimatedSize(
            duration: motion(context, 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _cash
                ? const SizedBox(width: double.infinity)
                : _smsPart(context),
          ),
          const SizedBox(height: 10),
          LabeledField(
            label: _missing ? 'Write the amount you paid' : 'Amount paid',
            child: TextField(
              controller: _amount,
              readOnly: _sms != null,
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
          PhotoField(
            photos: _photos,
            onChanged: (p) => setState(() => _photos = p),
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

  Widget _smsPart(BuildContext context) {
    final sms = _sms;
    final fee = sms?.fee ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabeledField(
            label: 'Payment SMS',
            child: TextField(
              controller: _text,
              minLines: 2,
              maxLines: sms == null ? 3 : 2,
              onChanged: _read,
              style: const TextStyle(fontSize: 13, height: 1.4),
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: 'Paste SMS',
                  onPressed: _paste,
                  icon: const Icon(Icons.content_paste, size: 18),
                ),
              ),
            ),
          ),
          if (_problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _problem!,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (sms != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: lightYellow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                [
                  if (sms.name.isNotEmpty) 'Paid to ${sms.name}',
                  if (sms.date != null)
                    '${fullDay(sms.date!)}, ${clockTime(sms.date!)}',
                  if (fee > 0) 'Fee ${money(fee)}',
                  if (sms.ref != null) 'Ref ${sms.ref}',
                  if (sms.name.isNotEmpty) 'Note: ${widget.item.name}',
                ].join('\n'),
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
            ),
        ],
      ),
    );
  }
}
