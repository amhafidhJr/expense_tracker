import 'package:flutter/material.dart';

import '../format.dart';
import '../period.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Kuchagua tarehe za ripoti.
class ReportDates extends StatefulWidget {
  const ReportDates(this.current, {super.key});
  final Period current;

  @override
  State<ReportDates> createState() => _ReportDatesState();
}

class _ReportDatesState extends State<ReportDates> {
  late DateTime _from = widget.current.from;
  late DateTime _to;
  late bool _own;

  // Zinazotumika sana. Wiki inaanza Jumatatu
  static List<(String, Period)> _ready(DateTime now) => [
    ('Today', Period(now, now)),
    (
      'This week',
      Period(DateTime(now.year, now.month, now.day - now.weekday + 1), now),
    ),
    ('This month', Period.month(now)),
    ('Last month', Period.month(DateTime(now.year, now.month - 1))),
    ('This year', Period(DateTime(now.year), now)),
  ];

  @override
  void initState() {
    super.initState();
    final now = StoreScope.read(context).now;
    // Mwezi huu haujaisha, tarehe ziishie leo
    _to = widget.current.to.isAfter(now) ? now : widget.current.to;
    _own =
        !widget.current.isMonth &&
        !_ready(now).any((r) => r.$2 == widget.current);
  }

  void _use(Period period) => Navigator.pop(context, period);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = store.now;
    var marked = _own;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Report dates',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            children: [
              for (final (name, period) in _ready(now))
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(name),
                  // Tarehe 1 au Jumatatu mbili zinaweza kufanana, weka moja
                  selected: !marked && (marked = period == widget.current),
                  onSelected: (_) => _use(period),
                ),
              ChoiceChip(
                showCheckmark: false,
                label: const Text('Choose dates'),
                selected: _own,
                onSelected: (_) => setState(() => _own = true),
              ),
            ],
          ),
          AnimatedSize(
            duration: motion(context, 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_own
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DateField(
                                label: 'From',
                                value: _from,
                                last: now,
                                onPick: (d) => setState(() {
                                  _from = d;
                                  if (_to.isBefore(d)) _to = d;
                                }),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DateField(
                                label: 'To',
                                value: _to,
                                last: now,
                                onPick: (d) => setState(() {
                                  _to = d;
                                  if (_from.isAfter(d)) _from = d;
                                }),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PressScale(
                          child: FilledButton(
                            onPressed: () => _use(Period(_from, _to)),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Show report'),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          const Text('Months', style: TextStyle(fontSize: 13, color: grey)),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final m in store.months)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(shortMonth(m)),
                      selected: !_own && Period.month(m) == widget.current,
                      onSelected: (_) => _use(Period.month(m)),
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
