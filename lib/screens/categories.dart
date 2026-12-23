import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final store = StoreScope.read(context);
    final name = _name.text.trim();
    if (name.isEmpty) return;
    if (store.categoryExists(name)) {
      await showAlert(context, '$name is already there');
      return;
    }
    final ok = await trySave(context, store.addCategory(name));
    if (!ok || !mounted) return;
    _name.clear();
    FocusScope.of(context).unfocus();
    await showSuccess(context, 'Category added', name);
  }

  Future<void> _rename(Category c) async {
    final store = StoreScope.read(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(c.name),
    );
    if (name == null || name.isEmpty || !mounted) return;
    if (store.categoryExists(name, exceptId: c.id)) {
      await showAlert(context, '$name is already there');
      return;
    }
    final ok = await trySave(context, store.renameCategory(c.id, name));
    if (ok && mounted) await showSuccess(context, 'Category renamed', name);
  }

  Future<void> _delete(Category c, int count) async {
    final store = StoreScope.read(context);
    final yes = await confirm(
      context,
      title: 'Delete ${c.name}?',
      text: count == 0
          ? 'This category has no records.'
          : 'Its records will move to Other. Records: $count',
      action: 'Delete',
    );
    if (!yes || !mounted) return;
    final ok = await trySave(context, store.deleteCategory(c.id));
    if (ok && mounted) await showSuccess(context, 'Category deleted', c.name);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.categories(income: false);
    return Scaffold(
      body: Column(
        children: [
          const YellowTop(child: TopBar('Categories', back: true)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: LabeledField(
                    label: 'New category',
                    child: TextField(
                      controller: _name,
                      maxLength: 24,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _add(),
                      decoration: const InputDecoration(counterText: ''),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PressScale(
                  child: FilledButton.icon(
                    onPressed: _add,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      for (final (i, c) in list.indexed)
                        FadeIn(
                          key: ValueKey(c.id),
                          index: i,
                          child: _tile(store, c, last: i == list.length - 1),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Store store, Category c, {required bool last}) {
    final mine = store.entries.where((e) => e.categoryId == c.id);
    final count = mine.length;
    final total = mine.fold(0, (sum, e) => sum + e.total);
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      margin: const EdgeInsets.only(left: 14),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          RoundIcon(iconFor(c.icon)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  count == 1 ? '1 record' : '$count records',
                  style: const TextStyle(fontSize: 12, color: grey),
                ),
              ],
            ),
          ),
          Text(
            money(total),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFeatures: figures,
            ),
          ),
          if (c.id == otherExpense)
            const SizedBox(width: 48)
          else
            PopupMenuButton<String>(
              tooltip: 'Edit ${c.name}',
              iconSize: 18,
              onSelected: (v) => v == 'rename' ? _rename(c) : _delete(c, count),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
        ],
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog(this.name);
  final String name;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() => Navigator.pop(context, _name.text.trim());

  @override
  Widget build(BuildContext context) => ModalCard(
    icon: Icons.edit_outlined,
    title: 'Rename category',
    extra: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 24,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => _done(),
      decoration: const InputDecoration(counterText: ''),
    ),
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _done, child: const Text('Save')),
    ],
  );
}
