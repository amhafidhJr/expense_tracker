import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'format.dart';
import 'models.dart';
import 'period.dart';

class BackupFile {
  const BackupFile(this.file, this.saved);
  final File file;
  final DateTime saved;

  String get name => file.uri.pathSegments.last;
}

/// Kila kitu kilichomo kwenye faili la backup.
class SavedData {
  const SavedData(
    this.categories,
    this.entries,
    this.loans,
    this.toPay,
    this.notes,
  );
  final List<Category> categories;
  final List<Entry> entries;
  final List<Loan> loans;
  final List<ToPay> toPay;
  final List<Note> notes;
}

class PeriodReport {
  PeriodReport(this.period, this.entries, List<Category> categories) {
    for (final e in entries) {
      if (e.income) {
        received += e.total;
        continue;
      }
      spent += e.total;
      _sums[e.categoryId] = (_sums[e.categoryId] ?? 0) + e.total;
      _counts[e.categoryId] = (_counts[e.categoryId] ?? 0) + 1;
    }
    byCategory = [
      for (final c in categories)
        if (_sums.containsKey(c.id)) (c, _sums[c.id]!, _counts[c.id]!),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
  }

  final Period period;
  final List<Entry> entries;
  final Map<String, int> _sums = {};
  final Map<String, int> _counts = {};
  int received = 0;
  int spent = 0;
  late final List<(Category, int, int)> byCategory;

  int get spentCount => entries.where((e) => !e.income).length;
  int share(int amount) => spent == 0 ? 0 : (amount * 100 / spent).round();

  bool get byDay => period.days <= 14;

  /// Matumizi kwa siku au wiki. Tupu kama muda ni mrefu, miezi inatosha.
  List<(String, int)> get steps {
    final days = period.days;
    if (days > 45) return const [];
    final from = period.from;
    DateTime day(int i) => DateTime(from.year, from.month, from.day + i);
    final size = byDay ? 1 : 7;
    final found = <Period>[
      for (var i = 0; i < days; i += size)
        Period(day(i), day(i + size > days ? days - 1 : i + size - 1)),
    ];
    // Siku 29 hadi 31 ziwe kwenye wiki ya nne
    if (period.isMonth && found.length > 4) {
      found.replaceRange(3, 5, [Period(found[3].from, period.to)]);
    }
    return [
      for (final p in found)
        (
          byDay ? '${p.from.day}' : '${p.from.day}–${p.to.day}',
          entries
              .where((e) => !e.income && p.contains(e.date))
              .fold(0, (sum, e) => sum + e.total),
        ),
    ];
  }
}

/// Pesa ya chanzo kimoja kwa muda uliochaguliwa.
class SourceReport {
  SourceReport(this.name, this.incomes, this.entries, this.loans);

  /// null = matumizi ambayo hayajachaguliwa chanzo.
  final String? name;
  final List<Entry> incomes;
  final List<Entry> entries;
  final List<Loan> loans;

  int get received => incomes.fold(0, (sum, e) => sum + e.total);
  int get used =>
      entries.fold(0, (sum, e) => sum + e.total) +
      loans.fold(0, (sum, l) => sum + l.amount);
  int get count => entries.length + loans.length;
}

/// Malipo yote kwa mtu au bili moja.
class PayeeReport {
  PayeeReport(this.name, this.entries);
  final String name;
  final List<Entry> entries;

  int get total => entries.fold(0, (sum, e) => sum + e.total);
}

class Store extends ChangeNotifier {
  Store({this.dir, Directory? photoDir, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _photoDir =
          photoDir ?? (dir == null ? null : Directory('${dir.path}/photos'));

  final Directory? dir;
  final Directory? _photoDir;
  final DateTime Function() _clock;
  List<Entry> _entries = [];
  List<Loan> _loans = [];
  List<ToPay> _toPay = [];
  List<Note> _notes = [];
  List<Category> _categories = [...defaultCategories];
  List<BackupFile> _backups = [];
  Future<void> _writing = Future.value();
  int _lastId = 0;
  String _pin = '1212';
  int _lockMinutes = 2;

  static Future<Store> open() async {
    final store = Store(dir: await getApplicationDocumentsDirectory());
    await store.load();
    return store;
  }

  DateTime get now => _clock();
  int get lockMinutes => _lockMinutes;
  bool get hasOwnCategories =>
      _categories.length != defaultCategories.length ||
      _categories.any((c) => c.id.startsWith('c-'));
  bool isPin(String typed) => typed == _pin;

  Future<void> setLockMinutes(int minutes) async {
    if (dir != null) {
      await _lockFile.writeAsString('$minutes', flush: true);
    }
    _lockMinutes = minutes;
    notifyListeners();
  }

  // PIN inabaki; kila kitu kingine kinafutwa
  Future<void> deleteAll({required bool backups}) async {
    _entries = [];
    _loans = [];
    _toPay = [];
    _notes = [];
    _categories = [...defaultCategories];
    await _changed();
    final folder = dir;
    if (folder == null) return;
    // Nakala za zamani zisibaki na rekodi zilizofutwa
    for (final name in [
      'data.previous.json',
      'data.json.damaged',
      'data.previous.json.damaged',
    ]) {
      final file = File('${folder.path}/$name');
      if (await file.exists()) await file.delete();
    }
    final photos = _photoDir;
    if (photos != null && await photos.exists()) {
      await photos.delete(recursive: true);
    }
    if (backups) {
      for (final b in _backups) {
        await b.file.delete();
      }
      await _readBackups();
      notifyListeners();
    }
  }

  // PIN inakaa kwenye simu tu, haiingii kwenye backup
  Future<void> setPin(String pin) async {
    if (dir != null) await _pinFile.writeAsString(pin, flush: true);
    _pin = pin;
  }

  List<Entry> get entries => List.unmodifiable(_entries);
  List<ToPay> get toPay => List.unmodifiable(_toPay);
  List<Note> get notes => List.unmodifiable(_notes);
  List<Loan> get loans => List.unmodifiable(_loans);
  List<BackupFile> get backups => List.unmodifiable(_backups);
  List<Category> categories({required bool income}) =>
      _categories.where((c) => c.income == income).toList();

  Category category(String id, {required bool income}) {
    final fallback = income ? otherIncome : otherExpense;
    return _categories.firstWhere(
      (c) => c.id == id,
      orElse: () => _categories.firstWhere((c) => c.id == fallback),
    );
  }

  PeriodReport report(Period period) => PeriodReport(
    period,
    _entries.where((e) => period.contains(e.date)).toList(),
    categories(income: false),
  );

  String payeeOf(Entry e) =>
      e.name.isEmpty ? category(e.categoryId, income: false).name : e.name;

  /// [period] null = muda wote.
  List<PayeeReport> payees({Period? period, String? categoryId}) {
    final found = <String, PayeeReport>{};
    for (final e in _entries) {
      if (e.income) continue;
      if (period != null && !period.contains(e.date)) continue;
      if (categoryId != null && e.categoryId != categoryId) continue;
      final name = payeeOf(e);
      found
          .putIfAbsent(name.toLowerCase(), () => PayeeReport(name, []))
          .entries
          .add(e);
    }
    return found.values.toList()..sort((a, b) => b.total.compareTo(a.total));
  }

  PayeeReport payee(String name, {Period? period, String? categoryId}) =>
      payees(period: period, categoryId: categoryId).firstWhere(
        (p) => p.name.toLowerCase() == name.toLowerCase(),
        orElse: () => PayeeReport(name, []),
      );

  /// Mwezi mmoja: miezi sita mpaka huo. Tarehe nyingine: miezi yake tu.
  /// Miezi ya kabla ya kuanza kutumia app haionekani.
  List<PeriodReport> compare(Period period) {
    if (_entries.isEmpty) return const [];
    final first = monthOf(_entries.last.date);
    final from = period.from;
    final months = period.isMonth
        ? [
            for (var i = 0; i < 6; i++)
              Period.month(DateTime(from.year, from.month - i)),
          ]
        : period.months;
    return [
      for (final m in months)
        if (!m.to.isBefore(first)) report(m),
    ];
  }

  List<DateTime> get months {
    final all = {monthOf(now), for (final e in _entries) monthOf(e.date)};
    return all.toList()..sort((a, b) => b.compareTo(a));
  }

  String newId() {
    final t = DateTime.now().microsecondsSinceEpoch;
    _lastId = t > _lastId ? t : _lastId + 1;
    return _lastId.toRadixString(36);
  }

  Set<String> get _usedPhotos => {
    for (final e in _entries) ...e.photos,
    for (final l in _loans) ...[
      ...l.photos,
      for (final p in l.payments) ...p.photos,
    ],
  };

  File photo(String name) => File('${_photoDir?.path}/$name');

  /// Nakili picha ndani ya app; inarudisha jina lake.
  String addPhoto(String path) {
    final name =
        '${newId()}.${path.toLowerCase().endsWith('.png') ? 'png' : 'jpg'}';
    _photoDir!.createSync(recursive: true);
    File(path).copySync(photo(name).path);
    return name;
  }

  // Picha za rekodi zilizofutwa au fomu zilizoachwa
  Future<void> _sweepPhotos() async {
    final folder = _photoDir!;
    if (!await folder.exists()) return;
    final used = _usedPhotos;
    await for (final f in folder.list()) {
      if (f is File && !used.contains(f.uri.pathSegments.last)) {
        await f.delete();
      }
    }
  }

  List<String> get groupsOfNotes => {
    ...noteGroups,
    for (final n in _notes)
      if (n.group.isNotEmpty) n.group,
  }.toList();

  Future<void> saveNote(Note note) {
    _notes = [
      for (final n in _notes)
        if (n.id != note.id) n,
      note,
    ];
    return _changed();
  }

  Future<void> deleteNote(String id) {
    _notes = _notes.where((n) => n.id != id).toList();
    return _changed();
  }

  Future<void> saveToPay(ToPay item) {
    _toPay = [
      for (final t in _toPay)
        if (t.id != item.id) t,
      item,
    ];
    return _changed();
  }

  Future<void> deleteToPay(String id) {
    _toPay = _toPay.where((t) => t.id != id).toList();
    return _changed();
  }

  /// Kilicholipwa kinaingia matumizi; cha kila mwezi kinasogea mbele.
  Future<void> payItem(ToPay item, Entry entry) {
    _entries = [..._entries, entry];
    _toPay = [
      for (final t in _toPay)
        if (t.id != item.id) t else if (t.monthly) t.nextMonth(entry.date),
    ];
    return _changed();
  }

  int loansLeft({required bool given}) => _loans
      .where((l) => l.given == given && !l.done)
      .fold(0, (sum, l) => sum + l.left);

  Loan? findLoan(String id) {
    for (final l in _loans) {
      if (l.id == id) return l;
    }
    return null;
  }

  // SMS moja isihifadhiwe mara mbili, hata kama ni mkopo
  bool isRefUsed(String? ref) =>
      ref != null &&
      (findByRef(ref) != null ||
          _loans.any(
            (l) => l.ref == ref || l.payments.any((p) => p.ref == ref),
          ));

  /// [fee] ni makato ya kutuma, yanabaki kuwa matumizi.
  Future<void> saveLoan(Loan loan, {Entry? fee}) {
    _loans = [
      for (final l in _loans)
        if (l.id != loan.id) l,
      loan,
    ];
    if (fee != null) _entries = [..._entries, fee];
    return _changed();
  }

  Future<void> addPayment(Loan loan, LoanPayment payment, {Entry? fee}) =>
      saveLoan(loan.withPayments([...loan.payments, payment]), fee: fee);

  Future<void> deletePayment(Loan loan, String paymentId) => saveLoan(
    loan.withPayments([
      for (final p in loan.payments)
        if (p.id != paymentId) p,
    ]),
  );

  Future<void> deleteLoan(String id) {
    _loans = _loans.where((l) => l.id != id).toList();
    return _changed();
  }

  Entry? findByRef(String? ref) {
    if (ref == null) return null;
    for (final e in _entries) {
      if (e.ref == ref) return e;
    }
    return null;
  }

  /// Aina iliyotumika mara ya mwisho kwa jina hili.
  String? lastCategoryFor(String name, {required bool income}) {
    if (name.isEmpty) return null;
    for (final e in _entries) {
      if (e.income == income && e.name.toLowerCase() == name.toLowerCase()) {
        return e.categoryId;
      }
    }
    return null;
  }

  /// Jina la chanzo cha mapato: "TRA", au aina yake kama halina jina.
  String sourceOf(Entry income) => income.name.isEmpty
      ? category(income.categoryId, income: true).name
      : income.name;

  static bool _same(String? a, String? b) =>
      a?.toLowerCase() == b?.toLowerCase();

  /// Mapato ya karibuni ya kila chanzo, jipya kwanza.
  List<(String, Entry)> get sources {
    final found = <String, (String, Entry)>{};
    for (final e in _entries.where((e) => e.income)) {
      final name = sourceOf(e);
      found.putIfAbsent(name.toLowerCase(), () => (name, e));
    }
    return found.values.toList();
  }

  SourceReport sourceReport(String? name, Period period) {
    final entries = _entries.where((e) => period.contains(e.date)).toList();
    return SourceReport(
      name,
      name == null
          ? const []
          : entries.where((e) => e.income && _same(sourceOf(e), name)).toList(),
      entries.where((e) => !e.income && _same(e.source, name)).toList(),
      name == null
          ? const []
          : _loans
                .where(
                  (l) =>
                      l.given &&
                      period.contains(l.date) &&
                      _same(l.source, name),
                )
                .toList(),
    );
  }

  /// Vyanzo vyote vilivyopokea au kutumika kwa muda huu.
  List<SourceReport> sourceReports(Period period) {
    final names = <String, String>{
      for (final (name, _) in sources) name.toLowerCase(): name,
    };
    // Chanzo kinabaki hata kama mapato yake yamefutwa
    for (final used in [
      for (final e in _entries) e.source,
      for (final l in _loans) l.source,
    ]) {
      if (used != null) names.putIfAbsent(used.toLowerCase(), () => used);
    }
    return [
        for (final name in names.values) sourceReport(name, period),
      ].where((s) => s.count > 0 || s.incomes.isNotEmpty).toList()
      ..sort((a, b) => b.received.compareTo(a.received));
  }

  // Ukibadilisha jina la mapato, matumizi yake yanafuata
  void _renameSource(Entry entry) {
    if (!entry.income) return;
    final old = _entries.where((e) => e.id == entry.id && e.income);
    if (old.isEmpty) return;
    final from = sourceOf(old.first);
    final to = sourceOf(entry);
    final shared = _entries.any(
      (e) => e.income && e.id != entry.id && _same(sourceOf(e), from),
    );
    if (from == to || shared) return;
    _entries = [
      for (final e in _entries)
        _same(e.source, from) ? e.copyWith(source: () => to) : e,
    ];
    _loans = [
      for (final l in _loans) _same(l.source, from) ? l.withSource(to) : l,
    ];
  }

  // Inaongeza mpya au kubadilisha iliyopo
  Future<void> save(Entry entry) {
    _renameSource(entry);
    _entries = [
      for (final e in _entries)
        if (e.id != entry.id) e,
      entry,
    ];
    return _changed();
  }

  Future<void> delete(String id) {
    _entries = _entries.where((e) => e.id != id).toList();
    return _changed();
  }

  bool categoryExists(String name, {String? exceptId}) => _categories.any(
    (c) =>
        !c.income &&
        c.id != exceptId &&
        c.name.toLowerCase() == name.trim().toLowerCase(),
  );

  Future<void> addCategory(String name) {
    final other = _categories.indexWhere((c) => c.id == otherExpense);
    _categories = [..._categories]
      ..insert(other, Category('c-${newId()}', name.trim()));
    return _changed();
  }

  Future<void> renameCategory(String id, String name) {
    _categories = [
      for (final c in _categories) c.id == id ? c.rename(name.trim()) : c,
    ];
    return _changed();
  }

  // Rekodi zake zinahamia "Other"
  Future<void> deleteCategory(String id) {
    if (id == otherExpense || id == otherIncome) return Future.value();
    _categories = _categories.where((c) => c.id != id).toList();
    _entries = [
      for (final e in _entries)
        e.categoryId == id
            ? e.copyWith(categoryId: e.income ? otherIncome : otherExpense)
            : e,
    ];
    _toPay = [
      for (final t in _toPay)
        t.categoryId == id ? t.copyWith(categoryId: otherExpense) : t,
    ];
    return _changed();
  }

  String exportJson() => jsonEncode({
    'app': 'my_expenses',
    'version': 1,
    'savedAt': now.toIso8601String(),
    'categories': [for (final c in _categories) c.toJson()],
    'entries': [for (final e in _entries) e.toJson()],
    'loans': [for (final l in _loans) l.toJson()],
    'toPay': [for (final t in _toPay) t.toJson()],
    'notes': [for (final n in _notes) n.toJson()],
  });

  /// Inatupa FormatException kama faili si backup ya app hii.
  static SavedData readJson(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['app'] != 'my_expenses') throw const FormatException('Not ours');
      final categories = [
        for (final c in j['categories'] as List)
          Category.fromJson(c as Map<String, dynamic>),
      ];
      for (final need in defaultCategories) {
        final must = need.id == otherExpense || need.id == otherIncome;
        if (must && !categories.any((c) => c.id == need.id)) {
          categories.add(need);
        }
      }
      final entries = [
        for (final e in j['entries'] as List)
          Entry.fromJson(e as Map<String, dynamic>),
      ];
      // Backup za zamani hazina mikopo
      final loans = [
        for (final l in j['loans'] as List? ?? const [])
          Loan.fromJson(l as Map<String, dynamic>),
      ];
      final toPay = [
        for (final t in j['toPay'] as List? ?? const [])
          ToPay.fromJson(t as Map<String, dynamic>),
      ];
      final notes = [
        for (final n in j['notes'] as List? ?? const [])
          Note.fromJson(n as Map<String, dynamic>),
      ];
      return SavedData(categories, entries, loans, toPay, notes);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Damaged backup');
    }
  }

  static const _dataName = 'data.json';

  // Zip zote zinaanza na PK
  static Future<bool> _isZip(File file) async {
    final start = await file.openRead(0, 2).expand((b) => b).toList();
    return start.length == 2 && start[0] == 0x50 && start[1] == 0x4B;
  }

  static Future<T> _openZip<T>(
    File file,
    Future<T> Function(Archive) work,
  ) async {
    final input = InputFileStream(file.path);
    try {
      return await work(ZipDecoder().decodeStream(input));
    } finally {
      await input.close();
    }
  }

  /// Maandishi ya backup, iwe .json ya zamani au .zip yenye picha.
  static Future<String> readBackup(File file) async {
    if (!await _isZip(file)) return file.readAsString();
    return _openZip(file, (zip) async {
      final data = zip.find(_dataName)?.readBytes();
      if (data == null) throw const FormatException('Not ours');
      return utf8.decode(data);
    });
  }

  Future<void> restoreFile(File file) async {
    final text = await readBackup(file);
    readJson(text);
    // Picha kwanza: majina hayagongani, na faili hili linaweza kuondolewa
    if (await _isZip(file)) await _openZip(file, _takePhotos);
    await restore(text);
  }

  Future<void> _takePhotos(Archive zip) async {
    await _photoDir!.create(recursive: true);
    for (final f in zip.files) {
      final name = RegExp(
        r'^photos/([a-z0-9]+\.(?:jpg|png))$',
      ).firstMatch(f.name)?.group(1);
      if (name == null) continue;
      final bytes = f.readBytes();
      if (bytes != null) await photo(name).writeAsBytes(bytes, flush: true);
      f.clear();
    }
  }

  Future<void> restore(String text) async {
    final data = readJson(text);
    // Hifadhi za sasa kwanza, ikitokea umekosea faili
    if (_entries.isNotEmpty ||
        _loans.isNotEmpty ||
        _toPay.isNotEmpty ||
        _notes.isNotEmpty) {
      await createBackup();
    }
    _use(data);
    await _changed();
  }

  void _use(SavedData data) {
    _categories = data.categories;
    _entries = data.entries;
    _loans = data.loans;
    _toPay = data.toPay;
    _notes = data.notes;
  }

  /// .json kama hakuna picha, .zip kama zipo.
  Future<File?> createBackup() async {
    final folder = dir;
    if (folder == null) return null;
    final d = now;
    final stamp =
        '${d.year}-${two(d.month)}-${two(d.day)}-'
        '${two(d.hour)}${two(d.minute)}${two(d.second)}';
    final photos = [
      for (final name in _usedPhotos)
        if (await photo(name).exists()) photo(name),
    ];
    final type = photos.isEmpty ? 'json' : 'zip';
    final file = File('${folder.path}/backups/my-finance-$stamp.$type');
    await file.parent.create(recursive: true);
    // Jina la muda, ili backup isiyokamilika isionekane
    final temp = File('${file.path}.part');
    if (photos.isEmpty) {
      await temp.writeAsString(exportJson(), flush: true);
    } else {
      final zip = ZipFileEncoder()..create(temp.path);
      zip.addArchiveFile(
        ArchiveFile.bytes(_dataName, utf8.encode(exportJson())),
      );
      for (final p in photos) {
        await zip.addFile(
          p,
          'photos/${p.uri.pathSegments.last}',
          ZipFileEncoder.store,
        );
      }
      await zip.close();
    }
    await temp.rename(file.path);
    await _readBackups();
    // Zenye picha ni kubwa, baki na tatu tu
    final big = _backups.where((b) => b.name.endsWith('.zip')).skip(3);
    for (final old in {..._backups.skip(10), ...big}) {
      await old.file.delete();
    }
    await _readBackups();
    notifyListeners();
    return file;
  }

  Future<void> _readBackups() async {
    final folder = Directory('${dir!.path}/backups');
    if (!await folder.exists()) {
      _backups = [];
      return;
    }
    final found = <BackupFile>[];
    await for (final f in folder.list()) {
      if (f is File && (f.path.endsWith('.json') || f.path.endsWith('.zip'))) {
        found.add(BackupFile(f, await f.lastModified()));
      }
    }
    found.sort((a, b) => b.name.compareTo(a.name));
    _backups = found;
  }

  File get _file => File('${dir!.path}/data.json');
  File get _pinFile => File('${dir!.path}/pin.txt');
  File get _lockFile => File('${dir!.path}/lock.txt');
  File get _previous => File('${dir!.path}/data.previous.json');

  Future<void> load() async {
    if (dir == null) return;
    await _readBackups();
    if (await _pinFile.exists()) {
      final saved = await _pinFile.readAsString();
      if (RegExp(r'^\d{4}$').hasMatch(saved)) _pin = saved;
    }
    if (await _lockFile.exists()) {
      _lockMinutes = int.tryParse(await _lockFile.readAsString()) ?? 2;
    }
    for (final file in [_file, _previous]) {
      if (!await file.exists()) continue;
      try {
        final data = readJson(await file.readAsString());
        _use(data);
        _sort();
        // Nakala ya awali haina rekodi ya mwisho, usifute picha zake
        if (file.path == _file.path) await _sweepPhotos();
        return;
      } on Exception {
        // Weka nakala ya faili bovu, jaribu la awali
        await file.copy('${file.path}.damaged');
      }
    }
  }

  void _sort() {
    _entries.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    // Cha karibu kwanza, visivyo na tarehe mwisho
    _toPay.sort((a, b) {
      final x = a.due, y = b.due;
      if (x == null || y == null) {
        if (x == null && y == null) return a.id.compareTo(b.id);
        return x == null ? 1 : -1;
      }
      final byDate = x.compareTo(y);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    _notes.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      final byDate = b.changed.compareTo(a.changed);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    _loans.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  }

  Future<void> _changed() {
    _sort();
    notifyListeners();
    if (dir == null) return Future.value();
    final text = exportJson();
    // Andika moja baada ya nyingine
    final next = _writing.catchError((_) {}).then((_) => _write(text));
    _writing = next;
    return next;
  }

  // Andika pembeni kwanza ili data isiharibike katikati
  Future<void> _write(String text) async {
    final temp = File('${dir!.path}/data.new.json');
    await temp.writeAsString(text, flush: true);
    if (await _file.exists()) await _file.copy(_previous.path);
    await temp.rename(_file.path);
  }
}

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child})
    : super(notifier: store);

  static Store of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  static Store read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
