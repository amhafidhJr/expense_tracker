import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'entry_form.dart';
import 'home.dart';
import 'loan_form.dart';
import 'loans.dart';
import 'note_edit.dart';
import 'paste_sms.dart';
import 'records.dart';
import 'reports.dart';
import 'to_pay_form.dart';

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

  Future<void> _add() async {
    final page = await showModalBottomSheet<Widget>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, label, page) in const [
              (Icons.sms_outlined, 'From SMS', PasteSmsScreen()),
              (
                Icons.payments_outlined,
                'Cash expense',
                EntryFormScreen(income: false),
              ),
              (Icons.south_west, 'New income', EntryFormScreen(income: true)),
              (Icons.swap_horiz, 'New loan', LoanFormScreen()),
              (Icons.checklist, 'Something to pay', ToPayFormScreen()),
              (Icons.description_outlined, 'New note', NoteEditScreen()),
            ])
              ListTile(
                leading: RoundIcon(icon),
                title: Text(label),
                onTap: () => Navigator.pop(context, page),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (page != null && mounted) openPage(context, page);
  }

  @override
  Widget build(BuildContext context) {
    final page = switch (_tab) {
      0 => HomeScreen(onSeeAll: () => _go(1), onLoans: () => _go(2)),
      1 => const RecordsScreen(),
      2 => const LoansScreen(),
      _ => const ReportsScreen(),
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
        bottomNavigationBar: _BottomBar(tab: _tab, onTab: _go, onAdd: _add),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.tab,
    required this.onTab,
    required this.onAdd,
  });

  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    Widget item(int i, IconData icon, IconData filled, String label) =>
        Expanded(
          child: _NavItem(
            icon: tab == i ? filled : icon,
            label: label,
            selected: tab == i,
            onTap: () => onTab(i),
          ),
        );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Material(
            color: black,
            elevation: 6,
            shadowColor: const Color(0x55000000),
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: 62,
              child: Row(
                children: [
                  item(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
                  item(
                    1,
                    Icons.receipt_long_outlined,
                    Icons.receipt_long,
                    'Records',
                  ),
                  _AddButton(onTap: onAdd),
                  item(2, Icons.swap_horiz, Icons.swap_horiz, 'Loans'),
                  item(
                    3,
                    Icons.insert_chart_outlined,
                    Icons.insert_chart,
                    'Reports',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? yellow : const Color(0xFFC9C7BD);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.1 : 1,
              duration: motion(context, 220),
              curve: Curves.easeOutBack,
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 4),
            // Mstari mdogo unaonyesha ukurasa uliopo
            AnimatedContainer(
              duration: motion(context, 240),
              curve: Curves.easeOutCubic,
              width: selected ? 16 : 0,
              height: 2.5,
              decoration: BoxDecoration(
                color: yellow,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: PressScale(
      child: Tooltip(
        message: 'Add record',
        child: Material(
          color: yellow,
          borderRadius: BorderRadius.circular(15),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: const SizedBox.square(
              dimension: 48,
              child: Icon(Icons.add_rounded, size: 24, color: black),
            ),
          ),
        ),
      ),
    ),
  );
}
