import 'package:flutter/material.dart';

import '../store.dart';
import '../widgets.dart';
import 'pin.dart';

enum _Step { current, fresh, repeat }

class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  _Step _step = _Step.current;
  String _fresh = '';

  String? _check(String pin) {
    final store = StoreScope.read(context);
    switch (_step) {
      case _Step.current:
        if (!store.isPin(pin)) return 'Wrong PIN';
        setState(() => _step = _Step.fresh);
      case _Step.fresh:
        _fresh = pin;
        setState(() => _step = _Step.repeat);
      case _Step.repeat:
        if (pin != _fresh) return 'PINs do not match';
        _save(store, pin);
    }
    return null;
  }

  Future<void> _save(Store store, String pin) async {
    final ok = await trySave(context, store.setPin(pin));
    if (!mounted) return;
    if (ok) await showSuccess(context, 'PIN changed');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnimatedSwitcher(
      duration: motion(context, 260),
      layoutBuilder: fullLayout,
      child: PinScreen(
        key: ValueKey(_step),
        title: switch (_step) {
          _Step.current => 'Current PIN',
          _Step.fresh => 'New PIN',
          _Step.repeat => 'Repeat new PIN',
        },
        limitTries: _step == _Step.current,
        onPin: _check,
        onBack: () => Navigator.pop(context),
      ),
    ),
  );
}
