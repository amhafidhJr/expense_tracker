import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../format.dart';
import '../pdf_report.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'payees.dart';
import 'sources.dart';

enum _View { charts, table, sources, payees }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime? _picked;
  _View _view = _View.charts;
  bool _printing = false;

  Future<void> _pickMonth(Store store, DateTime current) async {
    final month = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final m in store.months)
              ListTile(
                title: Text(monthName(m)),
                trailing: m == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, m),
              ),
          ],
        ),
      ),
    );
    if (month != null && mounted) setState(() => _picked = month);
  }

  Future<void> _print(Store store, MonthReport report) async {
    if (_printing) return;
    setState(() => _printing = true);
    try {
      final month = report.month;
      await Printing.layoutPdf(
        name: 'Expense report ${month.year}-${two(month.month)}',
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
    final month = _picked ?? monthOf(store.now);
    final report = store.report(month);
    return Column(
      children: [
        YellowTop(
          child: TopBar(
            'Reports',
            actions: [
              TextButton.icon(
                onPressed: () => _pickMonth(store, month),
                style: TextButton.styleFrom(
                  foregroundColor: black,
                  minimumSize: const Size(48, 48),
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.expand_more, size: 18),
                label: Text(
                  shortMonth(month),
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
              key: ValueKey('$month $_view'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (_view == _View.sources)
                  ..._sources(store, month)
                else if (_view == _View.payees)
                  PayeeList(month: month)
                else if (report.entries.isEmpty)
                  const EmptyNote('No records this month')
                else if (_view == _View.table)
                  ..._tables(report, store.compare(month))
                else
                  ..._charts(report, store.compare(month)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _sources(Store store, DateTime month) {
    final list = store.sourceReports(month);
    final none = store.sourceReport(null, month);
    if (list.isEmpty && none.count == 0) {
      return const [EmptyNote('No records this month')];
    }
    return [
      const SizedBox(height: 12),
      for (final (i, s) in list.indexed)
        FadeIn(
          key: ValueKey(s.name),
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SourceCard(s, month: month),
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
            onTap: () => openPage(context, SourceScreen(null, month: month)),
          ),
        ),
    ];
  }

  List<Widget> _charts(MonthReport r, List<MonthReport> months) {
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
        const SectionTitle('Spent by week'),
        _card([_Weeks(r)]),
      ],
    ];
  }

  Widget _card(List<Widget> children) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    child: Column(children: children),
  );

  List<Widget> _tables(MonthReport r, List<MonthReport> months) => [
    if (months.length > 1) ...[
      const SectionTitle('Month by month'),
      _ReportTable(
        widths: const [34, 33, 33],
        right: const {1, 2},
        head: const ['Month', 'Received', 'Spent'],
        rows: [
          for (final m in months)
            [shortMonth(m.month), money(m.received), money(m.spent)],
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
    if (r.received > 0) ...[
      const SectionTitle('Received'),
      _ReportTable(
        widths: const [42, 24, 34],
        right: const {2},
        head: const ['From', 'Date', 'Amount'],
        rows: [
          for (final e in r.entries.where((e) => e.income))
            [
              e.name.isEmpty
                  ? StoreScope.read(
                      context,
                    ).category(e.categoryId, income: true).name
                  : e.name,
              shortDay(e.date),
              money(e.total),
            ],
        ],
        foot: ['Total', '', money(r.received)],
      ),
    ],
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
  final List<MonthReport> months;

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
                    shortMonth(m.month).substring(0, 3),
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

class _Weeks extends StatelessWidget {
  const _Weeks(this.report);
  final MonthReport report;

  @override
  Widget build(BuildContext context) {
    final weeks = report.weeks;
    final top = math.max(1, weeks.reduce(math.max));
    final labels = ['1–7', '8–14', '15–21', '22–${lastDay(report.month)}'];
    Widget cell(Widget child) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: child,
      ),
    );
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final v in weeks)
              cell(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        money(v),
                        style: const TextStyle(
                          fontSize: 12,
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
                        width: 44,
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
            for (final label in labels)
              cell(
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: grey),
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
  });

  final List<double> widths;
  final Set<int> right;
  final List<String> head;
  final List<List<String>> rows;
  final List<String> foot;

  // Namba zisikatike mistari miwili kwenye simu ndogo
  Widget _cell(
    String text, {
    required bool right,
    required bool shrink,
    required TextStyle style,
  }) {
    if (!shrink) return Text(text, style: style);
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
              shrink: isHead || i > 0 || !text.contains(' '),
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
