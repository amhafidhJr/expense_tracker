import 'package:flutter/material.dart';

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

  void _delete(Store store, Entry e) {
    trySave(context, store.delete(e.id));
    showMessage(
      context,
      'Record deleted',
      action: SnackBarAction(label: 'Undo', onPressed: () => store.save(e)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.entries.where((e) => _matches(store, e)).toList();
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
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: TextField(
                    controller: _query,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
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
          child: list.isEmpty
              ? const Align(
                  alignment: Alignment.topCenter,
                  child: EmptyNote('No records'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final e = list[i];
                    return Dismissible(
                      key: ValueKey(e.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: black,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete_outline, color: yellow),
                      ),
                      onDismissed: (_) => _delete(store, e),
                      child: FadeIn(
                        index: i,
                        child: EntryTile(
                          e,
                          onTap: () => openPage(
                            context,
                            EntryFormScreen(income: e.income, entry: e),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
