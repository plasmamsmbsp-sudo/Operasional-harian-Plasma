import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MaterialKolomDef {
  final String key;
  final String label;
  final bool isNumeric;
  final bool enabled;

  const MaterialKolomDef({
    required this.key,
    required this.label,
    this.isNumeric = true,
    this.enabled = true,
  });

  MaterialKolomDef copyWith({
    String? label,
    bool? isNumeric,
    bool? enabled,
  }) =>
      MaterialKolomDef(
        key: key,
        label: label ?? this.label,
        isNumeric: isNumeric ?? this.isNumeric,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'label': label,
        'isNumeric': isNumeric,
        'enabled': enabled,
      };

  factory MaterialKolomDef.fromJson(Map<String, dynamic> j) =>
      MaterialKolomDef(
        key: (j['key'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        isNumeric: j['isNumeric'] != false,
        enabled: j['enabled'] != false,
      );
}

class MaterialBlokItem {
  final String id;
  final String pekerjaan;
  final String blok;
  final double ha;
  final int pokok;
  final double rencanaBlok;
  final String satuanKerja;
  final String namaMaterial;
  final String satuanMaterial;
  final double dosis;
  final double kebutuhanMaterial;
  final double realisasiKerja;
  final double materialTerpakai;
  final Map<String, String> extraValues;

  const MaterialBlokItem({
    required this.id,
    required this.pekerjaan,
    required this.blok,
    required this.ha,
    required this.pokok,
    required this.rencanaBlok,
    required this.satuanKerja,
    required this.namaMaterial,
    required this.satuanMaterial,
    required this.dosis,
    required this.kebutuhanMaterial,
    required this.realisasiKerja,
    required this.materialTerpakai,
    this.extraValues = const {},
  });

  double get kebutuhanEfektif =>
      kebutuhanMaterial > 0 ? kebutuhanMaterial : (rencanaBlok * dosis);

  double get sisaRencanaKerja =>
      (rencanaBlok - realisasiKerja) < 0 ? 0 : (rencanaBlok - realisasiKerja);

  double get sisaMaterial =>
      (kebutuhanEfektif - materialTerpakai) < 0
          ? 0
          : (kebutuhanEfektif - materialTerpakai);

  double get persenKerja =>
      rencanaBlok > 0 ? ((realisasiKerja / rencanaBlok) * 100) : 0;

  MaterialBlokItem copyWith({
    String? pekerjaan,
    String? blok,
    double? ha,
    int? pokok,
    double? rencanaBlok,
    String? satuanKerja,
    String? namaMaterial,
    String? satuanMaterial,
    double? dosis,
    double? kebutuhanMaterial,
    double? realisasiKerja,
    double? materialTerpakai,
    Map<String, String>? extraValues,
  }) =>
      MaterialBlokItem(
        id: id,
        pekerjaan: pekerjaan ?? this.pekerjaan,
        blok: blok ?? this.blok,
        ha: ha ?? this.ha,
        pokok: pokok ?? this.pokok,
        rencanaBlok: rencanaBlok ?? this.rencanaBlok,
        satuanKerja: satuanKerja ?? this.satuanKerja,
        namaMaterial: namaMaterial ?? this.namaMaterial,
        satuanMaterial: satuanMaterial ?? this.satuanMaterial,
        dosis: dosis ?? this.dosis,
        kebutuhanMaterial: kebutuhanMaterial ?? this.kebutuhanMaterial,
        realisasiKerja: realisasiKerja ?? this.realisasiKerja,
        materialTerpakai: materialTerpakai ?? this.materialTerpakai,
        extraValues: extraValues ?? this.extraValues,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'pekerjaan': pekerjaan,
        'blok': blok,
        'ha': ha,
        'pokok': pokok,
        'rencanaBlok': rencanaBlok,
        'satuanKerja': satuanKerja,
        'namaMaterial': namaMaterial,
        'satuanMaterial': satuanMaterial,
        'dosis': dosis,
        'kebutuhanMaterial': kebutuhanMaterial,
        'realisasiKerja': realisasiKerja,
        'materialTerpakai': materialTerpakai,
        'extraValues': extraValues,
      };

  factory MaterialBlokItem.fromJson(Map<String, dynamic> j) =>
      MaterialBlokItem(
        id: (j['id'] ?? '').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        blok: (j['blok'] ?? '').toString().toUpperCase(),
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        rencanaBlok: (j['rencanaBlok'] as num?)?.toDouble() ?? 0,
        satuanKerja: (j['satuanKerja'] ?? 'Ha').toString(),
        namaMaterial: (j['namaMaterial'] ?? 'Herbisida').toString(),
        satuanMaterial: (j['satuanMaterial'] ?? 'L').toString(),
        dosis: (j['dosis'] as num?)?.toDouble() ?? 0,
        kebutuhanMaterial: (j['kebutuhanMaterial'] as num?)?.toDouble() ?? 0,
        realisasiKerja: (j['realisasiKerja'] as num?)?.toDouble() ?? 0,
        materialTerpakai: (j['materialTerpakai'] as num?)?.toDouble() ?? 0,
        extraValues: (j['extraValues'] is Map)
            ? (j['extraValues'] as Map).map(
                (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
              )
            : const {},
      );
}
class MaterialWorkHomeScreen extends StatefulWidget {
  final String? initialUnit;

  const MaterialWorkHomeScreen({super.key, this.initialUnit});

  @override
  State<MaterialWorkHomeScreen> createState() => _MaterialWorkHomeScreenState();
}

class _MaterialWorkHomeScreenState extends State<MaterialWorkHomeScreen> {
  static const String _storageKey = 'kencana_ops_material_work_v1';

  DateTime _tanggal = DateTime.now();
  DateTime _jamNow = DateTime.now();
  Timer? _timer;

  String _unit = 'Plasma BSP';
  List<String> _unitList = [
    'Plasma BSP',
    'Plasma MSM',
    'KOP. BSP',
    'KOP. MSM',
    'PT. STN',
  ];

  final List<String> _jenisPekerjaan = [
    'Chemis Gawangan',
    'Chemis CPT',
    'Pemupukan',
    'Oles Anak Kayu',
  ];

  String _activePekerjaan = 'Chemis Gawangan';
  bool _isLoading = true;
  bool _isExporting = false;

  Map<String, String> _defaultMaterialPekerjaan = {
    'Chemis Gawangan': 'Glifosat / Metil',
    'Chemis CPT': 'Paraquat / Starlon',
    'Pemupukan': 'MOP / Kieserite / RP',
    'Oles Anak Kayu': 'Triclopyr / Solar',
  };

  Map<String, String> _defaultSatuanMaterial = {
    'Chemis Gawangan': 'L',
    'Chemis CPT': 'L',
    'Pemupukan': 'Kg',
    'Oles Anak Kayu': 'L',
  };

  List<MaterialKolomDef> _kolomTambahan = [
    const MaterialKolomDef(
        key: 'tk', label: 'TK', isNumeric: true, enabled: true),
    const MaterialKolomDef(
        key: 'hk', label: 'HK', isNumeric: true, enabled: true),
  ];

  List<MaterialBlokItem> _items = [];

  @override
  void initState() {
    super.initState();
    if ((widget.initialUnit ?? '').trim().isNotEmpty) {
      _unit = widget.initialUnit!.trim();
    }
    _loadData();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _jamNow = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _tglKey() => DateFormat('yyyy-MM-dd').format(_tanggal);

  String _fmtNum(double v, {int dec = 2}) {
    if (dec == 0) return NumberFormat('#,##0', 'id_ID').format(v.round());
    return v.toStringAsFixed(dec);
  }

  String _fmtInt(int v) => NumberFormat('#,##0', 'id_ID').format(v);

  List<MaterialBlokItem> _listByPekerjaan(String pekerjaan) =>
      _items.where((e) => e.pekerjaan == pekerjaan).toList();

  Map<String, double> _ringkasanPekerjaan(String pekerjaan) {
    final rows = _listByPekerjaan(pekerjaan);
    double ha = 0,
        pokok = 0,
        rencana = 0,
        dosisSum = 0,
        keb = 0,
        real = 0,
        pakai = 0,
        sisaMat = 0,
        sisaKerja = 0;
    for (final r in rows) {
      ha += r.ha;
      pokok += r.pokok.toDouble();
      rencana += r.rencanaBlok;
      dosisSum += r.dosis;
      keb += r.kebutuhanEfektif;
      real += r.realisasiKerja;
      pakai += r.materialTerpakai;
      sisaMat += r.sisaMaterial;
      sisaKerja += r.sisaRencanaKerja;
    }
    final avgDosis = rows.isNotEmpty ? (dosisSum / rows.length) : 0.0;
    final pct = rencana > 0 ? ((real / rencana) * 100) : 0.0;
    return {
      'ha': ha,
      'pokok': pokok,
      'rencana': rencana,
      'dosisAvg': avgDosis,
      'kebutuhan': keb,
      'realisasi': real,
      'terpakai': pakai,
      'sisaMaterial': sisaMat,
      'sisaKerja': sisaKerja,
      'persen': pct,
    };
  }
    Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      _items = [];
      if (raw != null && raw.isNotEmpty) {
        final root = jsonDecode(raw) as Map<String, dynamic>;
        if (root['unitList'] is List) {
          final uList = (root['unitList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList();
          if (uList.isNotEmpty) _unitList = uList;
        }
        if (root['unit'] is String &&
            (root['unit'] as String).trim().isNotEmpty &&
            widget.initialUnit == null) {
          _unit = (root['unit'] as String).trim();
        }
        if (!_unitList.contains(_unit)) _unitList.add(_unit);

        if (root['defaultMaterial'] is Map) {
          (root['defaultMaterial'] as Map).forEach((k, v) {
            _defaultMaterialPekerjaan[k.toString()] = v?.toString() ?? '';
          });
        }
        if (root['defaultSatuanMaterial'] is Map) {
          (root['defaultSatuanMaterial'] as Map).forEach((k, v) {
            _defaultSatuanMaterial[k.toString()] = v?.toString() ?? 'L';
          });
        }
        if (root['kolomTambahan'] is List) {
          _kolomTambahan = (root['kolomTambahan'] as List)
              .whereType()
              .map((e) =>
                  MaterialKolomDef.fromJson(Map<String, dynamic>.from(e)))
              .where((e) => e.key.isNotEmpty && e.label.isNotEmpty)
              .toList();
        }
        if (root['byUnitDate'] is Map) {
          final keyUD = '$_unit|${_tglKey()}';
          final listRaw = (root['byUnitDate'] as Map)[keyUD];
          if (listRaw is List) {
            _items = listRaw
                .whereType()
                .map((e) =>
                    MaterialBlokItem.fromJson(Map<String, dynamic>.from(e)))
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
    final byUnitDate = (root['byUnitDate'] is Map)
        ? Map<String, dynamic>.from(root['byUnitDate'] as Map)
        : <String, dynamic>{};

    byUnitDate['$_unit|${_tglKey()}'] = _items.map((e) => e.toJson()).toList();
    root['unit'] = _unit;
    root['unitList'] = _unitList;
    root['defaultMaterial'] = _defaultMaterialPekerjaan;
    root['defaultSatuanMaterial'] = _defaultSatuanMaterial;
    root['kolomTambahan'] = _kolomTambahan.map((e) => e.toJson()).toList();
    root['byUnitDate'] = byUnitDate;

    await prefs.setString(_storageKey, jsonEncode(root));
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF065F46),
          content: Text('Data pekerjaan material tersimpan.'),
        ),
      );
    }
  }
    Future<void> _dialogFormBlok({MaterialBlokItem? existing}) async {
    final p = existing?.pekerjaan ?? _activePekerjaan;
    final blokCtrl = TextEditingController(text: existing?.blok ?? '');
    final haCtrl = TextEditingController(
        text: existing != null ? existing.ha.toString() : '');
    final pokokCtrl = TextEditingController(
        text: existing != null ? existing.pokok.toString() : '0');
    final rencanaCtrl = TextEditingController(
        text: existing != null ? existing.rencanaBlok.toString() : '');
    final matNamaCtrl = TextEditingController(
      text: existing?.namaMaterial ??
          (_defaultMaterialPekerjaan[p] ?? 'Material'),
    );
    final matSatCtrl = TextEditingController(
      text: existing?.satuanMaterial ?? (_defaultSatuanMaterial[p] ?? 'L'),
    );
    final dosisCtrl = TextEditingController(
        text: existing != null ? existing.dosis.toString() : '');
    final kebCtrl = TextEditingController(
      text: existing != null ? existing.kebutuhanEfektif.toString() : '',
    );
    final realCtrl = TextEditingController(
      text: existing != null ? existing.realisasiKerja.toString() : '0',
    );
    final pakaiCtrl = TextEditingController(
      text: existing != null ? existing.materialTerpakai.toString() : '0',
    );
    String satuanKerja =
        existing?.satuanKerja ?? (p == 'Pemupukan' ? 'Pokok' : 'Ha');
    bool autoKeb = existing == null || existing.kebutuhanMaterial == 0;

    final extraCtrls = <String, TextEditingController>{
      for (final col in _kolomTambahan.where((c) => c.enabled))
        col.key: TextEditingController(text: existing?.extraValues[col.key] ?? ''),
    };

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    void hitungOtomatisKeb() {
      if (!autoKeb) return;
      final kebBaru = pD(rencanaCtrl.text) * pD(dosisCtrl.text);
      kebCtrl.text = kebBaru.toStringAsFixed(2);
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) => AlertDialog(
          title: Text(
            existing == null
                ? 'Tambah Blok — $p'
                : 'Edit Blok ${existing.blok} ($p)',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: blokCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Kode Blok (Contoh: E0013)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: satuanKerja,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Satuan Rencana/Realisasi Kerja',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Ha', child: Text('Ha')),
                    DropdownMenuItem(value: 'Pokok', child: Text('Pokok')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => satuanKerja = v);
                  },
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
                const SizedBox(height: 8),
                TextField(
                  controller: rencanaCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setModal(hitungOtomatisKeb),
                  decoration: InputDecoration(
                    labelText: 'Rencana Blok ($satuanKerja)',
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: matNamaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Material',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 84,
                      child: TextField(
                        controller: matSatCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Sat (L/Kg)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dosisCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setModal(hitungOtomatisKeb),
                        decoration: const InputDecoration(
                          labelText: 'Dosis',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: kebCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setModal(() => autoKeb = false),
                        decoration: const InputDecoration(
                          labelText: 'Kebutuhan Mat.',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: realCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Realisasi ($satuanKerja)',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: pakaiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Mat. Terpakai',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                ...extraCtrls.entries.map((e) {
                  final def = _kolomTambahan.firstWhere(
                    (c) => c.key == e.key,
                    orElse: () => MaterialKolomDef(key: e.key, label: e.key),
                  );
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextField(
                      controller: e.value,
                      keyboardType: def.isNumeric
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.text,
                      decoration: InputDecoration(
                        labelText: def.label,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final kode = blokCtrl.text.trim().toUpperCase();
    if (kode.isEmpty) return;

    final rencanaVal = pD(rencanaCtrl.text);
    final dosisVal = pD(dosisCtrl.text);
    final kebVal =
        kebCtrl.text.trim().isEmpty ? (rencanaVal * dosisVal) : pD(kebCtrl.text);

    final nextExtra = <String, String>{
      if (existing != null) ...existing.extraValues,
      for (final e in extraCtrls.entries) e.key: e.value.text.trim(),
    };

    final itemBaru = MaterialBlokItem(
      id: existing?.id ??
          '${p}_${kode}_${DateTime.now().millisecondsSinceEpoch}',
      pekerjaan: p,
      blok: kode,
      ha: pD(haCtrl.text),
      pokok: pI(pokokCtrl.text),
      rencanaBlok: rencanaVal,
      satuanKerja: satuanKerja,
      namaMaterial:
          matNamaCtrl.text.trim().isEmpty ? 'Material' : matNamaCtrl.text.trim(),
      satuanMaterial:
          matSatCtrl.text.trim().isEmpty ? 'L' : matSatCtrl.text.trim(),
      dosis: dosisVal,
      kebutuhanMaterial: kebVal,
      realisasiKerja: pD(realCtrl.text),
      materialTerpakai: pD(pakaiCtrl.text),
      extraValues: nextExtra,
    );

    setState(() {
      if (existing != null) {
        final idx = _items.indexWhere((x) => x.id == existing.id);
        if (idx >= 0) {
          _items[idx] = itemBaru;
        } else {
          _items.add(itemBaru);
        }
      } else {
        _items.add(itemBaru);
      }
      _defaultMaterialPekerjaan[p] = itemBaru.namaMaterial;
      _defaultSatuanMaterial[p] = itemBaru.satuanMaterial;
    });

    await _saveData(showSnack: true);
    }
    Future<void> _dialogKelolaKolom() async {
    final namaCtrl = TextEditingController();
    bool isNum = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) => AlertDialog(
          title: const Text(
            'Tambah / Edit Kolom Tambahan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: namaCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama Kolom (Contoh: TK / HK / Mandor)',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: () async {
                        final lbl = namaCtrl.text.trim();
                        if (lbl.isEmpty) return;
                        final slug = lbl
                            .toLowerCase()
                            .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
                        final key = '${slug}_${_kolomTambahan.length + 1}';
                        setModal(() {
                          _kolomTambahan.add(
                            MaterialKolomDef(
                                key: key,
                                label: lbl,
                                isNumeric: isNum,
                                enabled: true),
                          );
                        });
                        if (mounted) setState(() {});
                        namaCtrl.clear();
                        await _saveData(showSnack: true);
                      },
                      child: const Text('Tambah'),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Tipe Angka', style: TextStyle(fontSize: 12)),
                    Switch(
                      value: isNum,
                      activeColor: const Color(0xFF065F46),
                      onChanged: (v) => setModal(() => isNum = v),
                    ),
                  ],
                ),
                const Divider(),
                ..._kolomTambahan.asMap().entries.map((entry) {
                  final i = entry.key;
                  final col = entry.value;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Switch(
                      value: col.enabled,
                      activeColor: const Color(0xFF065F46),
                      onChanged: (v) async {
                        setModal(
                            () => _kolomTambahan[i] = col.copyWith(enabled: v));
                        if (mounted) setState(() {});
                        await _saveData();
                      },
                    ),
                    title: Text(col.label,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12.5)),
                    subtitle: Text(col.isNumeric ? 'Angka' : 'Teks',
                        style: const TextStyle(fontSize: 11)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () async {
                            final editCtrl =
                                TextEditingController(text: col.label);
                            final ok = await showDialog<bool>(
                              context: innerCtx,
                              builder: (dCtx) => AlertDialog(
                                title: const Text('Ubah Nama Kolom',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold)),
                                content: TextField(
                                    controller: editCtrl,
                                    decoration: const InputDecoration(
                                        border: OutlineInputBorder())),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dCtx, false),
                                      child: const Text('Batal')),
                                  ElevatedButton(
                                      onPressed: () =>
                                          Navigator.pop(dCtx, true),
                                      child: const Text('Simpan')),
                                ],
                              ),
                            );
                            if (ok == true && editCtrl.text.trim().isNotEmpty) {
                              setModal(() {
                                _kolomTambahan[i] =
                                    col.copyWith(label: editCtrl.text.trim());
                              });
                              if (mounted) setState(() {});
                              await _saveData();
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 18),
                          onPressed: () async {
                            setModal(() => _kolomTambahan.removeAt(i));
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
          actions: [
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Selesai')),
          ],
        ),
      ),
    );
    }
    String _susunLaporanWa() {
    final tglStr = DateFormat('dd-MM-yyyy').format(_tanggal);
    final aktifKol = _kolomTambahan.where((c) => c.enabled).toList();
    final buf = StringBuffer()
      ..writeln('Laporan Realisasi & Material')
      ..writeln('Tanggal : $tglStr')
      ..writeln('Unit/Afd : $_unit');

    for (final p in _jenisPekerjaan) {
      final rows = _listByPekerjaan(p);
      final ring = _ringkasanPekerjaan(p);
      final matDef = _defaultMaterialPekerjaan[p] ?? '-';
      final satMat = _defaultSatuanMaterial[p] ?? '';

      buf
        ..writeln()
        ..writeln('-$p ($matDef)');

      if (rows.isEmpty) {
        buf.writeln('Blok : -');
        continue;
      }

      for (final r in rows) {
        buf
          ..writeln()
          ..writeln('Blok : ${r.blok}')
          ..writeln(
              'Rencana : ${_fmtNum(r.rencanaBlok)} ${r.satuanKerja} | Real : ${_fmtNum(r.realisasiKerja)} ${r.satuanKerja} | Sisa Kerja : ${_fmtNum(r.sisaRencanaKerja)} ${r.satuanKerja}')
          ..writeln(
              'Material (${r.namaMaterial}) : Dosis ${_fmtNum(r.dosis)} | Keb ${_fmtNum(r.kebutuhanEfektif)} ${r.satuanMaterial} | Pakai ${_fmtNum(r.materialTerpakai)} ${r.satuanMaterial} | Sisa ${_fmtNum(r.sisaMaterial)} ${r.satuanMaterial}');

        for (final col in aktifKol) {
          final val = (r.extraValues[col.key] ?? '').trim();
          if (val.isNotEmpty) {
            buf.writeln('${col.label} : $val');
          }
        }
      }

      buf.writeln(
          'Total $p -> Keb: ${_fmtNum(ring['kebutuhan'] ?? 0)} $satMat | Pakai: ${_fmtNum(ring['terpakai'] ?? 0)} $satMat | Sisa Mat: ${_fmtNum(ring['sisaMaterial'] ?? 0)} $satMat');
    }

    return buf.toString().trim();
  }

  Future<void> _bagikanWa() async {
    await _saveData(showSnack: false);
    await Share.share(_susunLaporanWa());
  }

  Future<void> _exportExcel() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      await _saveData(showSnack: false);
      final excel = xls.Excel.createExcel();
      final tglFile = DateFormat('yyyyMMdd').format(_tanggal);
      final tglLbl = DateFormat('dd-MM-yyyy').format(_tanggal);
      final aktifKol = _kolomTambahan.where((c) => c.enabled).toList();

      final sheet = excel['Rekap Material'];
      excel.setDefaultSheet('Rekap Material');
      sheet.appendRow([
        xls.TextCellValue('REKAP PEKERJAAN MATERIAL - $_unit - $tglLbl')
      ]);
      sheet.appendRow([]);
      sheet.appendRow([
        xls.TextCellValue('Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Luas (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Rencana Blok'),
        xls.TextCellValue('Satuan Kerja'),
        xls.TextCellValue('Material'),
        xls.TextCellValue('Dosis'),
        xls.TextCellValue('Kebutuhan Material'),
        xls.TextCellValue('Realisasi Kerja'),
        xls.TextCellValue('Sisa Rencana Kerja'),
        xls.TextCellValue('Material Terpakai'),
        xls.TextCellValue('Sisa Material'),
        xls.TextCellValue('Satuan Material'),
        ...aktifKol.map((c) => xls.TextCellValue(c.label)),
      ]);

      for (final r in _items) {
        sheet.appendRow([
          xls.TextCellValue(r.pekerjaan),
          xls.TextCellValue(r.blok),
          xls.DoubleCellValue(double.parse(r.ha.toStringAsFixed(2))),
          xls.IntCellValue(r.pokok),
          xls.DoubleCellValue(double.parse(r.rencanaBlok.toStringAsFixed(2))),
          xls.TextCellValue(r.satuanKerja),
          xls.TextCellValue(r.namaMaterial),
          xls.DoubleCellValue(double.parse(r.dosis.toStringAsFixed(2))),
          xls.DoubleCellValue(
              double.parse(r.kebutuhanEfektif.toStringAsFixed(2))),
          xls.DoubleCellValue(
              double.parse(r.realisasiKerja.toStringAsFixed(2))),
          xls.DoubleCellValue(
              double.parse(r.sisaRencanaKerja.toStringAsFixed(2))),
          xls.DoubleCellValue(
              double.parse(r.materialTerpakai.toStringAsFixed(2))),
          xls.DoubleCellValue(double.parse(r.sisaMaterial.toStringAsFixed(2))),
          xls.TextCellValue(r.satuanMaterial),
          ...aktifKol.map((c) => xls.TextCellValue(r.extraValues[c.key] ?? '')),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final safeUnit = _unit.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final file =
          File('${dir.path}/Pekerjaan_Material_${safeUnit}_$tglFile.xlsx');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles([XFile(file.path)],
          text: 'Excel Pekerjaan Material ($_unit) - $tglLbl');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
    @override
  Widget build(BuildContext context) {
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final jamStr = DateFormat('HH:mm:ss').format(_jamNow);
    final rowsAktif = _listByPekerjaan(_activePekerjaan);
    final ringAktif = _ringkasanPekerjaan(_activePekerjaan);
    final satMatAktif = _defaultSatuanMaterial[_activePekerjaan] ?? 'L';
    final aktifKol = _kolomTambahan.where((c) => c.enabled).toList();
    final unitItems = <String>{..._unitList, _unit}.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF042F2E),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HOME MATERIAL & PERAWATAN',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            Text('Chemis Gawangan, Chemis CPT, Pemupukan & Oles Anak Kayu',
                style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Kelola Kolom Tambahan',
            onPressed: _dialogKelolaKolom,
            icon: const Icon(Icons.view_column_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF065F46),
        foregroundColor: Colors.white,
        onPressed: () => _dialogFormBlok(),
        icon: const Icon(Icons.add),
        label: Text('Tambah $_activePekerjaan',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF064E3B)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF042F2E),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: const Color(0xFFFACC15).withOpacity(0.55)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$jamStr WITA',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w900)),
                      Text(tglStr,
                          style: const TextStyle(
                              color: Color(0xFFA7F3D0),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Card(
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
                                label: Text('Tgl: $tglStr'),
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
                                            overflow: TextOverflow.ellipsis)))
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
                            children: _jenisPekerjaan.map((p) {
                              final sel = _activePekerjaan == p;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(p),
                                  selected: sel,
                                  selectedColor: const Color(0xFF065F46),
                                  labelStyle: TextStyle(
                                    color: sel
                                        ? Colors.white
                                        : const Color(0xFF064E3B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _activePekerjaan = p),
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
                            '$_activePekerjaan (${_defaultMaterialPekerjaan[_activePekerjaan] ?? '-'})',
                            style: const TextStyle(
                                color: Color(0xFFFACC15),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900),
                          ),
                          Text(
                            '${_fmtNum(ringAktif['persen'] ?? 0, dec: 1)}%',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rencana: ${_fmtNum(ringAktif['rencana'] ?? 0)} | Realisasi: ${_fmtNum(ringAktif['realisasi'] ?? 0)} | Sisa Kerja: ${_fmtNum(ringAktif['sisaKerja'] ?? 0)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dosis Rata2: ${_fmtNum(ringAktif['dosisAvg'] ?? 0)} | Kebutuhan: ${_fmtNum(ringAktif['kebutuhan'] ?? 0)} $satMatAktif | Terpakai: ${_fmtNum(ringAktif['terpakai'] ?? 0)} $satMatAktif | Sisa Mat: ${_fmtNum(ringAktif['sisaMaterial'] ?? 0)} $satMatAktif',
                        style: const TextStyle(
                            color: Color(0xFFFEF08A),
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (rowsAktif.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      'Belum ada data blok untuk $_activePekerjaan. Tekan tombol "Tambah $_activePekerjaan" di bawah.',
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  )
                else
                  ...rowsAktif.map((item) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Blok ${item.blok} • ${item.namaMaterial} (${_fmtNum(item.persenKerja, dec: 1)}%)',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF064E3B)),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                            foregroundColor:
                                                const Color(0xFF1D4ED8),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6)),
                                        onPressed: () =>
                                            _dialogFormBlok(existing: item),
                                        icon: const Icon(Icons.edit, size: 16),
                                        label: const Text('Edit',
                                            style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.red, size: 18),
                                        onPressed: () async {
                                          setState(() => _items
                                              .removeWhere((x) => x.id == item.id));
                                          await _saveData(showSnack: true);
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Text(
                                'Luas: ${_fmtNum(item.ha)} Ha | Pokok: ${_fmtInt(item.pokok)} | Rencana Blok: ${_fmtNum(item.rencanaBlok)} ${item.satuanKerja}',
                                style: const TextStyle(
                                    fontSize: 11.5, color: Colors.black87),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Dosis: ${_fmtNum(item.dosis)} | Kebutuhan: ${_fmtNum(item.kebutuhanEfektif)} ${item.satuanMaterial} | Terpakai: ${_fmtNum(item.materialTerpakai)} ${item.satuanMaterial}',
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF065F46)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sisa Rencana: ${_fmtNum(item.sisaRencanaKerja)} ${item.satuanKerja} | Sisa Material: ${_fmtNum(item.sisaMaterial)} ${item.satuanMaterial}',
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB45309)),
                              ),
                              ...aktifKol.map((col) {
                                final v = (item.extraValues[col.key] ?? '')
                                    .trim();
                                if (v.isEmpty) return const SizedBox.shrink();
                                return Text('${col.label}: $v',
                                    style: const TextStyle(
                                        fontSize: 11.5, color: Colors.black54));
                              }),
                            ],
                          ),
                        ),
                      )),
                                const SizedBox(height: 8),
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'RINGKASAN RENCANA, DOSIS, KEBUTUHAN & SISA SEMUA ITEM KERJA',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF064E3B)),
                        ),
                        const Divider(height: 14),
                        ..._jenisPekerjaan.map((p) {
                          final r = _ringkasanPekerjaan(p);
                          final sMat = _defaultSatuanMaterial[p] ?? '';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(p,
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900)),
                                    Text(
                                        '${_fmtNum(r['persen'] ?? 0, dec: 1)}%',
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF047857))),
                                  ],
                                ),
                                Text(
                                  'Rencana: ${_fmtNum(r['rencana'] ?? 0)} | Dosis Avg: ${_fmtNum(r['dosisAvg'] ?? 0)} | Kebutuhan: ${_fmtNum(r['kebutuhan'] ?? 0)} $sMat',
                                  style: const TextStyle(
                                      fontSize: 11.5, color: Colors.black87),
                                ),
                                Text(
                                  'Realisasi: ${_fmtNum(r['realisasi'] ?? 0)} | Sisa Kerja: ${_fmtNum(r['sisaKerja'] ?? 0)} | Sisa Material: ${_fmtNum(r['sisaMaterial'] ?? 0)} $sMat',
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF065F46)),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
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
                        onPressed: _isExporting ? null : _exportExcel,
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: Text(
                            _isExporting ? 'Ekspor...' : 'Excel (.xlsx)',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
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
                        onPressed: _bagikanWa,
                        icon: const Icon(Icons.send, size: 17),
                        label: const Text('Share WA',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
