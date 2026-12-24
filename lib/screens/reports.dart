import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../format.dart';
import '../pdf_report.dart';
import '../period.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'payees.dart';
import 'report_dates.dart';
import 'sources.dart';

enum _View { charts, table, sources, payees }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Period? _picked;
  _View _view = _View.charts;
  bool _printing = false;

  Future<void> _pickDates(Period current) async {
    final period = await showModalBottomSheet<Period>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReportDates(current),
    );
    if (period != null && mounted) setState(() => _picked = period);
  }

  Future<void> _print(Store store, PeriodReport report) async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      await Printing.layoutPdf(
        name: 'Expense report ${report.period.fullLabel}',
        onLayout: (_) => buildReportPdf(store, report),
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
    final period = _picked ?? Period.month(store.now);
    final report = store.report(period);
    final months = store.compare(period);
    return Column(
      children: [
        YellowTop(
          child: TopBar(
            'Reports',
            actions: [
              TextButton.icon(
                onPressed: () => _pickDates(period),
                style: TextButton.styleFrom(
                  foregroundColor: black,
                  minimumSize: const Size(48, 48),
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.expand_more, size: 18),
                label: Text(
                  period.label(store.now),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Print report',
                onPressed: report.entries.isEmpty || _printing
                    ? null
                    : () => _print(store, report),
                icon: const Icon(Icons.print_outlined),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_View>(
              showSelectedIcon: false,
              style: segmentStyle,
              segments: [
                for (final (view, text) in const [
                  (_View.charts, 'Charts'),
                  (_View.table, 'Table'),
                  (_View.sources, 'Money from'),
                  (_View.payees, 'Paid to'),
                ])
                  ButtonSegment(
                    value: view,
                    label: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
                  ),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: motion(context, 260),
            child: ListView(
              key: ValueKey('${period.from} ${period.to} $_view'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (_view == _View.sources)
                  ..._sources(store, period)
                else if (_view == _View.payees)
                  PayeeList(period: period)
                else if (report.entries.isEmpty)
                  EmptyNote(period.none)
                else if (_view == _View.table)
                  ..._tables(store, report, months)
                else
                  ..._charts(report, months),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _sources(Store store, Period period) {
    final list = store.sourceReports(period);
    final none = store.sourceReport(null, period);
    if (list.isEmpty && none.count == 0) {
      return [EmptyNote(period.none)];
    }
    return [
      const SizedBox(height: 12),
      for (final (i, s) in list.indexed)
        FadeIn(
          key: ValueKey(s.name),
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SourceCard(s, period: period),
          ),
        ),
      if (none.count > 0)
        AppCard(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            leading: const RoundIcon(Icons.question_mark),
            title: const Text('Not chosen'),
            subtitle: Text(
              none.count == 1 ? '1 expense' : '${none.count} expenses',
              style: const TextStyle(fontSize: 12, color: grey),
            ),
            trailing: Text(
              money(none.used),
              style: const TextStyle(
                fontFamily: appFont,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: black,
              ),
            ),
            onTap: () => openPage(context, SourceScreen(null, period: period)),
          ),
        ),
    ];
  }

  List<Widget> _charts(PeriodReport r, List<PeriodReport> months) {
    final top = math.max(1, math.max(r.received, r.spent));
    final biggest = r.byCategory.isEmpty ? 1 : r.byCategory.first.$2;
    return [
      const SectionTitle('Received and spent'),
      _card([
        _BarRow(
          label: 'Received',
          value: r.received / top,
          text: money(r.received),
        ),
        _BarRow(
          label: 'Spent',
          value: r.spent / top,
          text: money(r.spent),
          dark: true,
        ),
      ]),
      if (months.length > 1) ...[
        const SectionTitle('Month by month'),
        _card([_Months(months)]),
      ],
      if (r.byCategory.isNotEmpty) ...[
        const SectionTitle('Spent by category'),
        _card([
          for (final (i, (c, sum, _)) in r.byCategory.indexed)
            _BarRow(
              label: c.name,
              value: sum / biggest,
              text: money(sum),
              share: '${r.share(sum)}%',
              dark: i == 0,
            ),
        ]),
        if (r.steps.length > 1) ...[
          SectionTitle(r.byDay ? 'Spent by day' : 'Spent by week'),
          _card([_Steps(r.steps)]),
        ],
      ],
    ];
  }

  Widget _card(List<Widget> children) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(children: children),
  );

  List<Widget> _tables(
    Store store,
    PeriodReport r,
    List<PeriodReport> months,
  ) => [
    if (months.length > 1) ...[
      const SectionTitle('Month by month'),
      _ReportTable(
        widths: const [34, 33, 33],
        right: const {1, 2},
        head: const ['Month', 'Received', 'Spent'],
        rows: [
          for (final m in months)
            [
              m.period.label(store.now),
              money(m.received),
              money(m.spent),
            ],
        ],
        foot: [
          'Total',
          money(months.fold(0, (sum, m) => sum + m.received)),
          money(months.fold(0, (sum, m) => sum + m.spent)),
        ],
      ),
    ],
    if (r.byCategory.isNotEmpty) ...[
      const SectionTitle('Spent'),
      _ReportTable(
        widths: const [32, 21, 29, 18],
        right: const {1, 2, 3},
        head: const ['Category', 'Records', 'Amount', 'Share'],
        rows: [
          for (final (c, sum, count) in r.byCategory)
            [c.name, '$count', money(sum), '${r.share(sum)}%'],
        ],
        foot: ['Total', '${r.spentCount}', money(r.spent), '100%'],
      ),
    ],
    const SectionTitle('All records'),
    _ReportTable(
      widths: const [19, 33, 25, 23],
      right: const {2, 3},
      wrap: 1,
      head: const ['Date', 'Details', 'Received', 'Spent'],
      rows: [
        for (final e in r.entries)
          [
            e.date.year == store.now.year ? shortDay(e.date) : fullDay(e.date),
            e.name.isEmpty
                ? store.category(e.categoryId, income: e.income).name
                : e.name,
            e.income ? money(e.total) : '',
            e.income ? '' : money(e.total),
          ],
      ],
      foot: ['Total', '', money(r.received), money(r.spent)],
    ),
  ];
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.text,
    this.share,
    this.dark = false,
  });

  final String label;
  final double value;
  final String text;
  final String? share;
  final bool dark;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(
          width: 74,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: GrowBar(value: value, color: dark ? black : yellow),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 68),
          child: Text(
            text,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: figures,
            ),
          ),
        ),
        if (share != null)
          SizedBox(
            width: 42,
            child: Text(
              share!,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, color: grey),
            ),
          ),
      ],
    ),
  );
}

/// Kilichoingia na kilichotumika, mwezi kwa mwezi.
class _Months extends StatelessWidget {
  const _Months(this.months);
  final List<PeriodReport> months;

  @override
  Widget build(BuildContext context) {
    final top = months.fold(
      1,
      (m, r) => math.max(m, math.max(r.received, r.spent)),
    );
    return Column(
      children: [
        Row(
          children: [
            _key(yellow, 'Received'),
            const SizedBox(width: 16),
            _key(black, 'Spent'),
          ],
        ),
        for (final m in months)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    shortMonth(m.period.from).substring(0, 3),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _bar(m.received / top, m.received, yellow),
                      const SizedBox(height: 3),
                      _bar(m.spent / top, m.spent, black),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _key(Color color, String text) => Row(
    children: [
      Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontSize: 12, color: grey)),
    ],
  );

  Widget _bar(double value, int cents, Color color) => Row(
    children: [
      Expanded(
        child: GrowBar(value: value, color: color, height: 12),
      ),
      const SizedBox(width: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 72),
        child: Text(
          money(cents),
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFeatures: figures,
          ),
        ),
      ),
    ],
  );
}

/// Kilichotumika kwa siku au kwa wiki.
class _Steps extends StatelessWidget {
  const _Steps(this.steps);
  final List<(String, int)> steps;

  @override
  Widget build(BuildContext context) {
    final top = steps.fold(1, (m, s) => math.max(m, s.$2));
    final many = steps.length > 4;
    Widget cell(Widget child) => Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: many ? 1 : 3),
        child: child,
      ),
    );
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (_, v) in steps)
              cell(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        many ? (v == 0 ? '' : shortMoney(v)) : money(v),
                        style: TextStyle(
                          fontSize: many ? 10 : 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: v / top),
                      duration: motion(context, 750),
                      curve: Curves.easeOutCubic,
                      builder: (_, t, _) => Container(
                        width: many ? 20 : 44,
                        height: 84 * t,
                        decoration: BoxDecoration(
                          color: v == top ? black : yellow,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        Container(height: 1.5, color: black),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final (label, _) in steps)
              cell(
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 12, color: grey),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({
    required this.widths,
    required this.right,
    required this.head,
    required this.rows,
    required this.foot,
    this.wrap,
  });

  final List<double> widths;
  final Set<int> right;
  final List<String> head;
  final List<List<String>> rows;
  final List<String> foot;

  /// Safu ya maneno marefu, inaruhusiwa mistari miwili.
  final int? wrap;

  // Namba zisikatike mistari miwili kwenye simu ndogo
  Widget _cell(
    String text, {
    required bool right,
    required bool shrink,
    required TextStyle style,
  }) {
    if (!shrink) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return Align(
      alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, maxLines: 1, style: style),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    TableRow row(
      List<String> cells, {
      bool isHead = false,
      bool isFoot = false,
    }) => TableRow(
      decoration: BoxDecoration(
        color: isHead ? lightYellow : null,
        border: Border(
          bottom: isFoot
              ? BorderSide.none
              : BorderSide(color: isHead ? black : line),
          top: isFoot ? const BorderSide(color: black) : BorderSide.none,
        ),
      ),
      children: [
        for (final (i, text) in cells.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: _cell(
              text,
              right: right.contains(i),
              shrink:
                  isHead ||
                  (i != wrap && (wrap != null || i > 0 || !text.contains(' '))),
              style: TextStyle(
                fontSize: isHead ? 12 : 14,
                fontWeight: isHead || isFoot
                    ? FontWeight.w700
                    : (i == 0 ? FontWeight.w500 : FontWeight.w400),
                fontFeatures: figures,
              ),
            ),
          ),
      ],
    );
    return FadeIn(
      child: AppCard(
        child: Table(
          columnWidths: {
            for (final (i, w) in widths.indexed) i: FlexColumnWidth(w),
          },
          children: [
            row(head, isHead: true),
            for (final cells in rows) row(cells),
            row(foot, isFoot: true),
          ],
        ),
      ),
    );
  }
}
