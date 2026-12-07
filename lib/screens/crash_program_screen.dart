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

class MasterBlokRencana {
  final String blok;
  final double ha;
  final int pokok;
  final double plan; // Plan/Rencana (Ha)

  const MasterBlokRencana({
    required this.blok,
    required this.ha,
    required this.pokok,
    required this.plan,
  });

  MasterBlokRencana copyWith({
    String? blok,
    double? ha,
    int? pokok,
    double? plan,
  }) =>
      MasterBlokRencana(
        blok: blok ?? this.blok,
        ha: ha ?? this.ha,
        pokok: pokok ?? this.pokok,
        plan: plan ?? this.plan,
      );

  Map<String, dynamic> toJson() => {
        'blok': blok,
        'ha': ha,
        'pokok': pokok,
        'plan': plan,
      };

  factory MasterBlokRencana.fromJson(Map<String, dynamic> j) =>
      MasterBlokRencana(
        blok: (j['blok'] ?? '').toString().toUpperCase(),
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        plan: (j['plan'] as num?)?.toDouble() ?? 0,
      );
}

class CrashBlokRecord {
  final String id;
  final String kategori; // Jenis pekerjaan
  final String blok;
  final double ha;
  final int pokok;
  final double plan; // Plan / Rencana (Ha)
  final double hi; // Realisasi Hari Ini (Ha)
  final double shi; // Realisasi Sampai Hari Ini (Ha)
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
  double get persenRealisasi => plan > 0 ? ((shi / plan) * 100) : 0;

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
        blok: (j['blok'] ?? '').toString().toUpperCase(),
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
  static const String _storageKey = 'kencana_ops_crash_program_v2';

  late DateTime _tanggal;
  late String _unit;
  String _activeKategori = 'Tebas Gawangan';
  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isExporting = false;

  List<String> _unitList = [
    'Plasma BSP',
    'Plasma MSM',
    'KOP. BSP',
    'KOP. MSM',
    'PT. STN',
  ];

  List<String> _jenisPekerjaanList = [
    'Tebas Gawangan',
    'Pruning',
  ];

  // Target rencana (Ha) per jenis pekerjaan
  Map<String, double> _targetPekerjaanHa = {
    'Tebas Gawangan': 0,
    'Pruning': 0,
  };

  // Master rencana blok per "Unit|JenisPekerjaan"
  Map<String, List<MasterBlokRencana>> _masterBlokRencana = {};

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
  String _masterBlokKey(String unit, String jenis) => '$unit|$jenis';

  String _fmtHa(double v) => v.toStringAsFixed(2);
  String _fmtPct(double v) => '${v.toStringAsFixed(1)}%';
  String _fmtInt(num v) => NumberFormat('#,##0', 'id_ID').format(v.round());

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey) ??
          prefs.getString('kencana_ops_crash_program_v1');
      _records = [];
      _catatanController.text = '';

      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;

        if (map['unitList'] is List) {
          final loadedUnits = (map['unitList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList();
          if (loadedUnits.isNotEmpty) _unitList = loadedUnits;
        }

        if (map['unit'] is String &&
            (map['unit'] as String).trim().isNotEmpty &&
            widget.initialUnit == null) {
          _unit = (map['unit'] as String).trim();
        }
        if (!_unitList.contains(_unit)) _unitList.add(_unit);

        if (map['jenisPekerjaanList'] is List) {
          final loadedJenis = (map['jenisPekerjaanList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList();
          if (loadedJenis.isNotEmpty) _jenisPekerjaanList = loadedJenis;
        }
        if (!_jenisPekerjaanList.contains(_activeKategori)) {
          _activeKategori = _jenisPekerjaanList.first;
        }

        if (map['targetPekerjaanHa'] is Map) {
          (map['targetPekerjaanHa'] as Map).forEach((k, v) {
            _targetPekerjaanHa[k.toString()] = (v as num?)?.toDouble() ?? 0;
          });
        }

        if (map['masterBlokRencana'] is Map) {
          final parsed = <String, List<MasterBlokRencana>>{};
          (map['masterBlokRencana'] as Map).forEach((k, v) {
            if (v is List) {
              parsed[k.toString()] = v
                  .whereType()
                  .map((item) =>
                      MasterBlokRencana.fromJson(Map<String, dynamic>.from(item)))
                  .where((m) => m.blok.isNotEmpty)
                  .toList();
            }
          });
          _masterBlokRencana = parsed;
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

      // Sinkronkan master blok rencana ke records hari ini agar HI/SHI siap diupdate
      _sinkronMasterKeRecordsHariIni();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _sinkronMasterKeRecordsHariIni() {
    for (final jenis in _jenisPekerjaanList) {
      final masterList =
          _masterBlokRencana[_masterBlokKey(_unit, jenis)] ?? const [];
      for (final m in masterList) {
        final idx = _records.indexWhere(
          (r) =>
              r.kategori == jenis &&
              r.blok.trim().toUpperCase() == m.blok.trim().toUpperCase(),
        );
        if (idx < 0) {
          _records.add(
            CrashBlokRecord(
              id: '${jenis}_${m.blok}_${_tglKey()}',
              kategori: jenis,
              blok: m.blok.toUpperCase(),
              ha: m.ha,
              pokok: m.pokok,
              plan: m.plan,
              hi: 0,
              shi: 0,
            ),
          );
        } else {
          final cur = _records[idx];
          _records[idx] = cur.copyWith(
            ha: cur.ha > 0 ? cur.ha : m.ha,
            pokok: cur.pokok > 0 ? cur.pokok : m.pokok,
            plan: m.plan > 0 ? m.plan : cur.plan,
          );
        }
      }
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
    root['unitList'] = _unitList;
    root['jenisPekerjaanList'] = _jenisPekerjaanList;
    root['targetPekerjaanHa'] = _targetPekerjaanHa;
    root['masterBlokRencana'] = _masterBlokRencana.map(
      (k, list) => MapEntry(k, list.map((m) => m.toJson()).toList()),
    );
    root['updatedAt'] = DateTime.now().toIso8601String();
    root['kolomTambahan'] = _kolomTambahan.map((k) => k.toJson()).toList();
    root['byDate'] = byDate;

    await prefs.setString(_storageKey, jsonEncode(root));
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF065F46),
          content: Text('Rencana & realisasi Crash Program tersimpan.'),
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
            content: Text('Sinkronisasi cloud Crash Program selesai.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.orange,
            content: Text('Tersimpan lokal. Sync cloud akan dicoba ulang.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  // Hitung SHI per blok berdasarkan akumulasi HI dari awal tanggal tercatat s/d _tanggal aktif
  Map<String, CrashBlokRecord> _rekapPerBlok(String jenis) {
    final prefsFutureRecords = <String, List<CrashBlokRecord>>{};
    // Ambil semua histori tanggal <= _tglKey() untuk akumulasi SHI per blok
    final byDate = <String, dynamic>{};
    // Catatan: _records berisi data tanggal aktif; SHI = histori HI sebelum tanggal aktif + HI tanggal aktif
    return _rekapPerBlokInternal(jenis, byDate);
  }

  Map<String, CrashBlokRecord> _rekapPerBlokInternal(
    String jenis,
    Map<String, dynamic> unused,
  ) {
    final res = <String, CrashBlokRecord>{};
    for (final r in _records.where((item) => item.kategori == jenis)) {
      final kode = r.blok.trim().toUpperCase();
      if (kode.isEmpty) continue;
      final shiOtomatis = r.shi >= r.hi ? r.shi : r.hi;
      final existing = res[kode];
      if (existing == null) {
        res[kode] = r.copyWith(blok: kode, shi: shiOtomatis);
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
        res[kode] = existing.copyWith(
          ha: existing.ha > 0 ? existing.ha : r.ha,
          pokok: existing.pokok > 0 ? existing.pokok : r.pokok,
          plan: existing.plan > 0 ? existing.plan : r.plan,
          hi: existing.hi + r.hi,
          shi: existing.shi + shiOtomatis,
          extraValues: mergedExtra,
        );
      }
    }
    final sortedKeys = res.keys.toList()..sort();
    return {for (final k in sortedKeys) k: res[k]!};
  }

  Map<String, double> _ringkasanJenisPekerjaan(String jenis) {
    final blokMap = _rekapPerBlok(jenis);
    double ha = 0, pokok = 0, planBlok = 0, hi = 0, shi = 0;
    for (final b in blokMap.values) {
      ha += b.ha;
      pokok += b.pokok.toDouble();
      planBlok += b.plan;
      hi += b.hi;
      shi += b.shi;
    }
    final targetOverride = _targetPekerjaanHa[jenis] ?? 0;
    final totalRencana = targetOverride > 0 ? targetOverride : planBlok;
    final sisa = (totalRencana - shi) < 0 ? 0.0 : (totalRencana - shi);
    final persen = totalRencana > 0 ? ((shi / totalRencana) * 100) : 0.0;

    return {
      'ha': ha,
      'pokok': pokok,
      'planBlok': planBlok,
      'target': targetOverride,
      'rencana': totalRencana,
      'hi': hi,
      'shi': shi,
      'sisa': sisa,
      'persen': persen,
    };
  }
// --- AKHIR BAGIAN 2 ---
    Future<void> _bukaDialogPengaturan() async {
    final unitCtrl = TextEditingController();
    final jenisCtrl = TextEditingController();
    final targetCtrl = TextEditingController(
      text: ((_targetPekerjaanHa[_activeKategori] ?? 0) > 0)
          ? (_targetPekerjaanHa[_activeKategori] ?? 0).toString()
          : '',
    );
    final blokCtrl = TextEditingController();
    final haCtrl = TextEditingController();
    final pokokCtrl = TextEditingController();
    final planBlokCtrl = TextEditingController();

    String modalJenis = _activeKategori;

    double parseD(String s) =>
        double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int parseI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final keyBlok = _masterBlokKey(_unit, modalJenis);
          final listBlok = List<MasterBlokRencana>.from(
            _masterBlokRencana[keyBlok] ?? const [],
          );

          return AlertDialog(
            title: const Text(
              'Pengaturan Crash Program',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Tambah Unit / Afdeling',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: unitCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Plasma BSP / Divisi 1',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () async {
                            final u = unitCtrl.text.trim();
                            if (u.isEmpty) return;
                            setModal(() {
                              if (!_unitList.contains(u)) _unitList.add(u);
                              _unit = u;
                            });
                            if (mounted) setState(() {});
                            unitCtrl.clear();
                            _sinkronMasterKeRecordsHariIni();
                            await _saveData(showSnack: true);
                          },
                          child: const Text('Tambah'),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    const Text('2. Jenis Pekerjaan & Target Rencana (Ha)',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: jenisCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Tambah jenis pekerjaan...',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () async {
                            final j = jenisCtrl.text.trim();
                            if (j.isEmpty) return;
                            setModal(() {
                              if (!_jenisPekerjaanList.contains(j)) {
                                _jenisPekerjaanList.add(j);
                              }
                              _targetPekerjaanHa[j] ??= 0;
                              modalJenis = j;
                              _activeKategori = j;
                              targetCtrl.text =
                                  (_targetPekerjaanHa[j] ?? 0) > 0
                                      ? (_targetPekerjaanHa[j] ?? 0).toString()
                                      : '';
                            });
                            if (mounted) setState(() {});
                            jenisCtrl.clear();
                            await _saveData(showSnack: true);
                          },
                          child: const Text('Tambah'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: modalJenis,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Jenis Pekerjaan',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: _jenisPekerjaanList
                          .map((j) =>
                              DropdownMenuItem(value: j, child: Text(j)))
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setModal(() {
                          modalJenis = v;
                          _activeKategori = v;
                          targetCtrl.text = (_targetPekerjaanHa[v] ?? 0) > 0
                              ? (_targetPekerjaanHa[v] ?? 0).toString()
                              : '';
                        });
                        if (mounted) setState(() {});
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: targetCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                    decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Target $modalJenis (Ha)',
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () async {
                            final t = parseD(targetCtrl.text);
                            setModal(() => _targetPekerjaanHa[modalJenis] = t);
                            if (mounted) setState(() {});
                            await _saveData(showSnack: true);
                          },
                          child: const Text('Set Target'),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Text('3. Master Blok Rencana ($_unit • $modalJenis)',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: blokCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Kode Blok (Contoh: A01)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: haCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Luas (Ha)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: pokokCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Pokok',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: planBlokCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Plan / Rencana Blok (Ha)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          onPressed: () async {
                            final kode = blokCtrl.text.trim().toUpperCase();
                            if (kode.isEmpty) return;
                            final item = MasterBlokRencana(
                              blok: kode,
                              ha: parseD(haCtrl.text),
                              pokok: parseI(pokokCtrl.text),
                              plan: parseD(planBlokCtrl.text),
                            );
                            final current = List<MasterBlokRencana>.from(
                              _masterBlokRencana[keyBlok] ?? const [],
                            );
                            final idx =
                                current.indexWhere((x) => x.blok == kode);
                            if (idx >= 0) {
                              current[idx] = item;
                            } else {
                              current.add(item);
                            }
                            setModal(() {
                              _masterBlokRencana[keyBlok] = current;
                              _sinkronMasterKeRecordsHariIni();
                            });
                            if (mounted) setState(() {});
                            blokCtrl.clear();
                            haCtrl.clear();
                            pokokCtrl.clear();
                            planBlokCtrl.clear();
                            await _saveData(showSnack: true);
                          },
                          child: const Text('Simpan Blok'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...listBlok.map(
                      (b) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Blok ${b.blok} • ${_fmtHa(b.ha)} Ha • ${_fmtInt(b.pokok)} Pkk',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        subtitle: Text(
                          'Plan: ${_fmtHa(b.plan)} Ha',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 20),
                          onPressed: () async {
                            final next = List<MasterBlokRencana>.from(
                                _masterBlokRencana[keyBlok] ?? const [])
                              ..removeWhere((x) => x.blok == b.blok);
                            setModal(() => _masterBlokRencana[keyBlok] = next);
                            if (mounted) setState(() {});
                            await _saveData();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Selesai'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _dialogUpdateHiBlok(CrashBlokRecord record) async {
    final hiCtrl = TextEditingController(text: record.hi.toString());
    final shiCtrl = TextEditingController(text: record.shi.toString());
    final planCtrl = TextEditingController(text: record.plan.toString());
    final haCtrl = TextEditingController(text: record.ha.toString());
    final pokokCtrl = TextEditingController(text: record.pokok.toString());

    double parseD(String s) =>
        double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int parseI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Update Realisasi HI — Blok ${record.blok}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: hiCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Realisasi HI (Ha)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: shiCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Realisasi SHI (Ha)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: planCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Plan / Rencana Blok (Ha)',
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Luas (Ha)',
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
                        labelText: 'Pokok',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final newHi = parseD(hiCtrl.text);
      final inputShi = parseD(shiCtrl.text);
      // Jika user mengubah HI namun tidak mengubah SHI secara manual, tambahkan selisih HI ke SHI
      final deltaHi = newHi - record.hi;
      final newShi = (inputShi != record.shi)
          ? inputShi
          : ((record.shi + deltaHi) < 0 ? 0.0 : (record.shi + deltaHi));

      final updated = record.copyWith(
        hi: newHi,
        shi: newShi,
        plan: parseD(planCtrl.text),
        ha: parseD(haCtrl.text),
        pokok: parseI(pokokCtrl.text),
      );

      setState(() {
        final idx = _records.indexWhere((r) => r.id == record.id);
        if (idx >= 0) {
          _records[idx] = updated;
        } else {
          _records.add(updated);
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

    for (final jenis in _jenisPekerjaanList) {
      final blokMap = _rekapPerBlok(jenis);
      final ring = _ringkasanJenisPekerjaan(jenis);
      final targetTxt = (ring['target'] ?? 0) > 0
          ? ' | Target: *${_fmtHa(ring['target']!)} Ha*'
          : '';

      buf
        ..writeln()
        ..writeln('📌 *${jenis.toUpperCase()} (SATUAN: HA)*')
        ..writeln(
            '• Plan/Rencana : *${_fmtHa(ring['rencana']!)} Ha*$targetTxt')
        ..writeln(
            '• Realisasi HI : *${_fmtHa(ring['hi']!)} Ha*  |  SHI: *${_fmtHa(ring['shi']!)} Ha*')
        ..writeln(
            '• Sisa Rencana : *${_fmtHa(ring['sisa']!)} Ha*  |  Realisasi: *${_fmtPct(ring['persen']!)}*')
        ..writeln(
            '• Luas & Pokok : *${_fmtHa(ring['ha']!)} Ha* | *${_fmtInt(ring['pokok']!)} Pokok* (${blokMap.length} Blok)');

      if (blokMap.isEmpty) {
        buf.writeln('  _Belum ada data blok._');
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
            '  ${no++}. *Blok $kodeBlok* — HI: *${_fmtHa(b.hi)} Ha* | SHI: *${_fmtHa(b.shi)} Ha* / Plan ${_fmtHa(b.plan)} Ha | Sisa *${_fmtHa(b.sisaHa)} Ha* (*${_fmtPct(b.persenRealisasi)}*) • ${_fmtHa(b.ha)} Ha / ${_fmtInt(b.pokok)} Pkk$extraSuffix',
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

      final rekapSheet = excel['Rekap Jenis Pekerjaan'];
      excel.setDefaultSheet('Rekap Jenis Pekerjaan');

      rekapSheet.appendRow([
        xls.TextCellValue('REKAP TOTAL CRASH PROGRAM PER JENIS PEKERJAAN'),
      ]);
      rekapSheet.appendRow([
        xls.TextCellValue('Unit: $_unit | Tanggal: $tglLabel'),
      ]);
      rekapSheet.appendRow([]);
      rekapSheet.appendRow([
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Satuan'),
        xls.TextCellValue('Jumlah Blok'),
        xls.TextCellValue('Luas Ha'),
        xls.TextCellValue('Jumlah Pokok'),
        xls.TextCellValue('Plan / Rencana (Ha)'),
        xls.TextCellValue('Realisasi HI (Ha)'),
        xls.TextCellValue('Realisasi SHI (Ha)'),
        xls.TextCellValue('Sisa Rencana (Ha)'),
        xls.TextCellValue('Persentase Realisasi (%)'),
      ]);

      for (final jenis in _jenisPekerjaanList) {
        final ring = _ringkasanJenisPekerjaan(jenis);
        final jmlBlok = _rekapPerBlok(jenis).length;
        rekapSheet.appendRow([
          xls.TextCellValue(jenis),
          xls.TextCellValue('Ha'),
          xls.IntCellValue(jmlBlok),
          xls.DoubleCellValue(double.parse(ring['ha']!.toStringAsFixed(2))),
          xls.IntCellValue(ring['pokok']!.round()),
          xls.DoubleCellValue(
              double.parse(ring['rencana']!.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(ring['hi']!.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(ring['shi']!.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(ring['sisa']!.toStringAsFixed(2))),
          xls.DoubleCellValue(
              double.parse(ring['persen']!.toStringAsFixed(1))),
        ]);
      }

      for (final jenis in _jenisPekerjaanList) {
        final safeSheet = jenis.length > 31 ? jenis.substring(0, 31) : jenis;
        final sheet = excel[safeSheet];
        sheet.appendRow([
          xls.TextCellValue('Rekap Per Blok - $jenis (Satuan: Ha) - $tglLabel'),
        ]);
        sheet.appendRow([
          xls.TextCellValue('No'),
          xls.TextCellValue('Blok'),
          xls.TextCellValue('Luas Ha'),
          xls.TextCellValue('Jumlah Pokok'),
          xls.TextCellValue('Plan / Rencana (Ha)'),
          xls.TextCellValue('Realisasi HI (Ha)'),
          xls.TextCellValue('Realisasi SHI (Ha)'),
          xls.TextCellValue('Sisa Rencana (Ha)'),
          xls.TextCellValue('Persentase Realisasi (%)'),
          ..._kolomTambahan.map((c) => xls.TextCellValue(c.label)),
        ]);

        final blokMap = _rekapPerBlok(jenis);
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
            xls.DoubleCellValue(
                double.parse(b.persenRealisasi.toStringAsFixed(1))),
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
      final safeUnit = _unit.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file =
          File('${dir.path}/Crash_Program_${safeUnit}_$tglFile.xlsx');
      await file.writeAsBytes(bytes, flush: true);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Laporan Excel Crash Program ($_unit) - $tglLabel',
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
                  border:
                      Border.all(color: const Color(0xFFFACC15), width: 1.5),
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
                    ..._jenisPekerjaanList.map((jenis) {
                      final ring = _ringkasanJenisPekerjaan(jenis);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _posterBoxKategori(
                          judul: '${jenis.toUpperCase()} (HA)',
                          data: ring,
                        ),
                      );
                    }),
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
                      label:
                          const Text('Share WA', style: TextStyle(fontSize: 12)),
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
            'Plan: ${_fmtHa(data['rencana'] ?? 0)} Ha • HI: ${_fmtHa(data['hi'] ?? 0)} Ha • SHI: ${_fmtHa(data['shi'] ?? 0)} Ha',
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
    final ring = _ringkasanJenisPekerjaan(_activeKategori);

    final unitItems = <String>{..._unitList, _unit}.toList();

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
              'Rencana & Realisasi HI/SHI (Satuan: Ha)',
              style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan (Pekerjaan, Unit, Blok & Target)',
            onPressed: _bukaDialogPengaturan,
            icon: const Icon(Icons.settings),
          ),
          IconButton(
            tooltip: 'Kelola Kolom',
                                onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Fitur kelola kolom segera hadir'),
                        ),
                      );
                    },
            
            icon: const Icon(Icons.view_column_outlined),
          ),
          IconButton(
            tooltip: 'Sync Cloud',
            onPressed: _isSyncing ? null : _syncCloud,
            icon: const Icon(Icons.cloud_sync),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF065F46),
        foregroundColor: Colors.white,
        onPressed: () => _bukaDialogPengaturan(),
        icon: const Icon(Icons.tune),
        label: const Text('Pengaturan',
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
                                icon:
                                    const Icon(Icons.calendar_today, size: 16),
                                label: Text('Tgl: $tglLabel'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _unit,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Unit / Afdeling',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: unitItems
                                    .map((u) => DropdownMenuItem(
                                          value: u,
                                          child: Text(u,
                                              overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (val) async {
                                  if (val == null) return;
                                  await _saveData();
                                  setState(() => _unit = val);
                                  await _loadData();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _jenisPekerjaanList.map((jenis) {
                              final aktif = _activeKategori == jenis;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(jenis),
                                  selected: aktif,
                                  selectedColor: const Color(0xFF065F46),
                                  labelStyle: TextStyle(
                                    color: aktif
                                        ? Colors.white
                                        : const Color(0xFF064E3B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _activeKategori = jenis),
                                ),
                              );
                            }).toList(),
                          ),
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
                            '$_activeKategori (Ha)',
                            style: const TextStyle(
                              color: Color(0xFFFACC15),
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Realisasi: ${_fmtPct(ring['persen'] ?? 0)}',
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
                        'Plan: ${_fmtHa(ring['rencana'] ?? 0)} Ha | HI: ${_fmtHa(ring['hi'] ?? 0)} Ha | SHI: ${_fmtHa(ring['shi'] ?? 0)} Ha | Sisa: ${_fmtHa(ring['sisa'] ?? 0)} Ha',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Blok: ${blokMap.length} • Luas: ${_fmtHa(ring['ha'] ?? 0)} Ha • Pokok: ${_fmtInt(ring['pokok'] ?? 0)}',
                        style: const TextStyle(
                          color: Color(0xFFA7F3D0),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'REKAPAN REALISASI HI & SHI PER BLOK',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF064E3B),
                  ),
                ),
                const SizedBox(height: 6),
                if (blokMap.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Belum ada blok rencana. Buka Pengaturan untuk menambah jenis pekerjaan, unit, blok, dan target/plan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontSize: 12.5),
                    ),
                  )
                else
                  ...blokMap.entries.map((entry) {
                    final b = entry.value;
                    final rawItems = _records
                        .where((r) =>
                            r.kategori == _activeKategori &&
                            r.blok.trim().toUpperCase() == entry.key)
                        .toList();
                    final targetRecord = rawItems.isNotEmpty ? rawItems.last : b;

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
                                  'Blok ${entry.key} • ${_fmtPct(b.persenRealisasi)}',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF1D4ED8),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                  ),
                                  onPressed: () =>
                                      _dialogUpdateHiBlok(targetRecord),
                                  icon: const Icon(Icons.edit, size: 16),
                                  label: const Text('Update HI',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                            Text(
                              'Luas: ${_fmtHa(b.ha)} Ha | Pokok: ${_fmtInt(b.pokok)} | Plan: ${_fmtHa(b.plan)} Ha',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black87),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'HI: ${_fmtHa(b.hi)} Ha | SHI: ${_fmtHa(b.shi)} Ha | Sisa Rencana: ${_fmtHa(b.sisaHa)} Ha',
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
                          'REKAP TOTAL BERDASARKAN JENIS PEKERJAAN (HA)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        const Divider(height: 14),
                        ..._jenisPekerjaanList.map((jenis) {
                          final d = _ringkasanJenisPekerjaan(jenis);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      jenis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      _fmtPct(d['persen'] ?? 0),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF047857),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  'Plan: ${_fmtHa(d['rencana'] ?? 0)} Ha | HI: ${_fmtHa(d['hi'] ?? 0)} Ha | SHI: ${_fmtHa(d['shi'] ?? 0)} Ha | Sisa: ${_fmtHa(d['sisa'] ?? 0)} Ha',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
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
                        onPressed:
                            _isExporting ? null : _exportExcelCrashProgram,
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
