import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'photos.dart';
import 'screens/pin.dart';
import 'screens/shell.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(MyFinanceApp(store: await Store.open()));
}

class MyFinanceApp extends StatefulWidget {
  const MyFinanceApp({super.key, required this.store});
  final Store store;

  @override
  State<MyFinanceApp> createState() => _MyFinanceAppState();
}

class _MyFinanceAppState extends State<MyFinanceApp>
    with WidgetsBindingObserver {
  bool _locked = true;
  bool _opened = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed && _leftAt != null) {
      final away = DateTime.now().difference(_leftAt!);
      _leftAt = null;
      // Ukienda kupiga picha usiulizwe PIN papo hapo
      final wait = widget.store.lockMinutes;
      final limit = Duration(minutes: pickingPhoto && wait < 3 ? 3 : wait);
      if (!_locked && (away >= limit || away.isNegative)) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _locked = true);
      }
    }
  }

  // Back ikiwa imefungwa: toka, usiguse kurasa za chini
  @override
  Future<bool> didPopRoute() async {
    if (!_locked) return false;
    await SystemNavigator.pop();
    return true;
  }

  String? _tryPin(String pin) {
    if (!widget.store.isPin(pin)) return 'Wrong PIN';
    setState(() {
      _locked = false;
      _opened = true;
    });
    return null;
  }

  @override
  Widget build(BuildContext context) => StoreScope(
    store: widget.store,
    child: MaterialApp(
      title: 'My Finance',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
      home: const Shell(),
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          if (_opened) ExcludeSemantics(excluding: _locked, child: child),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 380),
            layoutBuilder: fullLayout,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(
                scale: Tween(begin: 1.12, end: 1.0).animate(a),
                child: child,
              ),
            ),
            child: _locked
                ? PinScreen(title: 'Enter PIN', onPin: _tryPin)
                : const IgnorePointer(child: SizedBox.expand()),
          ),
        ],
      ),
    ),
  );
}
