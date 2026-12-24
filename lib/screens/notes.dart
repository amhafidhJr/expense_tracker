import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'note_edit.dart';

String noteDay(DateTime d, DateTime now) {
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(d.year, d.month, d.day)).inHours;
  if (days < 12) return 'Today';
  if (days < 36) return 'Yesterday';
  return d.year == now.year ? shortDay(d) : fullDay(d);
}

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _words = TextEditingController();
  bool _searching = false;
  String? _group;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    _words.clear();
  });

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final groups = [
      for (final g in store.groupsOfNotes)
        if (store.notes.any((n) => n.group == g)) g,
    ];
    final group = groups.contains(_group) ? _group : null;
    final notes = store.notes
        .where((n) => group == null || n.group == group)
        .where((n) => n.matches(_words.text))
        .toList();
    return Scaffold(
      body: Column(
        children: [
          YellowTop(
            child: Column(
              children: [
                TopBar(
                  'Notes',
                  back: true,
                  actions: [
                    if (store.notes.isNotEmpty)
                      IconButton(
                        tooltip: _searching ? 'Close search' : 'Search',
                        onPressed: _toggleSearch,
                        icon: Icon(_searching ? Icons.close : Icons.search),
                      ),
                  ],
                ),
                AnimatedSize(
                  duration: motion(context, 220),
                  curve: Curves.easeOutCubic,
                  child: !_searching
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: TextField(
                            controller: _words,
                            autofocus: true,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Search notes',
                              prefixIcon: Icon(Icons.search, size: 18),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              children: [
                if (groups.isNotEmpty) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final g in [null, ...groups])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(g ?? 'All'),
                              selected: g == group,
                              onSelected: (_) => setState(() => _group = g),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (notes.isEmpty)
                  EmptyNote(
                    _words.text.isEmpty ? 'No notes yet' : 'Nothing found',
                    icon: Icons.description_outlined,
                  )
                else
                  _columns(notes, store.now),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: PressScale(
                child: FilledButton.icon(
                  onPressed: () =>
                      openPage(context, NoteEditScreen(group: group ?? '')),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New note'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Kadi inaenda upande mfupi zaidi
  Widget _columns(List<Note> notes, DateTime now) {
    final sides = [<Widget>[], <Widget>[]];
    final heights = [0, 0];
    for (final (i, n) in notes.indexed) {
      final side = heights[0] <= heights[1] ? 0 : 1;
      heights[side] += 4;
      for (final l in n.lines.take(_NoteCard.most)) {
        heights[side] += l.text.length > 24 ? 2 : 1;
      }
      sides[side].add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: FadeIn(
            key: ValueKey(n.id),
            index: i,
            child: _NoteCard(n, now),
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: sides[0])),
        const SizedBox(width: 10),
        Expanded(child: Column(children: sides[1])),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard(this.note, this.now);
  final Note note;
  final DateTime now;

  static const most = 5;

  // Rangi moja kila mara kwa note ile ile
  Color get _color {
    if (note.pinned) return black;
    final sum = note.id.codeUnits.fold(0, (a, b) => a + b);
    return const [Colors.white, lightYellow, yellow][sum % 3];
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    final dark = note.pinned;
    final ink = dark ? Colors.white : black;
    final soft = dark
        ? const Color(0xFFC9C7BD)
        : (color == yellow ? const Color(0xFF4A473C) : grey);
    final lines = note.lines;
    final ticks = lines.where((l) => l.done != null).length;
    final done = lines.where((l) => l.done ?? false).length;
    final day = noteDay(note.changed, now);
    return PressScale(
      child: Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color == Colors.white ? line : color),
        ),
        child: InkWell(
          onTap: () => openPage(context, NoteEditScreen(note: note)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          note.title.isEmpty ? 'No title' : note.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                      if (dark)
                        const Padding(
                          padding: EdgeInsets.only(left: 4, top: 2),
                          child: Icon(
                            Icons.push_pin_outlined,
                            size: 15,
                            color: Colors.white,
                            semanticLabel: 'Pinned',
                          ),
                        ),
                    ],
                  ),
                  if (lines.isNotEmpty) const SizedBox(height: 7),
                  for (final l in lines.take(most)) _line(l, ink, soft, dark),
                  const SizedBox(height: 8),
                  Text(
                    ticks == 0 ? day : '$day, $done of $ticks done',
                    style: TextStyle(fontSize: 11, color: soft),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(NoteLine l, Color ink, Color soft, bool dark) {
    final done = l.done;
    final text = Text(
      l.text,
      maxLines: done == null ? 3 : 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        height: 1.5,
        color: done ?? false ? soft : ink,
        decoration: done ?? false ? TextDecoration.lineThrough : null,
        decorationColor: soft,
      ),
    );
    if (done == null && !l.bullet) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3, right: 7),
          child: done == null
              ? Icon(Icons.circle, size: 5, color: ink)
              : Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: done ? yellow : null,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: dark ? yellow : black,
                      width: 1.3,
                    ),
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 9, color: black)
                      : null,
                ),
        ),
        Expanded(child: text),
      ],
    );
  }
}
