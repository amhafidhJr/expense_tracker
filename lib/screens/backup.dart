import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  // Zuia kubonyeza mara mbili
  Future<void> _run(Future<void> Function() work, String error) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
    } catch (_) {
      if (mounted) await showAlert(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(File file) => Share.shareXFiles([
    XFile(
      file.path,
      mimeType: file.path.endsWith('.zip')
          ? 'application/zip'
          : 'application/json',
    ),
  ], subject: 'My Finance backup');

  Future<void> _save() => _run(() async {
    final file = await StoreScope.read(context).createBackup();
    if (file == null) return;
    await _share(file);
    if (mounted) {
      await showSuccess(
        context,
        'Backup saved',
        'Keep a copy outside this phone too.',
      );
    }
  }, 'Could not save the backup.');

  Future<void> _pickFile() => _run(() async {
    final result = await FilePicker.platform.pickFiles();
    final path = result?.files.single.path;
    if (path != null) await _restore(File(path));
  }, 'This file is not a My Finance backup.');

  Future<void> _restoreSaved(File file) =>
      _run(() => _restore(file), 'This backup could not be opened.');

  Future<void> _restore(File file) async {
    final data = Store.readJson(await Store.readBackup(file));
    final entries = data.entries;
    if (!mounted) return;
    final store = StoreScope.read(context);
    final yes = await confirm(
      context,
      title: 'Restore backup?',
      text:
          'It has ${entries.length} records, ${data.loans.length} loans '
          'and ${data.notes.length} notes. '
          'They will replace everything in the app now.',
      action: 'Restore',
      icon: Icons.restore,
    );
    if (!yes) return;
    await store.restoreFile(file);
    if (mounted) {
      await showSuccess(
        context,
        'Backup restored',
        'Records: ${entries.length}, loans: ${data.loans.length}, '
            'notes: ${data.notes.length}',
      );
    }
  }

  Future<void> _open(BackupFile b) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Send a copy'),
              onTap: () => Navigator.pop(context, 'share'),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore'),
              onTap: () => Navigator.pop(context, 'restore'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'share') {
      await _run(() => _share(b.file), 'Could not share the backup.');
    } else if (action == 'restore') {
      await _restoreSaved(b.file);
    }
  }

  @override
  Widget build(BuildContext context) {
    final backups = StoreScope.of(context).backups;
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TopBar('Backup', back: true),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Last backup',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        backups.isEmpty
                            ? 'Not yet'
                            : fullDay(backups.first.saved),
                        style: const TextStyle(
                          fontSize: 26,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                PressScale(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.upload, size: 18),
                    label: const Text('Save backup'),
                  ),
                ),
                const SizedBox(height: 10),
                PressScale(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _pickFile,
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('Restore backup'),
                  ),
                ),
                if (backups.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  const SectionTitle('Saved backups'),
                  AppCard(
                    child: Column(
                      children: [
                        for (final (i, b) in backups.indexed)
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                            ),
                            shape: i == backups.length - 1
                                ? null
                                : const Border(bottom: BorderSide(color: line)),
                            leading: const RoundIcon(
                              Icons.description_outlined,
                            ),
                            title: Text(
                              b.name.replaceAll(RegExp(r'\.(json|zip)$'), ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${fullDay(b.saved)}, ${clockTime(b.saved)}',
                              style: const TextStyle(fontSize: 12, color: grey),
                            ),
                            onTap: _busy ? null : () => _open(b),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
