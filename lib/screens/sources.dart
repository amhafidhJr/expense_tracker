import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../period.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_details.dart';
import 'loan_details.dart';

/// Kadi moja ya "Money from" kwenye Reports.
class SourceCard extends StatelessWidget {
  const SourceCard(this.source, {super.key, required this.period});
  final SourceReport source;
  final Period period;

  @override
  Widget build(BuildContext context) {
    final s = source;
    final times = s.count == 1 ? 'once' : '${s.count} times';
    return AppCard(
      child: InkWell(
        onTap: () => openPage(context, SourceScreen(s.name, period: period)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  const RoundIcon(Icons.south_west, dark: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.name ?? 'Not chosen',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18, color: grey),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _box('Received', s.received, paper),
                  const SizedBox(width: 10),
                  _box(
                    s.count == 0 ? 'Not used' : 'Used, $times',
                    s.used,
                    lightYellow,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _box(String label, int cents, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: grey),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUp(
              cents,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Kila kitu pesa hii ilitumika kwa muda huu.
class SourceScreen extends StatelessWidget {
  const SourceScreen(this.name, {super.key, required this.period});

  /// null = matumizi ambayo hayajachaguliwa chanzo.
  final String? name;
  final Period period;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final s = store.sourceReport(name, period);
    final items = <(DateTime, Object)>[
      for (final e in s.entries) (e.date, e),
      for (final l in s.loans) (l.date, l),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return Scaffold(
      body: Column(
        children: [
          YellowTop(child: TopBar(name ?? 'Not chosen', back: true)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              children: [
                _top(s),
                if (s.incomes.isNotEmpty) ...[
                  const SectionTitle('Received'),
                  _entries(context, s.incomes),
                ],
                const SectionTitle('Used for'),
                if (items.isEmpty)
                  EmptyNote(
                    period.isMonth
                        ? 'Not used this month'
                        : 'Not used on these dates',
                  ),
                if (items.isNotEmpty)
                  AppCard(
                    child: Column(
                      children: [
                        for (final (i, (_, item)) in items.indexed)
                          switch (item) {
                            final Entry e => EntryTile(
                              e,
                              last: i == items.length - 1,
                              onTap: () => openEntry(context, e),
                            ),
                            final Loan l => _LoanTile(
                              l,
                              last: i == items.length - 1,
                            ),
                            _ => const SizedBox.shrink(),
                          },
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

  Widget _entries(BuildContext context, List<Entry> list) => AppCard(
    child: Column(
      children: [
        for (final (i, e) in list.indexed)
          EntryTile(
            e,
            last: i == list.length - 1,
            onTap: () => openEntry(context, e),
          ),
      ],
    ),
  );

  Widget _top(SourceReport s) => Container(
    padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
    decoration: BoxDecoration(
      color: black,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          period.fullLabel,
          style: const TextStyle(fontSize: 13, color: Color(0xFFF5EBCB)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (name != null) ...[
              _sum('Received', s.received),
              const SizedBox(width: 12),
            ],
            _sum('Used', s.used),
          ],
        ),
      ],
    ),
  );

  Widget _sum(String label, int cents) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color(0xFFF5EBCB)),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: CountUp(
            cents,
            style: const TextStyle(
              fontSize: 23,
              height: 1.3,
              color: gold,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _LoanTile extends StatelessWidget {
  const _LoanTile(this.loan, {required this.last});
  final Loan loan;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => openPage(context, LoanDetailsScreen(loan.id)),
    child: Container(
      constraints: const BoxConstraints(minHeight: 54),
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          const RoundIcon(Icons.swap_horiz),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loan.person,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${shortDay(loan.date)} · Loan I gave',
                  style: const TextStyle(fontSize: 12, color: grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '− ${money(loan.amount)}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFeatures: figures,
            ),
          ),
        ],
      ),
    ),
  );
}
