import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../photos.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'loan_form.dart';

class LoanDetailsScreen extends StatelessWidget {
  const LoanDetailsScreen(this.loanId, {super.key});
  final String loanId;

  Future<void> _delete(BuildContext context, Loan loan) async {
    final yes = await confirm(
      context,
      title: 'Delete loan?',
      text: '${loan.person}, TSh ${money(loan.amount)}. Its payments go too.',
      action: 'Delete',
    );
    if (!yes || !context.mounted) return;
    final navigator = Navigator.of(context);
    final store = StoreScope.read(context);
    final ok = await trySave(context, store.deleteLoan(loan.id));
    if (!ok || !context.mounted) return;
    await showSuccess(context, 'Loan deleted');
    navigator.pop();
  }

  Future<void> _pay(BuildContext context, Loan loan) async {
    final payment = await showModalBottomSheet<LoanPayment>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _PaymentSheet(loan),
    );
    if (payment == null || !context.mounted) return;
    final store = StoreScope.read(context);
    final ok = await trySave(context, store.addPayment(loan, payment));
    if (!ok || !context.mounted) return;
    final left = loan.left - payment.amount;
    await showSuccess(
      context,
      left == 0 ? 'Loan fully paid' : 'Payment saved',
      left == 0 ? loan.person : 'TSh ${money(left)} left',
    );
  }

  Future<void> _deletePayment(
    BuildContext context,
    Loan loan,
    LoanPayment p,
  ) async {
    final yes = await confirm(
      context,
      title: 'Delete payment?',
      text: 'TSh ${money(p.amount)}, ${fullDay(p.date)}',
      action: 'Delete',
    );
    if (!yes || !context.mounted) return;
    final store = StoreScope.read(context);
    final ok = await trySave(context, store.deletePayment(loan, p.id));
    if (ok && context.mounted) await showSuccess(context, 'Payment deleted');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final loan = store.findLoan(loanId);
    if (loan == null) {
      return const Scaffold(
        body: Column(children: [YellowTop(child: TopBar('Loan', back: true))]),
      );
    }
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: TopBar(
              loan.person,
              back: true,
              actions: [
                IconButton(
                  tooltip: 'Edit loan',
                  onPressed: () =>
                      openPage(context, LoanFormScreen(loan: loan)),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete loan',
                  onPressed: () => _delete(context, loan),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              children: [
                _summary(loan, store.now),
                if (loan.note.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  NoteBox(loan.note),
                ],
                if (loan.photos.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  PhotoStrip(loan.photos),
                ],
                if (loan.payments.isNotEmpty) ...[
                  const SectionTitle('Payments'),
                  AppCard(
                    child: Column(
                      children: [
                        for (final (i, p) in loan.payments.indexed)
                          _payment(
                            context,
                            loan,
                            p,
                            last: i == loan.payments.length - 1,
                          ),
                      ],
                    ),
                  ),
                ],
                const SectionTitle('Loan'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Column(
                    children: [
                      _line('Amount', money(loan.amount)),
                      _line('Date', fullDay(loan.date)),
                      _line(
                        loan.given ? 'Sent by' : 'Received by',
                        loan.method,
                      ),
                      if (loan.given && loan.source != null)
                        _line('Paid from', loan.source!),
                      if (loan.ref != null) _line('Reference', loan.ref!),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!loan.done)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: PressScale(
                  child: FilledButton.icon(
                    onPressed: () => _pay(context, loan),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add payment'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _summary(Loan loan, DateTime now) {
    const soft = TextStyle(
      fontSize: 13,
      color: Color(0xFFF5EBCB),
      fontFeatures: figures,
    );
    final due = loan.due;
    final title = loan.done
        ? 'Fully paid'
        : (loan.given ? '${loan.person} owes me' : 'I owe ${loan.person}');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: black,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: soft),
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
                  loan.done ? loan.amount : loan.left,
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.3,
                    color: gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: ColoredBox(
              color: const Color(0xFF38321F),
              child: SizedBox(
                height: 6,
                child: GrowBar(
                  value: loan.paid / loan.amount,
                  color: gold,
                  height: 6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${money(loan.paid)} of ${money(loan.amount)} paid',
                  style: soft,
                ),
              ),
              if (due != null && !loan.done)
                Text(
                  '${loan.isLate(now) ? 'Late, was due' : 'Due'} '
                  '${shortDay(due)}',
                  style: soft.copyWith(fontWeight: FontWeight.w700),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _payment(
    BuildContext context,
    Loan loan,
    LoanPayment p, {
    required bool last,
  }) => Container(
    margin: const EdgeInsets.only(left: 14),
    decoration: BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: line)),
    ),
    child: Row(
      children: [
        const RoundIcon(Icons.check),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullDay(p.date),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  p.method,
                  style: const TextStyle(fontSize: 12, color: grey),
                ),
              ],
            ),
          ),
        ),
        Text(
          money(p.amount),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            fontFeatures: figures,
          ),
        ),
        if (p.photos.isNotEmpty)
          IconButton(
            tooltip: 'Open receipt',
            onPressed: () => openPhotos(context, p.photos),
            icon: const Icon(Icons.receipt_outlined, size: 18),
          ),
        IconButton(
          tooltip: 'Delete payment',
          onPressed: () => _deletePayment(context, loan, p),
          icon: const Icon(Icons.close, size: 16),
        ),
      ],
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: grey)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              fontFeatures: figures,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet(this.loan);
  final Loan loan;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  late final _amount = TextEditingController(text: money(widget.loan.left));
  late DateTime _date = StoreScope.read(context).now;
  String _method = payMethods.first;
  List<String> _photos = const [];
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final cents = parseMoney(_amount.text) ?? 0;
    if (cents == 0 || cents > widget.loan.left) {
      setState(
        () => _error = cents == 0
            ? 'Write the amount'
            : 'Only ${money(widget.loan.left)} is left',
      );
      return;
    }
    Navigator.pop(
      context,
      LoanPayment(
        id: StoreScope.read(context).newId(),
        amount: cents,
        date: _date,
        method: _method,
        photos: _photos,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loan = widget.loan;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loan.given ? '${loan.person} paid me' : 'I paid ${loan.person}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            LabeledField(
              label: 'Amount (${money(loan.left)} left)',
              child: TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [MoneyInput()],
                onChanged: (_) => setState(() => _error = null),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFeatures: figures,
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            MethodPicker(
              label: 'Paid by',
              selected: _method,
              onPick: (m) => setState(() => _method = m),
            ),
            const SizedBox(height: 10),
            DateField(
              label: 'Date',
              value: _date,
              last: StoreScope.of(context).now,
              onPick: (d) => setState(() => _date = d),
            ),
            const SizedBox(height: 14),
            PhotoField(
              photos: _photos,
              onChanged: (p) => setState(() => _photos = p),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save payment'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
