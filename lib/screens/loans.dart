import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'loan_details.dart';
import 'loan_form.dart';

class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final gave = store.loans.where((l) => l.given && !l.done).toList();
    final took = store.loans.where((l) => !l.given && !l.done).toList();
    final done = store.loans.where((l) => l.done).toList();
    return Column(
      children: [
        YellowTop(
          child: TopBar(
            'Loans',
            actions: [
              IconButton(
                tooltip: 'New loan',
                onPressed: () => openPage(context, const LoanFormScreen()),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              Row(
                children: [
                  _Total(
                    'Owed to me',
                    store.loansLeft(given: true),
                    background: black,
                    color: gold,
                    labelColor: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  _Total(
                    'I owe',
                    store.loansLeft(given: false),
                    background: yellow,
                    color: black,
                    labelColor: black,
                  ),
                ],
              ),
              if (store.loans.isEmpty) const EmptyNote('No loans yet'),
              for (final (title, list) in [
                ('I gave', gave),
                ('I borrowed', took),
              ])
                if (list.isNotEmpty) ...[
                  SectionTitle(title),
                  for (final (i, l) in list.indexed)
                    FadeIn(
                      key: ValueKey(l.id),
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _LoanCard(l),
                      ),
                    ),
                ],
              if (done.isNotEmpty) ...[
                const SectionTitle('Paid'),
                AppCard(
                  child: Column(
                    children: [
                      for (final (i, l) in done.indexed)
                        _PaidRow(l, last: i == done.length - 1),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(
    this.label,
    this.cents, {
    required this.background,
    required this.color,
    required this.labelColor,
  });

  final String label;
  final int cents;
  final Color background;
  final Color color;
  final Color labelColor;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: labelColor)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUp(
              cents,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LoanCard extends StatelessWidget {
  const _LoanCard(this.loan);
  final Loan loan;

  @override
  Widget build(BuildContext context) {
    final l = loan;
    final late = l.isLate(StoreScope.of(context).now);
    final due = l.due;
    const small = TextStyle(fontSize: 12, color: grey, fontFeatures: figures);
    return AppCard(
      child: InkWell(
        onTap: () => openPage(context, LoanDetailsScreen(l.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  RoundIcon(l.given ? Icons.north_east : Icons.south_west),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.person,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${shortDay(l.date)} · ${l.method}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: small,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        money(l.left),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFeatures: figures,
                        ),
                      ),
                      const Text('left', style: small),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 11),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: ColoredBox(
                  color: line,
                  child: SizedBox(
                    height: 6,
                    child: GrowBar(
                      value: l.paid / l.amount,
                      color: black,
                      height: 6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${money(l.paid)} of ${money(l.amount)} paid',
                      style: small,
                    ),
                  ),
                  if (due != null)
                    Text(
                      '${late ? 'Late, was due' : 'Due'} ${shortDay(due)}',
                      style: small.copyWith(
                        color: black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaidRow extends StatelessWidget {
  const _PaidRow(this.loan, {required this.last});
  final Loan loan;
  final bool last;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
    shape: last ? null : const Border(bottom: BorderSide(color: line)),
    leading: const RoundIcon(Icons.check),
    title: Text(loan.person, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      '${loan.given ? 'I gave' : 'I borrowed'} · ${loan.method}',
      style: const TextStyle(fontSize: 12, color: grey),
    ),
    trailing: Text(
      money(loan.amount),
      style: const TextStyle(
        fontFamily: appFont,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: black,
      ),
    ),
    onTap: () => openPage(context, LoanDetailsScreen(loan.id)),
  );
}
