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
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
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
        RRect.fromRectAndRadius(
          Rect.fromLTWH(l, t, wd, h),
          Radius.circular(r),
        );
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
    child: ColoredBox(
      color: lightYellow,
      child: SafeArea(bottom: false, child: child),
    ),
  );
}

class TopBar extends StatelessWidget {
  const TopBar(this.title, {super.key, this.back = false, this.actions = const []});

  final String title;
  final bool back;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 64,
    child: Padding(
      padding: EdgeInsets.only(left: back ? 4 : 20, right: 8),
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
                  fontSize: 22,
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
    radius: 21,
    backgroundColor: dark ? black : lightYellow,
    child: Icon(icon, size: 22, color: dark ? yellow : black),
  );
}

class EntryTile extends StatelessWidget {
  const EntryTile(this.entry, {super.key, this.onTap});
  final Entry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final category = store.category(entry.categoryId, income: entry.income);
    final sameYear = entry.date.year == store.now.year;
    final day = sameYear ? shortDay(entry.date) : fullDay(entry.date);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: line)),
        ),
        child: Row(
          children: [
            RoundIcon(iconFor(category.icon), dark: entry.income),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name.isEmpty ? category.name : entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$day · ${category.name} · ${entry.method}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${entry.income ? '+' : '−'} ${money(entry.total)}',
              style: const TextStyle(
                fontSize: 16,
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
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => FadeIn(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const RoundIcon(Icons.receipt_long_outlined),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(fontSize: 15, color: grey)),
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
          fontFamily: 'Roboto',
          fontSize: missing ? 15 : 13,
          fontWeight: missing ? FontWeight.w700 : FontWeight.w500,
          color: missing ? black : grey,
        ),
        child: Text(missing ? 'Choose a category' : label),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final c in categories)
            ChoiceChip(
              label: Text(c.name),
              avatar: c.id == selected
                  ? null
                  : Icon(iconFor(c.icon), size: 18, color: black),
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

/// Alama ya tiki inaonekana kidogo baada ya kuhifadhi.
void showSaved(BuildContext context) {
  HapticFeedback.lightImpact();
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry item;
  item = OverlayEntry(builder: (_) => _SavedMark(onDone: () => item.remove()));
  overlay.insert(item);
}

class _SavedMark extends StatefulWidget {
  const _SavedMark({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_SavedMark> createState() => _SavedMarkState();
}

class _SavedMarkState extends State<_SavedMark>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pop = CurvedAnimation(
      parent: _c,
      curve: const Interval(0, .35, curve: Curves.easeOutBack),
    );
    final draw = CurvedAnimation(
      parent: _c,
      curve: const Interval(.2, .55, curve: Curves.easeOut),
    );
    final out = CurvedAnimation(parent: _c, curve: const Interval(.8, 1));
    return IgnorePointer(
      child: Center(
        child: Semantics(
          liveRegion: true,
          label: 'Saved',
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Opacity(
              opacity: 1 - out.value,
              child: Transform.scale(
                scale: pop.value,
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: const BoxDecoration(
                    color: black,
                    shape: BoxShape.circle,
                  ),
                  child: CustomPaint(painter: _TickPainter(draw.value)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
        ..color = yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.t != t;
}

void showMessage(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        duration: const Duration(seconds: 4),
      ),
    );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: black),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 46)),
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
      showMessage(context, 'Could not save. Check your phone storage.');
    }
    return false;
  }
}
