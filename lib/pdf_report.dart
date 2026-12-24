import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'format.dart';
import 'period.dart';
import 'store.dart';

const _light = PdfColor.fromInt(0xFFFFF3B0);
const _yellow = PdfColor.fromInt(0xFFFFE366);
const _black = PdfColor.fromInt(0xFF141414);
const _line = PdfColor.fromInt(0xFFE6E3D6);

const _logo =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">'
    '<rect width="512" height="512" rx="116" fill="#FFE366"/>'
    '<path d="M168 104H344a20 20 0 0 1 20 20V408L337 380L310 408L283 380'
    'L256 408L229 380L202 408L175 380L148 408V124a20 20 0 0 1 20-20Z" '
    'fill="#141414"/>'
    '<rect x="188" y="264" width="36" height="64" rx="6" fill="#FFE366"/>'
    '<rect x="238" y="214" width="36" height="114" rx="6" fill="#FFE366"/>'
    '<rect x="288" y="160" width="36" height="168" rx="6" fill="#FFFFFF"/>'
    '</svg>';

Future<pw.Document> _document(String title) async {
  Future<pw.Font> font(String name) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/Jakarta-$name.ttf'));
  final base = pw.ThemeData.withFont(
    base: await font('Regular'),
    bold: await font('Bold'),
  );
  return pw.Document(
    title: title,
    theme: base.copyWith(
      defaultTextStyle: base.defaultTextStyle.copyWith(wordSpacing: 1.6),
    ),
  );
}

Future<Uint8List> buildReportPdf(Store store, PeriodReport r) async {
  final doc = await _document('Expense report');
  final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  final now = store.now;
  final sources = store.sourceReports(r.period);
  final months = store.compare(r.period);
  // Mwezi huu haujaisha, unaishia leo
  final period = r.period == Period.month(now)
      ? Period(r.period.from, now).fullLabel
      : r.period.fullLabel;

  pw.Widget heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
    child: pw.Text(text, style: bold.copyWith(fontSize: 14)),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      maxPages: 200,
      footer: _footer,
      build: (_) => [
        _title('Expense report', period, bold),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            _tile('Received', r.received, bold),
            pw.SizedBox(width: 10),
            _tile('Spent', r.spent, bold, dark: true),
          ],
        ),
        if (months.length > 1) ...[
          heading('Month by month'),
          _simpleTable(
            const ['Month', 'Received', 'Spent'],
            [
              for (final m in months)
                [m.period.fullLabel, money(m.received), money(m.spent)],
            ],
            bold,
          ),
        ],
        if (r.byCategory.isNotEmpty) heading('Spent by category'),
        for (final (i, (c, sum, _)) in r.byCategory.indexed)
          _bar(
            c.name,
            sum / r.byCategory.first.$2,
            money(sum),
            '${r.share(sum)}%',
            i == 0 ? _black : _yellow,
            bold,
          ),
        if (sources.isNotEmpty) ...[
          heading('Money from'),
          _simpleTable(
            const ['Source', 'Received', 'Used'],
            [
              for (final s in sources)
                [s.name ?? '', money(s.received), money(s.used)],
            ],
            bold,
          ),
        ],
        heading('All records'),
        _records(store, r, bold),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _tile(
  String label,
  int cents,
  pw.TextStyle bold, {
  bool dark = false,
}) {
  final color = dark ? _yellow : _black;
  return pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: pw.BoxDecoration(
        color: dark ? _black : _light,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: 10, color: color)),
          pw.Text(
            'TSh ${money(cents)}',
            style: bold.copyWith(fontSize: 15, color: color),
          ),
        ],
      ),
    ),
  );
}

pw.Widget _bar(
  String label,
  double value,
  String amount,
  String share,
  PdfColor color,
  pw.TextStyle bold,
) {
  const full = 290.0;
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      children: [
        pw.SizedBox(
          width: 90,
          child: pw.Text(
            label,
            maxLines: 1,
            style: const pw.TextStyle(fontSize: 11),
          ),
        ),
        pw.SizedBox(
          width: full,
          child: pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Container(
              width: full * value.clamp(0.005, 1),
              height: 11,
              color: color,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            amount,
            textAlign: pw.TextAlign.right,
            style: bold.copyWith(fontSize: 11),
          ),
        ),
        pw.SizedBox(
          width: 36,
          child: pw.Text(
            share,
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 11),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _records(Store store, PeriodReport r, pw.TextStyle bold) {
  pw.TableRow row(List<String> cells, {bool head = false, bool foot = false}) =>
      pw.TableRow(
        repeat: head,
        decoration: pw.BoxDecoration(
          color: head ? _light : null,
          border: pw.Border(
            bottom: pw.BorderSide(color: head || foot ? _black : _line),
          ),
        ),
        children: [
          for (final (i, text) in cells.indexed)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 5.5,
              ),
              child: pw.Text(
                text,
                textAlign: i > 3 ? pw.TextAlign.right : pw.TextAlign.left,
                style: head || foot
                    ? bold.copyWith(fontSize: 10)
                    : const pw.TextStyle(fontSize: 10),
              ),
            ),
        ],
      );
  return pw.Table(
    columnWidths: const {
      0: pw.FlexColumnWidth(12),
      1: pw.FlexColumnWidth(28),
      2: pw.FlexColumnWidth(16),
      3: pw.FlexColumnWidth(11),
      4: pw.FlexColumnWidth(17),
      5: pw.FlexColumnWidth(17),
    },
    children: [
      row(const [
        'Date', 'Details', 'Category', 'Method', 'Received', 'Spent', //
      ], head: true),
      for (final e in r.entries.reversed)
        row([
          r.period.from.year == r.period.to.year
              ? shortDay(e.date)
              : fullDay(e.date),
          e.name.isEmpty ? e.note : e.name,
          store.category(e.categoryId, income: e.income).name,
          e.method,
          e.income ? money(e.total) : '',
          e.income ? '' : money(e.total),
        ]),
      row([
        'Total', '', '', '', money(r.received), money(r.spent), //
      ], foot: true),
    ],
  );
}

// Safu ya kwanza kushoto, nyingine kulia
pw.Widget _simpleTable(
  List<String> head,
  List<List<String>> rows,
  pw.TextStyle bold,
) {
  pw.TableRow row(List<String> cells, {bool head = false}) => pw.TableRow(
    decoration: pw.BoxDecoration(
      color: head ? _light : null,
      border: pw.Border(bottom: pw.BorderSide(color: head ? _black : _line)),
    ),
    children: [
      for (final (i, text) in cells.indexed)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5.5),
          child: pw.Text(
            text,
            textAlign: i > 0 ? pw.TextAlign.right : pw.TextAlign.left,
            style: head
                ? bold.copyWith(fontSize: 10)
                : const pw.TextStyle(fontSize: 10),
          ),
        ),
    ],
  );
  return pw.Table(
    columnWidths: const {
      0: pw.FlexColumnWidth(50),
      1: pw.FlexColumnWidth(25),
      2: pw.FlexColumnWidth(25),
    },
    children: [row(head, head: true), for (final cells in rows) row(cells)],
  );
}

pw.Widget _footer(pw.Context c) => pw.Container(
  alignment: pw.Alignment.centerRight,
  margin: const pw.EdgeInsets.only(top: 8),
  child: pw.Text(
    'Page ${c.pageNumber} of ${c.pagesCount}',
    style: const pw.TextStyle(fontSize: 9),
  ),
);

pw.Widget _title(String title, String text, pw.TextStyle bold) => pw.Row(
  children: [
    pw.SvgImage(svg: _logo, width: 42, height: 42),
    pw.SizedBox(width: 12),
    pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: bold.copyWith(fontSize: 22)),
          pw.Text(text, style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    ),
  ],
);

/// Ripoti ya malipo ya mtu mmoja au bili moja.
Future<Uint8List> buildPayeePdf(
  Store store,
  PayeeReport p,
  String period,
) async {
  final doc = await _document('Payments');
  final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  pw.TableRow row(List<String> cells, {bool head = false, bool foot = false}) =>
      pw.TableRow(
        repeat: head,
        decoration: pw.BoxDecoration(
          color: head ? _light : null,
          border: pw.Border(
            bottom: pw.BorderSide(color: head || foot ? _black : _line),
          ),
        ),
        children: [
          for (final (i, text) in cells.indexed)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 5.5,
              ),
              child: pw.Text(
                text,
                textAlign: i == cells.length - 1
                    ? pw.TextAlign.right
                    : pw.TextAlign.left,
                style: head || foot
                    ? bold.copyWith(fontSize: 10)
                    : const pw.TextStyle(fontSize: 10),
              ),
            ),
        ],
      );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      maxPages: 200,
      footer: _footer,
      build: (_) => [
        _title('Payments to ${p.name}', period, bold),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            _tile('Paid', p.total, bold, dark: true),
            pw.Expanded(child: pw.SizedBox()),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(17),
            1: pw.FlexColumnWidth(17),
            2: pw.FlexColumnWidth(18),
            3: pw.FlexColumnWidth(28),
            4: pw.FlexColumnWidth(20),
          },
          children: [
            row(const [
              'Date', 'Category', 'Method', 'Note', 'Amount', //
            ], head: true),
            for (final e in p.entries)
              row([
                fullDay(e.date),
                store.category(e.categoryId, income: false).name,
                e.method,
                e.note,
                money(e.total),
              ]),
            row(['Total', '', '', '', money(p.total)], foot: true),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}
