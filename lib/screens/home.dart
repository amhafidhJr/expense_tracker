import 'package:flutter/material.dart';

import '../format.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'backup.dart';
import 'change_pin.dart';
import 'entry_form.dart';
import 'paste_sms.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSeeAll});
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final report = store.report(monthOf(store.now));
    final recent = store.entries.take(5).toList();
    return Column(
      children: [
        _Balance(report),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            children: [
              Row(
                children: [
                  _Action(
                    'Paste SMS',
                    Icons.sms_outlined,
                    dark: true,
                    onTap: () => openPage(context, const PasteSmsScreen()),
                  ),
                  const SizedBox(width: 10),
                  _Action(
                    'Cash',
                    Icons.payments_outlined,
                    onTap: () =>
                        openPage(context, const EntryFormScreen(income: false)),
                  ),
                  const SizedBox(width: 10),
                  _Action(
                    'Income',
                    Icons.south_west,
                    onTap: () =>
                        openPage(context, const EntryFormScreen(income: true)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recent',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onSeeAll,
                    style: TextButton.styleFrom(
                      foregroundColor: black,
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Text(
                      'See all',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              if (recent.isEmpty) const EmptyNote('No records yet'),
              for (final (i, e) in recent.indexed)
                FadeIn(
                  key: ValueKey(e.id),
                  index: i,
                  child: EntryTile(
                    e,
                    onTap: () => openPage(
                      context,
                      EntryFormScreen(income: e.income, entry: e),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance(this.report);
  final MonthReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final used = r.received == 0
        ? (r.spent > 0 ? 1.0 : 0.0)
        : r.spent / r.received;
    return YellowTop(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Balance, ${monthName(r.month)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Change PIN',
                  onPressed: () => openPage(context, const ChangePinScreen()),
                  icon: const Icon(Icons.lock_outline),
                ),
                IconButton(
                  tooltip: 'Backup',
                  onPressed: () => openPage(context, const BackupScreen()),
                  icon: const Icon(Icons.backup_outlined),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text(
                    'TSh ',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  CountUp(
                    r.balance,
                    style: const TextStyle(
                      fontSize: 46,
                      height: 1.15,
                      letterSpacing: -1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  height: 12,
                  child: GrowBar(value: used, color: black, height: 12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _sum('Spent', r.spent, CrossAxisAlignment.start),
                _sum('Received', r.received, CrossAxisAlignment.end),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sum(String label, int cents, CrossAxisAlignment side) => Expanded(
    child: Column(
      crossAxisAlignment: side,
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        CountUp(
          cents,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.icon, {required this.onTap, this.dark = false});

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
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: black, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
              child: Column(
                children: [
                  Icon(icon, color: color),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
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
