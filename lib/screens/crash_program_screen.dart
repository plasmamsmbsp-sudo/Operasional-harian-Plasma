import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/cloud_sync_service.dart';

class CrashKolomDef {
  final String key;
  final String label;
  final bool isNumeric;

  const CrashKolomDef({
    required this.key,
    required this.label,
    this.isNumeric = true,
  });

  CrashKolomDef copyWith({String? label, bool? isNumeric}) => CrashKolomDef(
        key: key,
        label: label ?? this.label,
        isNumeric: isNumeric ?? this.isNumeric,
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'isNumeric': isNumeric,
      };

  factory CrashKolomDef.fromJson(Map<String, dynamic> j) => CrashKolomDef(
        key: (j['key'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        isNumeric: j['isNumeric'] != false,
      );
}

class CrashBlokRecord {
  final String id;
  final String kategori; // 'Tebas Gawangan' | 'Pruning'
  final String blok;
  final double ha;
  final int pokok;
  final double plan; // satuan Ha
  final double hi; // realisasi Hari Ini (Ha)
  final double shi; // realisasi Sampai Hari Ini (Ha)
  final Map<String, String> extraValues;

  const CrashBlokRecord({
    required this.id,
    required this.kategori,
    required this.blok,
    required this.ha,
    required this.pokok,
    required this.plan,
    required this.hi,
    required this.shi,
    this.extraValues = const {},
  });

  double get sisaHa => (plan - shi) < 0 ? 0 : (plan - shi);
  double get persenShi => plan > 0 ? ((shi / plan) * 100) : 0;

  CrashBlokRecord copyWith({
    String? kategori,
    String? blok,
    double? ha,
    int? pokok,
    double? plan,
    double? hi,
    double? shi,
    Map<String, String>? extraValues,
  }) =>
      CrashBlokRecord(
        id: id,
        kategori: kategori ?? this.kategori,
        blok: blok ?? this.blok,
        ha: ha ?? this.ha,
        pokok: pokok ?? this.pokok,
        plan: plan ?? this.plan,
        hi: hi ?? this.hi,
        shi: shi ?? this.shi,
        extraValues: extraValues ?? this.extraValues,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kategori': kategori,
        'blok': blok,
        'ha': ha,
        'pokok': pokok,
        'plan': plan,
        'hi': hi,
        'shi': shi,
        'extraValues': extraValues,
      };

  factory CrashBlokRecord.fromJson(Map<String, dynamic> j) => CrashBlokRecord(
        id: (j['id'] ?? '').toString(),
        kategori: (j['kategori'] ?? 'Tebas Gawangan').toString(),
        blok: (j['blok'] ?? '').toString(),
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        plan: (j['plan'] as num?)?.toDouble() ?? 0,
        hi: (j['hi'] as num?)?.toDouble() ?? 0,
        shi: (j['shi'] as num?)?.toDouble() ?? 0,
        extraValues: (j['extraValues'] is Map)
            ? (j['extraValues'] as Map).map(
                (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
              )
            : const {},
      );
}
// --- AKHIR BAGIAN 1 ---
class CrashProgramScreen extends StatefulWidget {
  final DateTime? initialTanggal;
  final String? initialUnit;

  const CrashProgramScreen({
    super.key,
    this.initialTanggal,
    this.initialUnit,
  });

  @override
  State<CrashProgramScreen> createState() => _CrashProgramScreenState();
}

class _CrashProgramScreenState extends State<CrashProgramScreen> {
  static const String _storageKey = 'kencana_ops_crash_program_v1';
  static const List<String> _kategoriList = [
    'Tebas Gawangan',
    'Pruning',
  ];

  late DateTime _tanggal;
  late String _unit;
  String _activeKategori = 'Tebas Gawangan';
  bool _isLoading = true;
  bool _isSyncing = false;

  List<CrashKolomDef> _kolomTambahan = [];
  List<CrashBlokRecord> _records = [];
  final TextEditingController _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tanggal = widget.initialTanggal ?? DateTime.now();
    _unit = (widget.initialUnit ?? '').trim().isNotEmpty
        ? widget.initialUnit!.trim()
        : 'Plasma BSP';
    _loadData();
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  String _tglKey() => DateFormat('yyyy-MM-dd').format(_tanggal);

  String _fmtHa(double v) => v.toStringAsFixed(2);
  String _fmtPct(double v) => '${v.toStringAsFixed(1)}%';
  String _fmtInt(num v) => NumberFormat('#,##0', 'id_ID').format(v.round());

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      _records = [];
      _catatanController.text = '';

      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        if (map['unit'] is String &&
            (map['unit'] as String).trim().isNotEmpty &&
            widget.initialUnit == null) {
          _unit = (map['unit'] as String).trim();
        }
        if (map['kolomTambahan'] is List) {
          _kolomTambahan = (map['kolomTambahan'] as List)
              .whereType()
              .map((e) => CrashKolomDef.fromJson(Map<String, dynamic>.from(e)))
              .where((k) => k.key.isNotEmpty && k.label.isNotEmpty)
              .toList();
        }
        final byDate = map['byDate'];
        if (byDate is Map && byDate[_tglKey()] is Map) {
          final dayMap = Map<String, dynamic>.from(byDate[_tglKey()] as Map);
          _catatanController.text = (dayMap['catatan'] ?? '').toString();
          if (dayMap['records'] is List) {
            _records = (dayMap['records'] as List)
                .whereType()
                .map((e) =>
                    CrashBlokRecord.fromJson(Map<String, dynamic>.from(e)))
                .toList();
          }
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveData({bool showSnack = false}) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> root = {};
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      root = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    }
    final byDate = (root['byDate'] is Map)
        ? Map<String, dynamic>.from(root['byDate'] as Map)
        : <String, dynamic>{};

    byDate[_tglKey()] = {
      'catatan': _catatanController.text.trim(),
      'records': _records.map((r) => r.toJson()).toList(),
    };

    root['unit'] = _unit;
    root['updatedAt'] = DateTime.now().toIso8601String();
    root['kolomTambahan'] = _kolomTambahan.map((k) => k.toJson()).toList();
    root['byDate'] = byDate;

    await prefs.setString(_storageKey, jsonEncode(root));
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF065F46),
          content: Text('Database Crash Program tersimpan lokal.'),
        ),
      );
    }
  }

  Future<void> _syncCloud() async {
    await _saveData(showSnack: false);
    if (!mounted) return;
    setState(() => _isSyncing = true);
    try {
      await CloudSyncService.pullAndMergeFromCloud();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF065F46),
            content: Text('Sinkronisasi cloud Crash Program berhasil.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.orange,
            content: Text('Tersimpan offline. Sync cloud akan dicoba ulang.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  List<CrashBlokRecord> _recordsByKategori(String kat) =>
      _records.where((r) => r.kategori == kat).toList();

  Map<String, CrashBlokRecord> _rekapPerBlok(String kat) {
    final res = <String, CrashBlokRecord>{};
    for (final r in _recordsByKategori(kat)) {
      final key = r.blok.trim().toUpperCase();
      if (key.isEmpty) continue;
      final existing = res[key];
      if (existing == null) {
        res[key] = r.copyWith(blok: key);
      } else {
        final mergedExtra = <String, String>{...existing.extraValues};
        r.extraValues.forEach((ek, ev) {
          final prevNum = double.tryParse(mergedExtra[ek] ?? '');
          final curNum = double.tryParse(ev);
          if (prevNum != null && curNum != null) {
            final sum = prevNum + curNum;
            mergedExtra[ek] = sum == sum.roundToDouble()
                ? sum.toInt().toString()
                : sum.toStringAsFixed(2);
          } else if (ev.trim().isNotEmpty) {
            mergedExtra[ek] = (mergedExtra[ek] ?? '').isEmpty
                ? ev
                : '${mergedExtra[ek]}, $ev';
          }
        });
        res[key] = existing.copyWith(
          ha: existing.ha + r.ha,
          pokok: existing.pokok + r.pokok,
          plan: existing.plan + r.plan,
          hi: existing.hi + r.hi,
          shi: existing.shi + r.shi,
          extraValues: mergedExtra,
        );
      }
    }
    final sortedKeys = res.keys.toList()..sort();
    return {for (final k in sortedKeys) k: res[k]!};
  }

  Map<String, double> _ringkasanKategori(String kat) {
    final blokMap = _rekapPerBlok(kat);
    double ha = 0, pokok = 0, plan = 0, hi = 0, shi = 0;
    for (final b in blokMap.values) {
      ha += b.ha;
      pokok += b.pokok.toDouble();
      plan += b.plan;
      hi += b.hi;
      shi += b.shi;
    }
    return {
      'ha': ha,
      'pokok': pokok,
      'plan': plan,
      'hi': hi,
      'shi': shi,
      'sisa': (plan - shi) < 0 ? 0 : (plan - shi),
      'persen': plan > 0 ? ((shi / plan) * 100) : 0,
    };
  }
// --- AKHIR BAGIAN 2 ---
    Future<void> _dialogKelolaKolom() async {
    final namaCtrl = TextEditingController();
    bool isNumeric = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) => AlertDialog(
          title: const Text(
            'Kelola Kolom Database',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kolom Utama: Blok, Ha, Pokok, Plan, HI, SHI',
                    style: TextStyle(fontSize: 11.5, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: namaCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nama Kolom Baru',
                            hintText: 'Contoh: Rotasi / Mandor / %Capai',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Tambah Kolom',
                        onPressed: () async {
                          final label = namaCtrl.text.trim();
                          if (label.isEmpty) return;
                          final slug =
                              'col_${DateTime.now().millisecondsSinceEpoch}';
                          setModal(() {
                            _kolomTambahan.add(CrashKolomDef(
                              key: slug,
                              label: label,
                              isNumeric: isNumeric,
                            ));
                          });
                          if (mounted) setState(() {});
                          namaCtrl.clear();
                          await _saveData();
                        },
                        icon: const Icon(Icons.add_circle,
                            color: Color(0xFF064E3B), size: 30),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: isNumeric,
                    onChanged: (v) => setModal(() => isNumeric = v ?? true),
                    title: const Text('Kolom Angka (bisa dijumlahkan)',
                        style: TextStyle(fontSize: 12)),
                  ),
                  const Divider(),
                  if (_kolomTambahan.isEmpty)
                    const Text(
                      'Belum ada kolom tambahan.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    )
                  else
                    ...List.generate(_kolomTambahan.length, (i) {
                      final col = _kolomTambahan[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(col.label,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            col.isNumeric ? 'Tipe: Angka' : 'Tipe: Teks',
                            style: const TextStyle(fontSize: 11)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit,
                                  color: Color(0xFF1D4ED8), size: 20),
                              onPressed: () async {
                                final editCtrl =
                                    TextEditingController(text: col.label);
                                final baru = await showDialog<String>(
                                  context: innerCtx,
                                  builder: (dCtx) => AlertDialog(
                                    title: const Text('Edit Nama Kolom'),
                                    content: TextField(
                                      controller: editCtrl,
                                      autofocus: true,
                                      decoration: const InputDecoration(
                                          border: OutlineInputBorder()),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(dCtx),
                                        child: const Text('Batal'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () => Navigator.pop(
                                            dCtx, editCtrl.text.trim()),
                                        child: const Text('Simpan'),
                                      ),
                                    ],
                                  ),
                                );
                                if (baru != null && baru.isNotEmpty) {
                                  setModal(() {
                                    _kolomTambahan[i] =
                                        col.copyWith(label: baru);
                                  });
                                  if (mounted) setState(() {});
                                  await _saveData();
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 20),
                              onPressed: () async {
                                final kKey = col.key;
                                setModal(() {
                                  _kolomTambahan.removeAt(i);
                                  _records = _records.map((r) {
                                    final nextExtra =
                                        Map<String, String>.from(r.extraValues)
                                          ..remove(kKey);
                                    return r.copyWith(extraValues: nextExtra);
                                  }).toList();
                                });
                                if (mounted) setState(() {});
                                await _saveData();
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bukaFormBlok({CrashBlokRecord? existing}) async {
    String kat = existing?.kategori ?? _activeKategori;
    final blokCtrl = TextEditingController(text: existing?.blok ?? '');
    final haCtrl = TextEditingController(
        text: existing != null ? existing.ha.toString() : '');
    final pokokCtrl = TextEditingController(
        text: existing != null ? existing.pokok.toString() : '');
    final planCtrl = TextEditingController(
        text: existing != null ? existing.plan.toString() : '');
    final hiCtrl = TextEditingController(
        text: existing != null ? existing.hi.toString() : '');
    final shiCtrl = TextEditingController(
        text: existing != null ? existing.shi.toString() : '');

    final extraCtrls = <String, TextEditingController>{
      for (final c in _kolomTambahan)
        c.key: TextEditingController(text: existing?.extraValues[c.key] ?? ''),
    };

    double parseD(String s) =>
        double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int parseI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) => AlertDialog(
          title: Text(
            existing == null
                ? 'Tambah Data Blok Crash Program'
                : 'Edit Data Blok (${existing.blok})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: kat,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Crash Program',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _kategoriList
                        .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModal(() => kat = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: blokCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Blok (Contoh: A01 / B12)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: haCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Luas Blok (Ha)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: pokokCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah Pokok',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: planCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Plan / Target (Ha)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Realisasi HI (Ha)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: shiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Realisasi SHI (Ha)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  ..._kolomTambahan.map((col) {
                    final ctrl = extraCtrls[col.key]!;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextField(
                        controller: ctrl,
                        keyboardType: col.isNumeric
                            ? const TextInputType.numberWithOptions(
                                decimal: true)
                            : TextInputType.text,
                        decoration: InputDecoration(
                          labelText: col.label,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (blokCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final extraMap = <String, String>{
        for (final entry in extraCtrls.entries)
          entry.key: entry.value.text.trim(),
      };
      final record = CrashBlokRecord(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        kategori: kat,
        blok: blokCtrl.text.trim().toUpperCase(),
        ha: parseD(haCtrl.text),
        pokok: parseI(pokokCtrl.text),
        plan: parseD(planCtrl.text),
        hi: parseD(hiCtrl.text),
        shi: parseD(shiCtrl.text),
        extraValues: extraMap,
      );

      setState(() {
        _activeKategori = kat;
        if (existing == null) {
          _records.add(record);
        } else {
          final idx = _records.indexWhere((r) => r.id == existing.id);
          if (idx >= 0) _records[idx] = record;
        }
      });
      await _saveData(showSnack: true);
    }
  }
// --- AKHIR BAGIAN 3 ---
    String _susunLaporanWaElegan() {
    final tglStr = DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(_tanggal);
    final buf = StringBuffer()
      ..writeln('🌿 *CRASH PROGRAM — KENCANA OPS DAILY*')
      ..writeln('━━━━━━━━━━━━━━━━━━━━━━')
      ..writeln('📍 Unit    : *$_unit*')
      ..writeln('📅 Tanggal : *$tglStr*')
      ..writeln('━━━━━━━━━━━━━━━━━━━━━━');

    for (final kat in _kategoriList) {
      final ikon = kat == 'Tebas Gawangan' ? '✂️' : '🌴';
      final blokMap = _rekapPerBlok(kat);
      final ring = _ringkasanKategori(kat);

      buf
        ..writeln()
        ..writeln('$ikon *${kat.toUpperCase()} (SATUAN: HA)*')
        ..writeln('• Plan   : *${_fmtHa(ring['plan']!)} Ha*')
        ..writeln(
            '• HI     : *${_fmtHa(ring['hi']!)} Ha*  |  SHI: *${_fmtHa(ring['shi']!)} Ha*')
        ..writeln(
            '• Sisa   : *${_fmtHa(ring['sisa']!)} Ha*  |  Capaian: *${_fmtPct(ring['persen']!)}*')
        ..writeln(
            '• Blok   : *${blokMap.length} Blok* | Luas: *${_fmtHa(ring['ha']!)} Ha* | Pokok: *${_fmtInt(ring['pokok']!)}*');

      if (blokMap.isEmpty) {
        buf.writeln('  _Belum ada realisasi blok._');
      } else {
        int no = 1;
        blokMap.forEach((kodeBlok, b) {
          final extraParts = <String>[];
          for (final col in _kolomTambahan) {
            final val = (b.extraValues[col.key] ?? '').trim();
            if (val.isNotEmpty) {
              extraParts.add('${col.label}: $val');
            }
          }
          final extraSuffix =
              extraParts.isNotEmpty ? ' | ${extraParts.join(' • ')}' : '';

          buf.writeln(
            '  ${no++}. *Blok $kodeBlok* — HI: *${_fmtHa(b.hi)} Ha* | SHI: *${_fmtHa(b.shi)} Ha* / ${_fmtHa(b.plan)} Ha (*${_fmtPct(b.persenShi)}*) • Sisa ${_fmtHa(b.sisaHa)} Ha • ${_fmtHa(b.ha)} Ha / ${_fmtInt(b.pokok)} pkk$extraSuffix',
          );
        });
      }
      buf.writeln('──────────────────────');
    }

    final catatan = _catatanController.text.trim();
    if (catatan.isNotEmpty) {
      buf.writeln('📝 *Catatan:* $catatan');
    }
    return buf.toString().trim();
  }

  Future<void> _bagikanLaporanWa() async {
    await _saveData(showSnack: false);
    await Share.share(_susunLaporanWaElegan());
  }

  Future<void> _exportExcelCrashProgram() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      await _saveData(showSnack: false);
      final excel = xls.Excel.createExcel();
      final tglFile = DateFormat('yyyyMMdd').format(_tanggal);
      final tglLabel = DateFormat('dd-MM-yyyy').format(_tanggal);

      final rekapSheet = excel['Rekap Harian'];
      excel.setDefaultSheet('Rekap Harian');

      rekapSheet.appendRow([
        xls.TextCellValue('LAPORAN CRASH PROGRAM - KENCANA OPS DAILY'),
      ]);
      rekapSheet.appendRow([
        xls.TextCellValue('Unit: $_unit | Tanggal: $tglLabel'),
      ]);
      rekapSheet.appendRow([]);
      rekapSheet.appendRow([
        xls.TextCellValue('Kategori'),
        xls.TextCellValue('Satuan'),
        xls.TextCellValue('Jumlah Blok'),
        xls.TextCellValue('Luas Blok (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Plan (Ha)'),
        xls.TextCellValue('Realisasi HI (Ha)'),
        xls.TextCellValue('Realisasi SHI (Ha)'),
        xls.TextCellValue('Sisa (Ha)'),
        xls.TextCellValue('Capaian (%)'),
      ]);

      for (final kat in _kategoriList) {
        final ring = _ringkasanKategori(kat);
        final jmlBlok = _rekapPerBlok(kat).length;
        rekapSheet.appendRow([
          xls.TextCellValue(kat),
          xls.TextCellValue('Ha'),
          xls.IntCellValue(jmlBlok),
          xls.DoubleCellValue(double.parse(ring['ha']!.toStringAsFixed(2))),
          xls.IntCellValue(ring['pokok']!.round()),
          xls.DoubleCellValue(double.parse(ring['plan']!.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(ring['hi']!.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(ring['shi']!.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(ring['sisa']!.toStringAsFixed(2))),
          xls.DoubleCellValue(
              double.parse(ring['persen']!.toStringAsFixed(1))),
        ]);
      }

      for (final kat in _kategoriList) {
        final sheetName =
            kat == 'Tebas Gawangan' ? 'Tebas Gawangan' : 'Pruning';
        final sheet = excel[sheetName];
        sheet.appendRow([
          xls.TextCellValue('$kat (Unit: Ha) - $tglLabel'),
        ]);
        sheet.appendRow([
          xls.TextCellValue('No'),
          xls.TextCellValue('Blok'),
          xls.TextCellValue('Ha'),
          xls.TextCellValue('Pokok'),
          xls.TextCellValue('Plan (Ha)'),
          xls.TextCellValue('HI (Ha)'),
          xls.TextCellValue('SHI (Ha)'),
          xls.TextCellValue('Sisa (Ha)'),
          xls.TextCellValue('Capaian (%)'),
          ..._kolomTambahan.map((c) => xls.TextCellValue(c.label)),
        ]);

        final blokMap = _rekapPerBlok(kat);
        int no = 1;
        blokMap.forEach((kodeBlok, b) {
          sheet.appendRow([
            xls.IntCellValue(no++),
            xls.TextCellValue(kodeBlok),
            xls.DoubleCellValue(double.parse(b.ha.toStringAsFixed(2))),
            xls.IntCellValue(b.pokok),
            xls.DoubleCellValue(double.parse(b.plan.toStringAsFixed(2))),
            xls.DoubleCellValue(double.parse(b.hi.toStringAsFixed(2))),
            xls.DoubleCellValue(double.parse(b.shi.toStringAsFixed(2))),
            xls.DoubleCellValue(double.parse(b.sisaHa.toStringAsFixed(2))),
            xls.DoubleCellValue(double.parse(b.persenShi.toStringAsFixed(1))),
            ..._kolomTambahan.map((c) {
              final rawVal = (b.extraValues[c.key] ?? '').trim();
              if (c.isNumeric) {
                final numVal = double.tryParse(rawVal.replaceAll(',', '.'));
                if (numVal != null) {
                  return xls.DoubleCellValue(numVal);
                }
              }
              return xls.TextCellValue(rawVal);
            }),
          ]);
        });
      }

      final bytes = excel.encode();
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final safeUnit =
          _unit.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file = File(
          '${dir.path}/Crash_Program_${safeUnit}_$tglFile.xlsx');
      await file.writeAsBytes(bytes, flush: true);

      await Share.shareXFiles(
        [XFile(file.path)],
        text:
            'Laporan Excel Crash Program ($_unit) - $tglLabel',
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
// --- AKHIR BAGIAN 4 ---
    Future<void> _bukaPosterCrashProgram() async {
    await _saveData(showSnack: false);
    if (!mounted) return;
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final tebas = _ringkasanKategori('Tebas Gawangan');
    final pruning = _ringkasanKategori('Pruning');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.only(top: 60),
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF042F2E), Color(0xFF065F46)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: const Color(0xFFFACC15), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'KENCANA OPS DAILY',
                          style: TextStyle(
                            color: Color(0xFFFACC15),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          tglStr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'POSTER CRASH PROGRAM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Unit: $_unit • Satuan: Ha (HI & SHI)',
                      style: const TextStyle(
                        color: Color(0xFFA7F3D0),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _posterBoxKategori(
                      judul: 'TEBAS GAWANGAN (HA)',
                      data: tebas,
                    ),
                    const SizedBox(height: 10),
                    _posterBoxKategori(
                      judul: 'PRUNING (HA)',
                      data: pruning,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Tutup'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _bagikanLaporanWa();
                      },
                      icon: const Icon(Icons.share, size: 17),
                      label: const Text('Share WA',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _posterBoxKategori({
    required String judul,
    required Map<String, double> data,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFACC15).withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                judul,
                style: const TextStyle(
                  color: Color(0xFFFACC15),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                _fmtPct(data['persen'] ?? 0),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Plan: ${_fmtHa(data['plan'] ?? 0)} Ha • HI: ${_fmtHa(data['hi'] ?? 0)} Ha • SHI: ${_fmtHa(data['shi'] ?? 0)} Ha',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Sisa: ${_fmtHa(data['sisa'] ?? 0)} Ha • Luas: ${_fmtHa(data['ha'] ?? 0)} Ha • Pokok: ${_fmtInt(data['pokok'] ?? 0)}',
            style: const TextStyle(
              color: Color(0xFFA7F3D0),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
// --- AKHIR BAGIAN 5 ---
   @override
  Widget build(BuildContext context) {
    final tglLabel = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final blokMap = _rekapPerBlok(_activeKategori);
    final ring = _ringkasanKategori(_activeKategori);
    final tebasRing = _ringkasanKategori('Tebas Gawangan');
    final pruningRing = _ringkasanKategori('Pruning');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF042F2E),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CRASH PROGRAM',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            Text(
              'Tebas Gawangan & Pruning (Ha) • HI & SHI',
              style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Kelola Kolom (Tambah / Edit / Hapus)',
            onPressed: _dialogKelolaKolom,
            icon: const Icon(Icons.view_column_outlined),
          ),
          IconButton(
            tooltip: 'Sync Cloud',
            onPressed: _isSyncing ? null : _syncCloud,
            icon: const Icon(Icons.cloud_sync),
          ),
          IconButton(
            tooltip: 'Poster Crash Program',
            onPressed: _bukaPosterCrashProgram,
            icon: const Icon(Icons.image_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF065F46),
        foregroundColor: Colors.white,
        onPressed: () => _bukaFormBlok(),
        icon: const Icon(Icons.add),
        label: const Text('Input Blok',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF064E3B)),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              children: [
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  await _saveData();
                                  if (!mounted) return;
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _tanggal,
                                    firstDate: DateTime(2023, 1, 1),
                                    lastDate: DateTime(2035, 12, 31),
                                  );
                                  if (picked != null) {
                                    setState(() => _tanggal = picked);
                                    await _loadData();
                                  }
                                },
                                icon: const Icon(Icons.calendar_today,
                                    size: 16),
                                label: Text('Tgl: $tglLabel'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                initialValue: _unit,
                                decoration: const InputDecoration(
                                  labelText: 'Unit / Afdeling',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (v) => _unit = v.trim(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: _kategoriList.map((kat) {
                            final aktif = _activeKategori == kat;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: kat == _kategoriList.first ? 4 : 0,
                                  left: kat == _kategoriList.last ? 4 : 0,
                                ),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: aktif
                                        ? const Color(0xFF065F46)
                                        : Colors.white,
                                    foregroundColor: aktif
                                        ? Colors.white
                                        : const Color(0xFF065F46),
                                    side: const BorderSide(
                                        color: Color(0xFF065F46)),
                                  ),
                                  onPressed: () =>
                                      setState(() => _activeKategori = kat),
                                  child: Text(
                                    kat,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF064E3B),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$_activeKategori (Satuan: Ha)',
                            style: const TextStyle(
                              color: Color(0xFFFACC15),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Capaian: ${_fmtPct(ring['persen'] ?? 0)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Plan: ${_fmtHa(ring['plan'] ?? 0)} Ha | HI: ${_fmtHa(ring['hi'] ?? 0)} Ha | SHI: ${_fmtHa(ring['shi'] ?? 0)} Ha | Sisa: ${_fmtHa(ring['sisa'] ?? 0)} Ha',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Database: ${blokMap.length} Blok • Luas ${_fmtHa(ring['ha'] ?? 0)} Ha • Pokok ${_fmtInt(ring['pokok'] ?? 0)}',
                        style: const TextStyle(
                          color: Color(0xFFA7F3D0),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (blokMap.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      'Belum ada data blok untuk $_activeKategori. Tekan tombol "Input Blok" untuk menambah.',
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 12.5),
                    ),
                  )
                else
                  ...blokMap.entries.map((entry) {
                    final b = entry.value;
                    final rawItems = _recordsByKategori(_activeKategori)
                        .where((r) => r.blok.trim().toUpperCase() == entry.key)
                        .toList();
                    final targetEdit =
                        rawItems.isNotEmpty ? rawItems.last : b;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Blok ${entry.key} (${_fmtPct(b.persenShi)})',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Edit Blok',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.edit_outlined,
                                          color: Color(0xFF1D4ED8), size: 20),
                                      onPressed: () =>
                                          _bukaFormBlok(existing: targetEdit),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus Blok',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.red, size: 20),
                                      onPressed: () async {
                                        setState(() {
                                          _records.removeWhere((r) =>
                                              r.kategori == _activeKategori &&
                                              r.blok.trim().toUpperCase() ==
                                                  entry.key);
                                        });
                                        await _saveData(showSnack: true);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              'Ha: ${_fmtHa(b.ha)} | Pokok: ${_fmtInt(b.pokok)} | Plan: ${_fmtHa(b.plan)} Ha',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black87),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'HI: ${_fmtHa(b.hi)} Ha | SHI: ${_fmtHa(b.shi)} Ha | Sisa: ${_fmtHa(b.sisaHa)} Ha',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF065F46),
                              ),
                            ),
                            ..._kolomTambahan.map((col) {
                              final v = (b.extraValues[col.key] ?? '').trim();
                              if (v.isEmpty) return const SizedBox.shrink();
                              return Text(
                                '${col.label}: $v',
                                style: const TextStyle(
                                    fontSize: 11.5, color: Colors.black54),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 8),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'REKAP HARIAN CRASH PROGRAM (HI & SHI)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        const Divider(height: 14),
                        Text(
                          'Tebas Gawangan (Ha): HI ${_fmtHa(tebasRing['hi'] ?? 0)} | SHI ${_fmtHa(tebasRing['shi'] ?? 0)} / ${_fmtHa(tebasRing['plan'] ?? 0)} (${_fmtPct(tebasRing['persen'] ?? 0)})',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pruning (Ha): HI ${_fmtHa(pruningRing['hi'] ?? 0)} | SHI ${_fmtHa(pruningRing['shi'] ?? 0)} / ${_fmtHa(pruningRing['plan'] ?? 0)} (${_fmtPct(pruningRing['persen'] ?? 0)})',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _catatanController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Lapangan Crash Program',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveData(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF064E3B),
                          side: const BorderSide(color: Color(0xFF064E3B)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isExporting ? null : _exportExcelCrashProgram,
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: Text(
                          _isExporting ? 'Ekspor...' : 'Excel (.xlsx)',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF064E3B),
                          side: const BorderSide(color: Color(0xFF064E3B)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _bukaPosterCrashProgram,
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: const Text(
                          'Poster',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _bagikanLaporanWa,
                        icon: const Icon(Icons.send, size: 17),
                        label: const Text(
                          'Share WA',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
// --- AKHIR BAGIAN 6 ---
