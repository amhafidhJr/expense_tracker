import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'format.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

// Heshimu mpangilio wa simu wa kupunguza animation
Duration motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

/// Kwa AnimatedSwitcher za ukurasa mzima.
Widget fullLayout(Widget? current, List<Widget> previous) =>
    Stack(fit: StackFit.expand, children: [...previous, ?current]);

/// Ukurasa unaingia kwa kufifia na kusogea kidogo.
class SlideRoute<T> extends PageRouteBuilder<T> {
  SlideRoute(Widget page)
    : super(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (context, animation, _, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(SlideRoute<T>(page));

/// Vitu vinaingia kimoja baada ya kingine.
class FadeIn extends StatelessWidget {
  const FadeIn({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wait = math.min(index, 8) * 45;
    final all = 320 + wait;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion(context, all),
      curve: Interval(wait / all, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

class CountUp extends StatelessWidget {
  const CountUp(this.cents, {super.key, required this.style});

  final int cents;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: cents.toDouble()),
    duration: motion(context, 800),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text(
      // Wakati inahesabu usionyeshe senti
      money(v == cents ? cents : (v ~/ 100) * 100),
      style: style.copyWith(fontFeatures: figures),
    ),
  );
}

class GrowBar extends StatelessWidget {
  const GrowBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 16,
    this.radius = const BorderRadius.horizontal(right: Radius.circular(4)),
  });

  final double value;
  final Color color;
  final double height;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
    duration: motion(context, 700),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: v,
        child: Container(
          height: height,
          decoration: BoxDecoration(color: color, borderRadius: radius),
        ),
      ),
    ),
  );
}

class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? .94 : 1,
      duration: motion(context, 110),
      child: widget.child,
    ),
  );
}

class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 88});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512);
    final y = Paint()..color = yellow;
    final k = Paint()..color = black;
    final w = Paint()..color = Colors.white;
    RRect box(double l, double t, double wd, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(l, t, wd, h), Radius.circular(r));
    canvas.drawRRect(box(0, 0, 512, 512, 116), y);
    final receipt = Path()
      ..moveTo(168, 104)
      ..lineTo(344, 104)
      ..arcToPoint(const Offset(364, 124), radius: const Radius.circular(20))
      ..lineTo(364, 408);
    for (var x = 337.0, up = true; x >= 148; x -= 27, up = !up) {
      receipt.lineTo(x, up ? 380 : 408);
    }
    receipt
      ..lineTo(148, 124)
      ..arcToPoint(const Offset(168, 104), radius: const Radius.circular(20))
      ..close();
    canvas.drawPath(receipt, k);
    canvas.drawRRect(box(188, 264, 36, 64, 6), y);
    canvas.drawRRect(box(238, 214, 36, 114, 6), y);
    canvas.drawRRect(box(288, 160, 36, 168, 6), w);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}

/// Kichwa cha njano kinachofika hadi juu ya simu.
class YellowTop extends StatelessWidget {
  const YellowTop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: lightYellow,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: SafeArea(bottom: false, child: child),
    ),
  );
}

class TopBar extends StatelessWidget {
  const TopBar(
    this.title, {
    super.key,
    this.back = false,
    this.actions = const [],
  });

  final String title;
  final bool back;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 54,
    child: Padding(
      padding: EdgeInsets.only(left: back ? 4 : 16, right: 6),
      child: Row(
        children: [
          if (back)
            IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
            ),
          if (back) const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ...actions,
        ],
      ),
    ),
  );
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, {super.key, this.dark = false});
  final IconData icon;
  final bool dark;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 17,
    backgroundColor: dark ? black : lightYellow,
    child: Icon(icon, size: 17, color: dark ? yellow : black),
  );
}

/// Kadi nyeupe yenye mpaka mwembamba.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: line),
    ),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class EntryTile extends StatelessWidget {
  const EntryTile(
    this.entry, {
    super.key,
    this.onTap,
    this.showDate = true,
    this.last = false,
  });

  final Entry entry;
  final VoidCallback? onTap;
  final bool showDate;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final category = store.category(entry.categoryId, income: entry.income);
    final sameYear = entry.date.year == store.now.year;
    final day = sameYear ? shortDay(entry.date) : fullDay(entry.date);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: line)),
        ),
        child: Row(
          children: [
            RoundIcon(iconFor(category.icon), dark: entry.income),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name.isEmpty ? category.name : entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${showDate ? '$day · ' : ''}'
                    '${category.name} · ${entry.method}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${entry.income ? '+' : '−'} ${money(entry.total)}',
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
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(
    this.text, {
    super.key,
    this.icon = Icons.receipt_long_outlined,
  });
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => FadeIn(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          RoundIcon(icon),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(fontSize: 14, color: grey)),
        ],
      ),
    ),
  );
}

class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.label,
    required this.categories,
    required this.selected,
    required this.onPick,
    this.missing = false,
  });

  final String label;
  final List<Category> categories;
  final String? selected;
  final ValueChanged<String> onPick;
  final bool missing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AnimatedDefaultTextStyle(
        duration: motion(context, 200),
        style: TextStyle(
          fontFamily: appFont,
          fontSize: missing ? 15 : 13,
          fontWeight: missing ? FontWeight.w700 : FontWeight.w500,
          color: missing ? black : grey,
        ),
        child: Text(missing ? 'Choose a category' : label),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 0,
        children: [
          for (final c in categories)
            ChoiceChip(
              label: Text(c.name),
              avatar: c.id == selected
                  ? null
                  : Icon(iconFor(c.icon), size: 16, color: black),
              selected: c.id == selected,
              onSelected: (_) => onPick(c.id),
            ),
        ],
      ),
    ],
  );
}

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: grey,
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

/// Kadi ya katikati kwa ujumbe na maswali yote.
class ModalCard extends StatelessWidget {
  const ModalCard({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.extra,
    required this.actions,
  });

  /// null inaonyesha tiki inayojichora.
  final IconData? icon;
  final String title;
  final String? text;
  final Widget? extra;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.white,
    insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Vitufe vinabaki chini vikionekana, hata modal ikiwa ndefu
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _badge(context),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (text != null && text!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      text!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: grey,
                      ),
                    ),
                  ],
                  if (extra != null) ...[const SizedBox(height: 8), extra!],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Row(
              children: [
                for (final (i, a) in actions.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: a),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _badge(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: motion(context, 620),
    builder: (_, t, _) => Transform.scale(
      scale:
          .6 +
          .4 * Curves.easeOutBack.transform((t / .6).clamp(0, 1).toDouble()),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: icon == null ? yellow : lightYellow,
          shape: BoxShape.circle,
        ),
        child: icon == null
            ? CustomPaint(
                painter: _TickPainter(((t - .3) / .7).clamp(0, 1).toDouble()),
              )
            : Icon(icon, size: 26, color: black),
      ),
    ),
  );
}

Future<void> showSuccess(BuildContext context, String title, [String? text]) {
  HapticFeedback.lightImpact();
  return showDialog<void>(
    context: context,
    builder: (context) => ModalCard(
      icon: null,
      title: title,
      text: text,
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

Future<void> showAlert(BuildContext context, String title, [String? text]) =>
    showDialog<void>(
      context: context,
      builder: (context) => ModalCard(
        icon: Icons.priority_high_rounded,
        title: title,
        text: text,
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );

class _TickPainter extends CustomPainter {
  _TickPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .30, size.height * .52)
      ..lineTo(size.width * .45, size.height * .66)
      ..lineTo(size.width * .71, size.height * .37);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * t),
      Paint()
        ..color = black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.t != t;
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  IconData icon = Icons.delete_outline,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => ModalCard(
      icon: icon,
      title: title,
      text: text,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// Hifadhi; ikishindikana mwambie mtumiaji.
Future<bool> trySave(BuildContext context, Future<void> work) async {
  try {
    await work;
    return true;
  } catch (_) {
    if (context.mounted) {
      await showAlert(context, 'Not saved', 'Check your phone storage.');
    }
    return false;
  }
}

class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.autofocus = false,
    this.missing = false,
  });

  final TextEditingController controller;
  final VoidCallback onChanged;
  final bool autofocus;
  final bool missing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          missing ? 'Write the amount' : 'Amount',
          style: TextStyle(
            fontSize: missing ? 15 : 13,
            fontWeight: missing ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        TextField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [MoneyInput()],
          onChanged: (_) => onChanged(),
          style: const TextStyle(
            fontSize: 32,
            height: 1.25,
            fontWeight: FontWeight.w800,
            fontFeatures: figures,
          ),
          decoration: const InputDecoration(
            filled: false,
            prefixText: 'TSh ',
            prefixStyle: TextStyle(
              fontFamily: appFont,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: black,
            ),
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: '0',
            contentPadding: EdgeInsets.symmetric(vertical: 4),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: black, width: 1.5),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: black, width: 2.5),
            ),
          ),
        ),
      ],
    ),
  );
}

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.last,
    required this.onPick,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final DateTime last;
  final ValueChanged<DateTime> onPick;
  final VoidCallback? onClear;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final now = StoreScope.read(context).now;
    final start = value ?? now;
    final d = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(math.min(2015, start.year)),
      lastDate: start.isAfter(last) ? start : last,
    );
    if (d == null) return;
    // Saa inabaki ile ile
    onPick(DateTime(d.year, d.month, d.day, start.hour, start.minute));
  }

  @override
  Widget build(BuildContext context) => LabeledField(
    label: label,
    child: OutlinedButton(
      onPressed: () => _pick(context),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontFamily: appFont, fontSize: 15),
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value == null ? 'No date' : fullDay(value!)),
            ),
          ),
          if (value != null && onClear != null)
            GestureDetector(
              onTap: onClear,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.close, size: 17, semanticLabel: 'No date'),
              ),
            )
          else
            const Icon(Icons.calendar_today_outlined, size: 17),
        ],
      ),
    ),
  );
}

/// Chaguo moja kati ya machache.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final List<(T, String, IconData)> options;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: grey,
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        children: [
          for (final (value, text, icon) in options)
            ChoiceChip(
              label: Text(text),
              avatar: value == selected
                  ? null
                  : Icon(icon, size: 16, color: black),
              selected: value == selected,
              onSelected: (_) => onPick(value),
            ),
        ],
      ),
    ],
  );
}

class MethodPicker extends StatelessWidget {
  const MethodPicker({
    super.key,
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => ChoiceRow<String>(
    label: label,
    selected: selected,
    onPick: onPick,
    options: [
      for (final (i, m) in payMethods.indexed)
        (
          m,
          m,
          const [
            Icons.payments_outlined,
            Icons.phone_android,
            Icons.account_balance_outlined,
          ][i],
        ),
    ],
  );
}

/// Pesa imetoka wapi. null = bado hujachagua, '' = sijui.
class SourceField extends StatelessWidget {
  const SourceField({
    super.key,
    required this.value,
    required this.onPick,
    this.missing = false,
  });

  final String? value;
  final ValueChanged<String> onPick;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final sources = StoreScope.of(context).sources;
    final v = value;
    final text = sources.isEmpty && (v ?? '').isEmpty
        ? 'No income recorded yet'
        : (v == null ? 'Choose' : (v.isEmpty ? "I don't know" : v));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          missing ? 'Choose where the money came from' : 'Paid from',
          style: TextStyle(
            fontSize: missing ? 15 : 13,
            fontWeight: missing ? FontWeight.w700 : FontWeight.w500,
            color: missing ? black : grey,
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, box) => PopupMenuButton<String>(
            tooltip: 'Paid from',
            enabled: sources.isNotEmpty,
            position: PopupMenuPosition.under,
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            constraints: BoxConstraints.tightFor(width: box.maxWidth),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: black, width: 1.2),
            ),
            onOpened: () => FocusManager.instance.primaryFocus?.unfocus(),
            onSelected: onPick,
            itemBuilder: (_) => [
              for (final (name, last) in sources)
                _item(
                  name,
                  name,
                  'Received ${money(last.total)} on ${shortDay(last.date)}',
                  Icons.south_west,
                ),
              _item('', "I don't know", 'Choose later', Icons.question_mark),
            ],
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: black, width: missing ? 2 : 1.2),
              ),
              child: Row(
                children: [
                  if (v != null && v.isNotEmpty) ...[
                    const CircleAvatar(
                      radius: 13,
                      backgroundColor: black,
                      child: Icon(Icons.south_west, size: 14, color: yellow),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        color: v == null || v.isEmpty ? grey : black,
                      ),
                    ),
                  ),
                  const Icon(Icons.expand_more, size: 20),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _item(
    String id,
    String title,
    String text,
    IconData icon,
  ) {
    final on = value?.toLowerCase() == id.toLowerCase();
    return PopupMenuItem(
      value: id,
      height: 54,
      child: Row(
        children: [
          RoundIcon(icon, dark: on),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: appFont,
                    fontSize: 15,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: black,
                  ),
                ),
                Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: appFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: grey,
                  ),
                ),
              ],
            ),
          ),
          if (on) const Icon(Icons.check, size: 18),
        ],
      ),
    );
  }
}

/// Lazima uchague kama kuna mapato yaliyorekodiwa.
bool sourceMissing(Store store, String? value) =>
    value == null && store.sources.isNotEmpty;

String? sourceToSave(String? value) =>
    value == null || value.isEmpty ? null : value;

class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
    decoration: BoxDecoration(
      color: lightYellow,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Note',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        SelectableText(text, style: const TextStyle(fontSize: 15, height: 1.4)),
      ],
    ),
  );
}

/// Inaweka koma wakati unaandika: 1200000 → 1,200,000
class MoneyInput extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(',', '');
    if (raw.isEmpty) return const TextEditingValue();
    if (!RegExp(r'^\d{1,12}(\.\d{0,2})?$').hasMatch(raw)) return oldValue;
    final parts = raw.split('.');
    final whole = groupDigits(int.parse(parts[0]).toString());
    final text = parts.length > 1 ? '$whole.${parts[1]}' : whole;

    // Acha cursor ilipokuwa ukihesabu kutoka mwisho
    final end = newValue.selection.end;
    final after = end < 0 ? 0 : newValue.text.length - end;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: (text.length - after).clamp(0, text.length),
      ),
    );
  }
}
