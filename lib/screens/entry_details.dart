import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'entry_form.dart';

enum _Action { edit, delete }

/// Inaonyesha rekodi nzima, kisha kurekebisha au kufuta.
Future<void> openEntry(BuildContext context, Entry entry) async {
  final action = await showModalBottomSheet<_Action>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _EntryDetails(entry),
  );
  if (!context.mounted) return;
  switch (action) {
    case _Action.edit:
      await openPage(
        context,
        EntryFormScreen(income: entry.income, entry: entry),
      );
    case _Action.delete:
      await deleteEntry(context, entry);
    case null:
      break;
  }
}

Future<void> deleteEntry(BuildContext context, Entry e) async {
  final yes = await confirm(
    context,
    title: 'Delete record?',
    text: 'TSh ${money(e.total)}${e.name.isEmpty ? '' : ', ${e.name}'}',
    action: 'Delete',
  );
  if (!yes || !context.mounted) return;
  final store = StoreScope.read(context);
  final ok = await trySave(context, store.delete(e.id));
  if (ok && context.mounted) await showSuccess(context, 'Record deleted');
}

class _EntryDetails extends StatelessWidget {
  const _EntryDetails(this.entry);
  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final category = StoreScope.of(
      context,
    ).category(e.categoryId, income: e.income);
    final day = fullDay(e.date);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoundIcon(iconFor(category.icon), dark: e.income),
            const SizedBox(height: 8),
            Text(
              e.name.isEmpty ? category.name : e.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${e.income ? '+' : '−'} TSh ${money(e.total)}',
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.3,
                  fontWeight: FontWeight.w900,
                  fontFeatures: figures,
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (e.note.isNotEmpty) ...[
              _note(e.note),
              const SizedBox(height: 10),
            ],
            _line(e.income ? 'Received from' : 'Category', category.name),
            _line(
              'Date',
              e.method == 'SMS' ? '$day, ${clockTime(e.date)}' : day,
            ),
            _line('Method', e.method),
            if (e.fee > 0) ...[
              _line('Payment', money(e.amount)),
              _line('Fee', money(e.fee)),
            ],
            if (e.ref != null) _line('Reference', e.ref!),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, _Action.delete),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context, _Action.edit),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _note(String text) => Container(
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

  Widget _line(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: grey)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}
