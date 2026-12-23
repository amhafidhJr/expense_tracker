import 'package:flutter/material.dart';

import '../widgets.dart';
import 'categories.dart';
import 'home.dart';
import 'records.dart';
import 'reports.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  void _go(int tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_tab) {
      0 => HomeScreen(onSeeAll: () => _go(1)),
      1 => const RecordsScreen(),
      2 => const ReportsScreen(),
      _ => const CategoriesScreen(),
    };
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (done, _) {
        if (!done) _go(0);
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: motion(context, 240),
          layoutBuilder: fullLayout,
          child: KeyedSubtree(key: ValueKey(_tab), child: page),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFE6E3D6))),
          ),
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: _go,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.format_list_bulleted),
                label: 'Records',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart),
                label: 'Reports',
              ),
              NavigationDestination(
                icon: Icon(Icons.sell_outlined),
                selectedIcon: Icon(Icons.sell),
                label: 'Categories',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
