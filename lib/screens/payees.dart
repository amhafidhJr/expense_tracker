import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../format.dart';
import '../pdf_report.dart';
import '../period.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_details.dart';

/// Orodha ya watu na bili zilizolipwa, kubwa kwanza.
class PayeeList extends StatefulWidget {
  const PayeeList({super.key, required this.period});
  final Period period;

  @override
  State<PayeeList> createState() => _PayeeListState();
}

class _PayeeListState extends State<PayeeList> {
  bool _allTime = false;
  String? _category;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final period = _allTime ? null : widget.period;
    final all = store.payees(period: period);
    final used = {
      for (final p in all)
        for (final e in p.entries) e.categoryId,
    };
    final categories = store
        .categories(income: false)
        .where((c) => used.contains(c.id))
        .toList();
    // Aina iliyochaguliwa inaweza isiwepo muda mwingine
    final picked = used.contains(_category) ? _category : null;
    final list = picked == null
        ? all
        : store.payees(period: period, categoryId: picked);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            ChoiceChip(
              label: Text(widget.period.label(store.now)),
              selected: !_allTime,
              onSelected: (_) => setState(() => _allTime = false),
            ),
            ChoiceChip(
              label: const Text('All time'),
              selected: _allTime,
              onSelected: (_) => setState(() => _allTime = true),
            ),
          ],
        ),
        if (categories.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (id, name, icon) in [
                  (null, 'Everything', Icons.apps),
                  for (final c in categories) (c.id, c.name, iconFor(c.icon)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: id == picked
                          ? null
                          : Icon(icon, size: 16, color: black),
                      label: Text(name),
                      selected: id == picked,
                      onSelected: (_) => setState(() => _category = id),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Center(
            child: EmptyNote(
              period == null
                  ? 'Nobody paid yet'
                  : period.isMonth
                  ? 'Nobody paid this month'
                  : 'Nobody paid on these dates',
            ),
          )
        else
          AppCard(
            child: Column(
              children: [
                for (final (i, p) in list.indexed)
                  FadeIn(
                    key: ValueKey(p.name.toLowerCase()),
                    index: i,
                    child: _row(p, store, period, picked, i == list.length - 1),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _row(
    PayeeReport p,
    Store store,
    Period? period,
    String? categoryId,
    bool last,
  ) {
    final category = store.category(p.entries.first.categoryId, income: false);
    final times = p.entries.length == 1
        ? '1 payment'
        : '${p.entries.length} payments';
    return InkWell(
      onTap: () => openPage(
        context,
        PayeeScreen(p.name, period: period, categoryId: categoryId),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: line)),
        ),
        child: Row(
          children: [
            RoundIcon(iconFor(category.icon)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$times · ${category.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              money(p.total),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: figures,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: grey),
          ],
        ),
      ),
    );
  }
}

/// Ripoti ya mtu mmoja au bili moja.
class PayeeScreen extends StatefulWidget {
  const PayeeScreen(
    this.name, {
    super.key,
    required this.period,
    this.categoryId,
  });

  final String name;

  /// null = muda wote.
  final Period? period;
  final String? categoryId;

  @override
  State<PayeeScreen> createState() => _PayeeScreenState();
}

class _PayeeScreenState extends State<PayeeScreen> {
  bool _printing = false;

  Future<void> _print(Store store, PayeeReport p, String period) async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      await Printing.layoutPdf(
        name: 'Payments ${p.name}',
        onLayout: (_) => buildPayeePdf(store, p, period),
      );
    } catch (_) {
      if (mounted) await showAlert(context, 'Could not open printing');
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final dates = widget.period;
    final period = dates?.fullLabel ?? 'All time';
    final p = store.payee(
      widget.name,
      period: dates,
      categoryId: widget.categoryId,
    );
    const soft = TextStyle(fontSize: 13, color: Color(0xFFF5EBCB));
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: TopBar(
              widget.name,
              back: true,
              actions: [
                IconButton(
                  tooltip: 'Print report',
                  onPressed: p.entries.isEmpty || _printing
                      ? null
                      : () => _print(store, p, period),
                  icon: const Icon(Icons.print_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              children: [
                Container(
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
                          const Expanded(child: Text('Paid', style: soft)),
                          Text(period, style: soft),
                        ],
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: CountUp(
                          p.total,
                          style: const TextStyle(
                            fontSize: 29,
                            height: 1.3,
                            color: gold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Payments'),
                if (p.entries.isEmpty)
                  const EmptyNote('No payments')
                else
                  AppCard(
                    child: Column(
                      children: [
                        for (final (i, e) in p.entries.indexed)
                          EntryTile(
                            e,
                            last: i == p.entries.length - 1,
                            onTap: () => openEntry(context, e),
                          ),
                      ],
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
