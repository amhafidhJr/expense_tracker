import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'notes.dart';

class NoteEditScreen extends StatefulWidget {
  const NoteEditScreen({super.key, this.note, this.group = ''});
  final Note? note;
  final String group;

  @override
  State<NoteEditScreen> createState() => _NoteEditScreenState();
}

class _NoteEditScreenState extends State<NoteEditScreen>
    with WidgetsBindingObserver {
  late final String _id = widget.note?.id ?? StoreScope.read(context).newId();
  late final _title = TextEditingController(text: widget.note?.title ?? '');
  late final _text = QuillController(
    document: _open(widget.note?.content),
    selection: const TextSelection.collapsed(offset: 0),
    // Maandishi tu, bila picha au HTML za kutoka nje
    config: const QuillControllerConfig(
      clipboardConfig: QuillClipboardConfig(enableExternalRichPaste: false),
    ),
  );
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late String _group = widget.note?.group ?? widget.group;
  late bool _pinned = widget.note?.pinned ?? false;
  late DateTime? _changed = widget.note?.changed;
  late String _saved;
  bool _closing = false;

  static Document _open(List<dynamic>? content) {
    if (content == null || content.isEmpty) return Document();
    try {
      return Document.fromJson(content);
    } catch (_) {
      return Document();
    }
  }

  // Kila kinachohifadhiwa, kwa kulinganisha
  String get _state => jsonEncode([
    _title.text.trim(),
    _group,
    _pinned,
    _text.document.toDelta().toJson(),
  ]);

  bool get _empty =>
      _title.text.trim().isEmpty &&
      _text.document.toPlainText().trim().isEmpty;

  Note _note() => Note(
    id: _id,
    changed: StoreScope.read(context).now,
    title: _title.text.trim(),
    group: _group,
    pinned: _pinned,
    content: jsonDecode(jsonEncode(_text.document.toDelta().toJson())) as List,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _saved = _state;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _title.dispose();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // Ukitoka kwenye app note isipotee
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused || _closing) return;
    if (_empty && _changed == null || _state == _saved) return;
    final note = _note();
    _saved = _state;
    _changed = note.changed;
    StoreScope.read(context).saveNote(note).catchError((_) => _saved = '');
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_state != _saved && !(_empty && _changed == null)) {
      final ok = await trySave(
        context,
        StoreScope.read(context).saveNote(_note()),
      );
      if (!mounted) return;
      if (ok) await showSuccess(context, 'Note saved', _title.text.trim());
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final yes = await confirm(
      context,
      title: 'Delete note?',
      text: _title.text.trim().isEmpty ? 'No title' : _title.text.trim(),
      action: 'Delete',
    );
    if (!yes || !mounted) return;
    _closing = true;
    final ok = await trySave(context, StoreScope.read(context).deleteNote(_id));
    if (!mounted) return;
    if (!ok) {
      _closing = false;
      return;
    }
    await showSuccess(context, 'Note deleted');
    if (mounted) Navigator.pop(context);
  }

  Future<void> _share() async {
    if (_empty) {
      await showAlert(context, 'This note is empty');
      return;
    }
    try {
      await Share.share(_note().plainText);
    } catch (_) {
      if (mounted) await showAlert(context, 'Could not send the note');
    }
  }

  Future<void> _pickGroup() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final group = await showDialog<String>(
      context: context,
      builder: (_) => _GroupDialog(_group),
    );
    if (group != null && mounted) setState(() => _group = group);
  }

  // Ikiwa imewashwa zima, vinginevyo washa
  void _toggle(Attribute<dynamic> style, bool on) =>
      _text.formatSelection(on ? Attribute.clone(style, null) : style);

  @override
  Widget build(BuildContext context) {
    final now = StoreScope.read(context).now;
    final changed = _changed;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (done, _) {
        if (!done) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            YellowTop(
              child: TopBar(
                '',
                back: true,
                actions: [
                  IconButton(
                    tooltip: _pinned ? 'Unpin' : 'Pin',
                    onPressed: () => setState(() => _pinned = !_pinned),
                    icon: Icon(
                      _pinned ? Icons.push_pin : Icons.push_pin_outlined,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Send',
                    onPressed: _share,
                    icon: const Icon(Icons.ios_share, size: 19),
                  ),
                  if (changed != null)
                    IconButton(
                      tooltip: 'Delete note',
                      onPressed: _delete,
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: TextField(
                controller: _title,
                autofocus: changed == null,
                maxLines: null,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _focus.requestFocus(),
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
                decoration: const InputDecoration(
                  hintText: 'Title',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Row(
                children: [
                  Material(
                    color: lightYellow,
                    borderRadius: BorderRadius.circular(10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _pickGroup,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            _group.isEmpty ? 'Add group' : _group,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  if (changed != null)
                    Expanded(
                      child: Text(
                        'Changed ${noteDay(changed, now).toLowerCaseDay()}, '
                        '${clockTime(changed)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: grey),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: QuillEditor(
                controller: _text,
                focusNode: _focus,
                scrollController: _scroll,
                config: QuillEditorConfig(
                  expands: true,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  placeholder: 'Write here',
                  onTapOutsideEnabled: false,
                  customStyles: _styles,
                  customStyleBuilder: (a) =>
                      a.key == Attribute.list.key && a.value == 'checked'
                      ? const TextStyle(
                          color: grey,
                          decoration: TextDecoration.lineThrough,
                        )
                      : const TextStyle(),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                child: ListenableBuilder(
                  listenable: _text,
                  builder: (_, _) => _tools(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tools() {
    final now = _text.getSelectionStyle().attributes;
    final list = now[Attribute.list.key]?.value;
    final tick = list == 'checked' || list == 'unchecked';
    final bold = now.containsKey(Attribute.bold.key);
    final italic = now.containsKey(Attribute.italic.key);
    final head = now.containsKey(Attribute.header.key);
    final bullet = list == 'bullet';
    return Material(
      color: black,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (final (icon, label, on, act) in [
              (
                Icons.check_box_outlined,
                'Checklist',
                tick,
                () => _toggle(Attribute.unchecked, tick),
              ),
              (
                Icons.format_bold,
                'Bold',
                bold,
                () => _toggle(Attribute.bold, bold),
              ),
              (
                Icons.format_italic,
                'Italic',
                italic,
                () => _toggle(Attribute.italic, italic),
              ),
              (
                Icons.title,
                'Heading',
                head,
                () => _toggle(Attribute.h2, head),
              ),
              (
                Icons.format_list_bulleted,
                'List',
                bullet,
                () => _toggle(Attribute.ul, bullet),
              ),
            ])
              _tool(icon, label, on, act),
            _tool(
              Icons.undo,
              'Undo',
              false,
              _text.hasUndo ? _text.undo : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tool(IconData icon, String label, bool on, VoidCallback? act) =>
      Expanded(
        child: Tooltip(
          message: label,
          child: Semantics(
            button: true,
            selected: on,
            child: InkWell(
              canRequestFocus: false,
              borderRadius: BorderRadius.circular(12),
              onTap: act,
              child: AnimatedContainer(
                duration: motion(context, 180),
                height: 40,
                decoration: BoxDecoration(
                  color: on ? yellow : yellow.withAlpha(0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: on
                      ? black
                      : (act == null ? const Color(0xFF6E6C63) : Colors.white),
                ),
              ),
            ),
          ),
        ),
      );
}

extension on String {
  // "Today" katikati ya sentensi, "22 Dec" inabaki
  String toLowerCaseDay() =>
      startsWith(RegExp('[TY]')) ? toLowerCase() : this;
}

const _ink = TextStyle(
  fontFamily: appFont,
  color: black,
  fontSize: 16,
  height: 1.5,
  wordSpacing: 1.2,
  decoration: TextDecoration.none,
);
const _none = HorizontalSpacing(0, 0);

final _styles = DefaultStyles(
  paragraph: const DefaultTextBlockStyle(
    _ink,
    _none,
    VerticalSpacing(3, 3),
    VerticalSpacing.zero,
    null,
  ),
  h2: DefaultTextBlockStyle(
    _ink.copyWith(fontSize: 18, height: 1.4, fontWeight: FontWeight.w700),
    _none,
    const VerticalSpacing(12, 4),
    VerticalSpacing.zero,
    null,
  ),
  placeHolder: DefaultTextBlockStyle(
    _ink.copyWith(color: grey),
    _none,
    const VerticalSpacing(3, 3),
    VerticalSpacing.zero,
    null,
  ),
  leading: const DefaultTextBlockStyle(
    _ink,
    _none,
    VerticalSpacing.zero,
    VerticalSpacing.zero,
    null,
  ),
  lists: DefaultListBlockStyle(
    _ink,
    _none,
    const VerticalSpacing(4, 4),
    const VerticalSpacing(4, 4),
    null,
    _TickBox(),
  ),
  link: const TextStyle(color: black, decoration: TextDecoration.underline),
);

class _TickBox extends QuillCheckboxBuilder {
  @override
  Widget build({
    required BuildContext context,
    required bool isChecked,
    required ValueChanged<bool> onChanged,
  }) => Semantics(
    checked: isChecked,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!isChecked),
      child: Align(
        alignment: Alignment.centerLeft,
        child: AnimatedContainer(
          duration: motion(context, 180),
          width: 21,
          height: 21,
          decoration: BoxDecoration(
            color: isChecked ? yellow : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: black, width: 1.5),
          ),
          child: isChecked ? const Icon(Icons.check, size: 14) : null,
        ),
      ),
    ),
  );
}

class _GroupDialog extends StatefulWidget {
  const _GroupDialog(this.now);
  final String now;

  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  late String _picked = widget.now;
  final _own = TextEditingController();

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  void _done(List<String> groups) {
    final own = _own.text.trim();
    // Jina lililopo tayari litumike lile lile
    final same = groups.where((g) => g.toLowerCase() == own.toLowerCase());
    Navigator.pop(
      context,
      own.isEmpty ? _picked : (same.isEmpty ? own : same.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = {
      ...StoreScope.of(context).groupsOfNotes,
      if (widget.now.isNotEmpty) widget.now,
    }.toList();
    return ModalCard(
      icon: Icons.folder_outlined,
      title: 'Group',
      extra: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final g in ['', ...groups])
                  ChoiceChip(
                    label: Text(g.isEmpty ? 'No group' : g),
                    selected: g == _picked,
                    onSelected: (_) => setState(() {
                      _picked = g;
                      _own.clear();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            LabeledField(
              label: 'New group',
              child: TextField(
                controller: _own,
                maxLength: 24,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => _done(groups),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
