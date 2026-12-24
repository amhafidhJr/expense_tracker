import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'backup.dart';
import 'categories.dart';
import 'change_pin.dart';

const _version = String.fromEnvironment('APP_VERSION', defaultValue: '1.6');

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static String _lockLabel(int minutes) => switch (minutes) {
    0 => 'Right away',
    1 => 'After 1 minute',
    _ => 'After $minutes minutes',
  };

  Future<void> _pickLock(BuildContext context, Store store) async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in const [0, 1, 2, 5])
              ListTile(
                title: Text(_lockLabel(m)),
                trailing: m == store.lockMinutes
                    ? const Icon(Icons.check, color: black)
                    : null,
                onTap: () => Navigator.pop(context, m),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (minutes == null || !context.mounted) return;
    await trySave(context, store.setLockMinutes(minutes));
  }

  Future<void> _deleteAll(BuildContext context, Store store) async {
    final backups = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteAllDialog(
        records: store.entries.length,
        loans: store.loans.length,
        toPay: store.toPay.length,
        notes: store.notes.length,
        backups: store.backups.length,
      ),
    );
    if (backups == null || !context.mounted) return;
    final ok = await trySave(context, store.deleteAll(backups: backups));
    if (!ok || !context.mounted) return;
    await showSuccess(context, 'All data deleted');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final empty =
        store.entries.isEmpty &&
        store.loans.isEmpty &&
        store.toPay.isEmpty &&
        store.notes.isEmpty &&
        store.backups.isEmpty;
    return Scaffold(
      body: Column(
        children: [
          const YellowTop(child: TopBar('Settings', back: true)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                const SectionTitle('Security'),
                AppCard(
                  child: Column(
                    children: [
                      _Row(
                        Icons.lock_outline,
                        'Change PIN',
                        onTap: () => openPage(context, const ChangePinScreen()),
                      ),
                      _Row(
                        Icons.timer_outlined,
                        'Ask for PIN',
                        value: _lockLabel(store.lockMinutes),
                        last: true,
                        onTap: () => _pickLock(context, store),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('Records'),
                AppCard(
                  child: _Row(
                    Icons.sell_outlined,
                    'Categories',
                    last: true,
                    onTap: () => openPage(context, const CategoriesScreen()),
                  ),
                ),
                const SectionTitle('Data'),
                AppCard(
                  child: Column(
                    children: [
                      _Row(
                        Icons.backup_outlined,
                        'Backup and restore',
                        onTap: () => openPage(context, const BackupScreen()),
                      ),
                      _Row(
                        Icons.delete_outline,
                        'Delete all data',
                        dark: true,
                        last: true,
                        onTap: empty && !store.hasOwnCategories
                            ? () => showAlert(context, 'Nothing to delete')
                            : () => _deleteAll(context, store),
                      ),
                    ],
                  ),
                ),
                const SectionTitle('About'),
                const AppCard(
                  child: _Row(
                    Icons.info_outline,
                    'Version',
                    value: _version,
                    last: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
    this.icon,
    this.label, {
    this.value,
    this.onTap,
    this.dark = false,
    this.last = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool dark;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          RoundIcon(icon, dark: dark),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 8),
            Text(value!, style: const TextStyle(fontSize: 13, color: grey)),
          ],
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.chevron_right, size: 18, color: grey),
            ),
        ],
      ),
    ),
  );
}

class _DeleteAllDialog extends StatefulWidget {
  const _DeleteAllDialog({
    required this.records,
    required this.loans,
    required this.toPay,
    required this.notes,
    required this.backups,
  });
  final int records;
  final int loans;
  final int toPay;
  final int notes;
  final int backups;

  @override
  State<_DeleteAllDialog> createState() => _DeleteAllDialogState();
}

class _DeleteAllDialogState extends State<_DeleteAllDialog> {
  bool _backups = false;

  @override
  Widget build(BuildContext context) => ModalCard(
    icon: Icons.delete_outline,
    title: 'Delete all data?',
    text:
        'Records: ${widget.records}, loans: ${widget.loans}, '
        'to pay: ${widget.toPay}, notes: ${widget.notes}. '
        'Receipts and your own categories will be removed too. '
        'Your PIN stays the same. This cannot be undone.',
    extra: widget.backups == 0
        ? null
        : CheckboxListTile(
            value: _backups,
            onChanged: (v) => setState(() => _backups = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Also delete saved backups (${widget.backups})',
              style: const TextStyle(fontSize: 14),
            ),
          ),
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _backups),
        child: const Text('Delete'),
      ),
    ],
  );
}
