import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_form.dart';

enum _Show { all, spent, received }

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  final _query = TextEditingController();
  _Show _show = _Show.all;
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(Store store, Entry e) {
    if (_show == _Show.spent && e.income) return false;
    if (_show == _Show.received && !e.income) return false;
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    final category = store.category(e.categoryId, income: e.income).name;
    return '${e.name} $category ${e.note} ${e.ref ?? ''}'
        .toLowerCase()
        .contains(q);
  }

  Future<void> _delete(Store store, Entry e) async {
    final yes = await confirm(
      context,
      title: 'Delete record?',
      text: 'TSh ${money(e.total)}${e.name.isEmpty ? '' : ', ${e.name}'}',
      action: 'Delete',
    );
    if (!yes || !mounted) return;
    final ok = await trySave(context, store.delete(e.id));
    if (ok && mounted) await showSuccess(context, 'Record deleted');
  }

  String _dayName(DateTime day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return 'Today';
    if (day == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
    return fullDay(day);
  }

  // Rekodi za siku moja zinakaa kwenye kadi moja
  List<(DateTime, List<Entry>)> _byDay(List<Entry> list) {
    final days = <(DateTime, List<Entry>)>[];
    for (final e in list) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      if (days.isEmpty || days.last.$1 != day) days.add((day, []));
      days.last.$2.add(e);
    }
    return days;
  }

  Widget _day(Store store, DateTime day, List<Entry> list) => Column(
    children: [
      SectionTitle(_dayName(day, store.now)),
      AppCard(
        child: Column(
          children: [
            for (final (i, e) in list.indexed)
              Dismissible(
                key: ValueKey(e.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: black,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 18),
                  child: const Icon(Icons.delete_outline, color: yellow),
                ),
                // Ufutaji unafanywa na modal, si kwa kutelezesha
                confirmDismiss: (_) async {
                  await _delete(store, e);
                  return false;
                },
                child: EntryTile(
                  e,
                  showDate: false,
                  last: i == list.length - 1,
                  onTap: () => openPage(
                    context,
                    EntryFormScreen(income: e.income, entry: e),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final days = _byDay(
      store.entries.where((e) => _matches(store, e)).toList(),
    );
    return Column(
      children: [
        YellowTop(
          child: TopBar(
            'Records',
            actions: [
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search',
                onPressed: () => setState(() {
                  _searching = !_searching;
                  _query.clear();
                }),
                icon: Icon(_searching ? Icons.close : Icons.search),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: motion(context, 220),
          curve: Curves.easeOutCubic,
          child: _searching
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: TextField(
                    controller: _query,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search',
                      prefixIcon: Icon(Icons.search, size: 18),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 6,
              children: [
                for (final (show, label) in const [
                  (_Show.all, 'All'),
                  (_Show.spent, 'Spent'),
                  (_Show.received, 'Received'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _show == show,
                    onSelected: (_) => setState(() => _show = show),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: days.isEmpty
              ? const Align(
                  alignment: Alignment.topCenter,
                  child: EmptyNote('No records'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: days.length,
                  itemBuilder: (context, i) => FadeIn(
                    key: ValueKey(days[i].$1),
                    index: i,
                    child: _day(store, days[i].$1, days[i].$2),
                  ),
                ),
        ),
      ],
    );
  }
}
