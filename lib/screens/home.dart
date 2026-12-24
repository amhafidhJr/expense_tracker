import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../period.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_details.dart';
import 'entry_form.dart';
import 'loan_form.dart';
import 'notes.dart';
import 'paste_sms.dart';
import 'settings.dart';
import 'to_pay.dart';
import 'to_pay_form.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSeeAll, required this.onLoans});
  final VoidCallback onSeeAll;
  final VoidCallback onLoans;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final report = store.report(Period.month(store.now));
    final recent = store.entries.take(6).toList();
    return Column(
      children: [
        AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: SafeArea(
            bottom: false,
            child: TopBar(
              report.period.fullLabel,
              actions: [
                IconButton(
                  tooltip: 'Notes',
                  onPressed: () => openPage(context, const NotesScreen()),
                  icon: const Icon(Icons.description_outlined),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => openPage(context, const SettingsScreen()),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            children: [
              _MonthCard(report),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Action(
                    'SMS',
                    Icons.sms_outlined,
                    dark: true,
                    onTap: () => openPage(context, const PasteSmsScreen()),
                  ),
                  const SizedBox(width: 8),
                  _Action(
                    'Cash',
                    Icons.payments_outlined,
                    onTap: () =>
                        openPage(context, const EntryFormScreen(income: false)),
                  ),
                  const SizedBox(width: 8),
                  _Action(
                    'Income',
                    Icons.south_west,
                    onTap: () =>
                        openPage(context, const EntryFormScreen(income: true)),
                  ),
                  const SizedBox(width: 8),
                  _Action(
                    'Loan',
                    Icons.swap_horiz,
                    onTap: () => openPage(context, const LoanFormScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _LoansCard(
                owedToMe: store.loansLeft(given: true),
                iOwe: store.loansLeft(given: false),
                onTap: onLoans,
              ),
              const SizedBox(height: 4),
              SectionTitle(
                'To pay',
                trailing: TextButton(
                  onPressed: () => openPage(context, const ToPayScreen()),
                  style: TextButton.styleFrom(
                    foregroundColor: black,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(48, 36),
                  ),
                  child: Text(
                    store.toPay.length > 2
                        ? 'See all ${store.toPay.length}'
                        : 'Open list',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (store.toPay.isEmpty)
                AppCard(
                  child: ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    leading: const RoundIcon(Icons.add),
                    title: const Text('Add something to pay'),
                    onTap: () => openPage(context, const ToPayFormScreen()),
                  ),
                )
              else
                ToPayCard(
                  store.toPay.take(2).toList(),
                  totalOf: store.toPay,
                ),
              const SizedBox(height: 4),
              SectionTitle(
                'Recent',
                trailing: TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    foregroundColor: black,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(48, 36),
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              AppCard(
                child: Column(
                  children: [
                    if (recent.isEmpty) const EmptyNote('No records yet'),
                    for (final (i, e) in recent.indexed)
                      FadeIn(
                        key: ValueKey(e.id),
                        index: i,
                        child: EntryTile(
                          e,
                          last: i == recent.length - 1,
                          onTap: () => openEntry(context, e),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard(this.report);
  final PeriodReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final top = r.byCategory.isEmpty ? null : r.byCategory.first;
    final share = top == null ? 0 : r.share(top.$2);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: black,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: share / 100),
            duration: motion(context, 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) =>
                CustomPaint(painter: _RingPainter(v), child: child),
            child: SizedBox.square(
              dimension: 136,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _center(top?.$1.name, share),
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sum('Received', Icons.south_west, r.received),
                const SizedBox(height: 14),
                _sum('Spent', Icons.north_east, r.spent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _soft = TextStyle(fontSize: 12, color: Color(0xFFF5EBCB));

  Widget _center(String? name, int share) => name == null
      ? const Text(
          'Nothing\nspent yet',
          textAlign: TextAlign.center,
          style: _soft,
        )
      : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name, style: _soft.copyWith(fontWeight: FontWeight.w500)),
            Text(
              '$share%',
              style: const TextStyle(
                fontSize: 28,
                height: 1.2,
                color: gold,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Text('of spending', style: _soft),
          ],
        );

  Widget _sum(String label, IconData icon, int cents) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 14, color: _soft.color),
          const SizedBox(width: 5),
          Text(label, style: _soft.copyWith(fontSize: 13)),
        ],
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: CountUp(
          cents,
          style: const TextStyle(
            fontSize: 24,
            height: 1.25,
            letterSpacing: -.5,
            color: gold,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF38321F);
    final area = (Offset.zero & size).deflate(6);
    canvas.drawArc(area, 0, math.pi * 2, false, paint);
    if (value <= 0) return;
    canvas.drawArc(
      area,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      paint..color = gold,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

class _LoansCard extends StatelessWidget {
  const _LoansCard({
    required this.owedToMe,
    required this.iOwe,
    required this.onTap,
  });

  final int owedToMe;
  final int iOwe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            _side('Owed to me', owedToMe, Icons.north_east),
            Container(width: 1, height: 34, color: line),
            const SizedBox(width: 14),
            _side('I owe', iOwe, Icons.south_west),
          ],
        ),
      ),
    ),
  );

  Widget _side(String label, int cents, IconData icon) => Expanded(
    child: Row(
      children: [
        RoundIcon(icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: grey)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  money(cents),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: figures,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(
    this.label,
    this.icon, {
    required this.onTap,
    this.dark = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? yellow : black;
    return Expanded(
      child: PressScale(
        child: Material(
          color: dark ? black : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: dark ? black : line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
              child: Column(
                children: [
                  Icon(icon, size: 19, color: color),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
