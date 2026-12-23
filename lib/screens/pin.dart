import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets.dart';

const _length = 4;

class PinScreen extends StatefulWidget {
  const PinScreen({
    super.key,
    required this.title,
    required this.onPin,
    this.limitTries = true,
    this.onBack,
  });

  final String title;

  /// Inarudisha maneno ya kosa, au null kama PIN imekubaliwa.
  final String? Function(String pin) onPin;
  final bool limitTries;
  final VoidCallback? onBack;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen>
    with SingleTickerProviderStateMixin {
  static const _maxTries = 5;
  static const _waitSeconds = 30;

  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String _typed = '';
  int _wrong = 0;
  int _wait = 0;
  bool _busy = false;
  String? _error;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _press(String digit) async {
    if (_busy || _wait > 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _typed += digit;
    });
    if (_typed.length < _length) return;

    _busy = true;
    // Acha nukta ya mwisho ionekane
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;
    final error = widget.onPin(_typed);
    if (error == null) return;
    HapticFeedback.heavyImpact();
    setState(() => _error = error);
    await _shake.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _typed = '';
      _busy = false;
      if (!widget.limitTries) return;
      _wrong++;
      if (_wrong % _maxTries == 0) _startWait();
    });
  }

  void _startWait() {
    _wait = _waitSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  void _erase() {
    if (_busy || _typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  String get _title {
    if (_wait > 0) return 'Try again in $_wait s';
    return _error ?? widget.title;
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Material(
      color: lightYellow,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => _withBack(
            SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 44, 32, 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [_head(context), _keys()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _withBack(Widget body) {
    final back = widget.onBack;
    if (back == null) return body;
    return Stack(
      children: [
        Positioned.fill(child: body),
        Positioned(
          left: 4,
          top: 8,
          child: IconButton(
            tooltip: 'Back',
            onPressed: back,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
      ],
    );
  }

  Widget _head(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 32),
    child: Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: .5, end: 1),
          duration: motion(context, 650),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: const LogoMark(),
        ),
        const SizedBox(height: 22),
        AnimatedSwitcher(
          duration: motion(context, 200),
          child: Text(
            _title,
            key: ValueKey(_title),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 28),
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(
              math.sin(_shake.value * math.pi * 6) * 14 * (1 - _shake.value),
              0,
            ),
            child: child,
          ),
          child: Semantics(
            label: '${_typed.length} of $_length digits entered',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _length; i++)
                  _Dot(filled: i < _typed.length),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _keys() {
    Widget key(String d) => _PinKey(
      onTap: _wait > 0 ? null : () => _press(d),
      child: Text(
        d,
        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w500),
      ),
    );
    Widget row(List<Widget> keys) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: keys,
      ),
    );
    return SizedBox(
      width: 290,
      child: Column(
        children: [
          row([key('1'), key('2'), key('3')]),
          row([key('4'), key('5'), key('6')]),
          row([key('7'), key('8'), key('9')]),
          row([
            const SizedBox(width: 78),
            key('0'),
            _PinKey(
              plain: true,
              label: 'Delete digit',
              onTap: _erase,
              child: const Icon(Icons.backspace_outlined, size: 28),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: AnimatedScale(
      scale: filled ? 1.2 : 1,
      duration: motion(context, 180),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: motion(context, 140),
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? black : lightYellow,
          border: Border.all(color: black, width: 2),
        ),
      ),
    ),
  );
}

class _PinKey extends StatelessWidget {
  const _PinKey({
    required this.child,
    required this.onTap,
    this.plain = false,
    this.label,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool plain;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: PressScale(
      child: Material(
        color: plain ? Colors.transparent : Colors.white,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(dimension: 78, child: Center(child: child)),
        ),
      ),
    ),
  );
}
