import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MaterialTambahanItem {
  final String id;
  final String nama;
  final String satuan;
  final double dosis;
  final double kebutuhan;
  final double pakaiHi;
  final double pakaiShi;

  const MaterialTambahanItem({
    required this.id,
    required this.nama,
    required this.satuan,
    required this.dosis,
    required this.kebutuhan,
    required this.pakaiHi,
    required this.pakaiShi,
  });

  double get kebutuhanEfektif => kebutuhan > 0 ? kebutuhan : dosis;
  double get totalPakai => pakaiHi + pakaiShi;
  double get sisaMaterial =>
      (kebutuhanEfektif - totalPakai) < 0 ? 0 : (kebutuhanEfektif - totalPakai);

  MaterialTambahanItem copyWith({
    String? nama,
    String? satuan,
    double? dosis,
    double? kebutuhan,
    double? pakaiHi,
    double? pakaiShi,
  }) =>
      MaterialTambahanItem(
        id: id,
        nama: nama ?? this.nama,
        satuan: satuan ?? this.satuan,
        dosis: dosis ?? this.dosis,
        kebutuhan: kebutuhan ?? this.kebutuhan,
        pakaiHi: pakaiHi ?? this.pakaiHi,
        pakaiShi: pakaiShi ?? this.pakaiShi,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'satuan': satuan,
        'dosis': dosis,
        'kebutuhan': kebutuhan,
        'pakaiHi': pakaiHi,
        'pakaiShi': pakaiShi,
      };

  factory MaterialTambahanItem.fromJson(Map<String, dynamic> j) =>
      MaterialTambahanItem(
        id: (j['id'] ?? '').toString(),
        nama: (j['nama'] ?? 'Material Tambahan').toString(),
        satuan: (j['satuan'] ?? 'L').toString(),
        dosis: (j['dosis'] as num?)?.toDouble() ?? 0,
        kebutuhan: (j['kebutuhan'] as num?)?.toDouble() ?? 0,
        pakaiHi: (j['pakaiHi'] as num?)?.toDouble() ?? 0,
        pakaiShi: (j['pakaiShi'] as num?)?.toDouble() ?? 0,
      );
}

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
class MasterBlokMaterial {
  final String kodeBlok;
  final String unit;
  final double ha;
  final int pokok;

  const MasterBlokMaterial({
    required this.kodeBlok,
    required this.unit,
    required this.ha,
    required this.pokok,
  });

  Map<String, dynamic> toJson() => {
        'kodeBlok': kodeBlok,
        'unit': unit,
        'ha': ha,
        'pokok': pokok,
      };

  factory MasterBlokMaterial.fromJson(Map<String, dynamic> j) =>
      MasterBlokMaterial(
        kodeBlok: (j['kodeBlok'] ?? '').toString().toUpperCase(),
        unit: (j['unit'] ?? 'Plasma BSP').toString(),
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
      );
}

class MasterMaterialItem {
  final String id;
  final String nama;
  final String pekerjaan;
  final String satuan;
  final double dosisBaku;

  const MasterMaterialItem({
    required this.id,
    required this.nama,
    required this.pekerjaan,
    required this.satuan,
    required this.dosisBaku,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'pekerjaan': pekerjaan,
        'satuan': satuan,
        'dosisBaku': dosisBaku,
      };

  factory MasterMaterialItem.fromJson(Map<String, dynamic> j) =>
      MasterMaterialItem(
        id: (j['id'] ?? '').toString(),
        nama: (j['nama'] ?? '').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        satuan: (j['satuan'] ?? 'L').toString(),
        dosisBaku: (j['dosisBaku'] as num?)?.toDouble() ?? 0,
      );
}
class MaterialBlokItem {
  final String id;
  final String pekerjaan;
  final String blok;
  final String unit;
  final double ha;
  final int pokok;
  final double planBlok;
  final String satuanPlan;
  final double realisasiHi;
  final double realisasiShi;
  final double realisasiHiKg;
  final double realisasiShiKg;
  final String namaMaterial;
  final String satuanMaterial;
  final double dosis;
  final double kebutuhanMaterial;
  final double pakaiMaterialHi;
  final double pakaiMaterialShi;
  final List<MaterialTambahanItem> materialTambahan;
  final Map<String, String> extraValues;

  const MaterialBlokItem({
    required this.id,
    required this.pekerjaan,
    required this.blok,
    required this.unit,
    required this.ha,
    required this.pokok,
    required this.planBlok,
    required this.satuanPlan,
    required this.realisasiHi,
    required this.realisasiShi,
    this.realisasiHiKg = 0,
    this.realisasiShiKg = 0,
    required this.namaMaterial,
    required this.satuanMaterial,
    required this.dosis,
    required this.kebutuhanMaterial,
    required this.pakaiMaterialHi,
    required this.pakaiMaterialShi,
    this.materialTambahan = const [],
    this.extraValues = const {},
  });

  bool get isPemupukan => pekerjaan.toLowerCase().contains('pupuk');

  double get kebutuhanEfektif =>
      kebutuhanMaterial > 0 ? kebutuhanMaterial : (planBlok * dosis);

  double get totalPakaiMaterial => pakaiMaterialHi + pakaiMaterialShi;

  double get sisaMaterial =>
      (kebutuhanEfektif - totalPakaiMaterial) < 0
          ? 0
          : (kebutuhanEfektif - totalPakaiMaterial);

  double get sisaPlan =>
      (planBlok - realisasiShi) < 0 ? 0 : (planBlok - realisasiShi);

  double get persenVsPlan =>
      planBlok > 0 ? ((realisasiShi / planBlok) * 100) : 0;

  MaterialBlokItem copyWith({
    String? pekerjaan,
    String? blok,
    String? unit,
    double? ha,
    int? pokok,
    double? planBlok,
    String? satuanPlan,
    double? realisasiHi,
    double? realisasiShi,
    double? realisasiHiKg,
    double? realisasiShiKg,
    String? namaMaterial,
    String? satuanMaterial,
    double? dosis,
    double? kebutuhanMaterial,
    double? pakaiMaterialHi,
    double? pakaiMaterialShi,
    List<MaterialTambahanItem>? materialTambahan,
    Map<String, String>? extraValues,
  }) =>
      MaterialBlokItem(
        id: id,
        pekerjaan: pekerjaan ?? this.pekerjaan,
        blok: blok ?? this.blok,
        unit: unit ?? this.unit,
        ha: ha ?? this.ha,
        pokok: pokok ?? this.pokok,
        planBlok: planBlok ?? this.planBlok,
        satuanPlan: satuanPlan ?? this.satuanPlan,
        realisasiHi: realisasiHi ?? this.realisasiHi,
        realisasiShi: realisasiShi ?? this.realisasiShi,
        realisasiHiKg: realisasiHiKg ?? this.realisasiHiKg,
        realisasiShiKg: realisasiShiKg ?? this.realisasiShiKg,
        namaMaterial: namaMaterial ?? this.namaMaterial,
        satuanMaterial: satuanMaterial ?? this.satuanMaterial,
        dosis: dosis ?? this.dosis,
        kebutuhanMaterial: kebutuhanMaterial ?? this.kebutuhanMaterial,
        pakaiMaterialHi: pakaiMaterialHi ?? this.pakaiMaterialHi,
        pakaiMaterialShi: pakaiMaterialShi ?? this.pakaiMaterialShi,
        materialTambahan: materialTambahan ?? this.materialTambahan,
        extraValues: extraValues ?? this.extraValues,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'pekerjaan': pekerjaan,
        'blok': blok,
        'unit': unit,
        'ha': ha,
        'pokok': pokok,
        'planBlok': planBlok,
        'satuanPlan': satuanPlan,
        'realisasiHi': realisasiHi,
        'realisasiShi': realisasiShi,
        'realisasiHiKg': realisasiHiKg,
        'realisasiShiKg': realisasiShiKg,
        'namaMaterial': namaMaterial,
        'satuanMaterial': satuanMaterial,
        'dosis': dosis,
        'kebutuhanMaterial': kebutuhanMaterial,
        'pakaiMaterialHi': pakaiMaterialHi,
        'pakaiMaterialShi': pakaiMaterialShi,
        'materialTambahan': materialTambahan.map((e) => e.toJson()).toList(),
        'extraValues': extraValues,
      };

  factory MaterialBlokItem.fromJson(Map<String, dynamic> j) =>
      MaterialBlokItem(
        id: (j['id'] ?? '').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        blok: (j['blok'] ?? '').toString().toUpperCase(),
        unit: (j['unit'] ?? 'Plasma BSP').toString(),
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        planBlok: (j['planBlok'] as num?)?.toDouble() ?? 0,
        satuanPlan: (j['satuanPlan'] ?? 'Ha').toString(),
        realisasiHi: (j['realisasiHi'] as num?)?.toDouble() ?? 0,
        realisasiShi: (j['realisasiShi'] as num?)?.toDouble() ?? 0,
        realisasiHiKg: (j['realisasiHiKg'] as num?)?.toDouble() ?? 0,
        realisasiShiKg: (j['realisasiShiKg'] as num?)?.toDouble() ?? 0,
        namaMaterial: (j['namaMaterial'] ?? 'Herbisida').toString(),
        satuanMaterial: (j['satuanMaterial'] ?? 'L').toString(),
        dosis: (j['dosis'] as num?)?.toDouble() ?? 0,
        kebutuhanMaterial: (j['kebutuhanMaterial'] as num?)?.toDouble() ?? 0,
        pakaiMaterialHi: (j['pakaiMaterialHi'] as num?)?.toDouble() ?? 0,
        pakaiMaterialShi: (j['pakaiMaterialShi'] as num?)?.toDouble() ?? 0,
        materialTambahan: (j['materialTambahan'] is List)
            ? (j['materialTambahan'] as List)
                .whereType()
                .map((e) => MaterialTambahanItem.fromJson(
                    Map<String, dynamic>.from(e)))
                .toList()
            : const [],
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
  static const String _storageKey = 'kencana_ops_material_work_v2';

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
        key: 'mandor', label: 'Mandor', isNumeric: false, enabled: true),
    const MaterialKolomDef(
        key: 'tk', label: 'TK', isNumeric: true, enabled: true),
    const MaterialKolomDef(
        key: 'hk', label: 'HK', isNumeric: true, enabled: true),
  ];

  List<MasterBlokMaterial> _masterBlok = [];
  List<MasterMaterialItem> _masterMaterial = [];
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
        plan = 0,
        hi = 0,
        shi = 0,
        hiKg = 0,
        shiKg = 0,
        keb = 0,
        pakaiHi = 0,
        pakaiShi = 0,
        sisaMat = 0,
        sisaPlan = 0;

    for (final r in rows) {
      ha += r.ha;
      pokok += r.pokok.toDouble();
      plan += r.planBlok;
      hi += r.realisasiHi;
      shi += r.realisasiShi;
      hiKg += r.realisasiHiKg;
      shiKg += r.realisasiShiKg;
      keb += r.kebutuhanEfektif;
      pakaiHi += r.pakaiMaterialHi;
      pakaiShi += r.pakaiMaterialShi;
      sisaMat += r.sisaMaterial;
      sisaPlan += r.sisaPlan;
    }

    final pct = plan > 0 ? ((shi / plan) * 100) : 0.0;
    return {
      'ha': ha,
      'pokok': pokok,
      'plan': plan,
      'hi': hi,
      'shi': shi,
      'hiKg': hiKg,
      'shiKg': shiKg,
      'kebutuhan': keb,
      'pakaiHi': pakaiHi,
      'pakaiShi': pakaiShi,
      'totalPakai': pakaiHi + pakaiShi,
      'sisaMaterial': sisaMat,
      'sisaPlan': sisaPlan,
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
        if (root['masterBlok'] is List) {
          _masterBlok = (root['masterBlok'] as List)
              .whereType()
              .map((e) =>
                  MasterBlokMaterial.fromJson(Map<String, dynamic>.from(e)))
              .where((e) => e.kodeBlok.isNotEmpty)
              .toList();
        }
        if (root['masterMaterial'] is List) {
          _masterMaterial = (root['masterMaterial'] as List)
              .whereType()
              .map((e) =>
                  MasterMaterialItem.fromJson(Map<String, dynamic>.from(e)))
              .where((e) => e.nama.isNotEmpty)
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
    root['masterBlok'] = _masterBlok.map((e) => e.toJson()).toList();
    root['masterMaterial'] = _masterMaterial.map((e) => e.toJson()).toList();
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
    Future<void> _dialogKelolaMasterData() async {
    final blokCtrl = TextEditingController();
    final unitBlokCtrl = TextEditingController(text: _unit);
    final haBlokCtrl = TextEditingController();
    final pokokBlokCtrl = TextEditingController(text: '0');

    final matNamaCtrl = TextEditingController();
    String matPekerjaan = _activePekerjaan;
    final matSatCtrl = TextEditingController(
        text: _defaultSatuanMaterial[_activePekerjaan] ?? 'L');
    final matDosisCtrl = TextEditingController(text: '0');

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    await showDialog(
      context: context,
      builder: (ctx) => DefaultTabController(
        length: 2,
        child: StatefulBuilder(
          builder: (innerCtx, setModal) => AlertDialog(
            title: const Text(
              'Master Data Blok & Material',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const TabBar(
                    labelColor: Color(0xFF064E3B),
                    indicatorColor: Color(0xFF065F46),
                    tabs: [
                      Tab(text: 'Master Blok'),
                      Tab(text: 'Master Material'),
                    ],
                  ),
                  SizedBox(
                    height: 340,
                    child: TabBarView(
                      children: [
                        ListView(
                          padding: const EdgeInsets.only(top: 10),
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
                            TextField(
                              controller: unitBlokCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Unit',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: haBlokCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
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
                                    controller: pokokBlokCtrl,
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
                            ElevatedButton.icon(
                              onPressed: () async {
                                final kd = blokCtrl.text.trim().toUpperCase();
                                if (kd.isEmpty) return;
                                final baru = MasterBlokMaterial(
                                  kodeBlok: kd,
                                  unit: unitBlokCtrl.text.trim().isEmpty
                                      ? _unit
                                      : unitBlokCtrl.text.trim(),
                                  ha: pD(haBlokCtrl.text),
                                  pokok: pI(pokokBlokCtrl.text),
                                );
                                setModal(() {
                                  final idx = _masterBlok.indexWhere((x) =>
                                      x.kodeBlok == baru.kodeBlok &&
                                      x.unit == baru.unit);
                                  if (idx >= 0) {
                                    _masterBlok[idx] = baru;
                                  } else {
                                    _masterBlok.add(baru);
                                  }
                                });
                                if (mounted) setState(() {});
                                blokCtrl.clear();
                                haBlokCtrl.clear();
                                pokokBlokCtrl.text = '0';
                                await _saveData(showSnack: true);
                              },
                              icon: const Icon(Icons.save, size: 16),
                              label: const Text('Simpan Master Blok'),
                            ),
                            const Divider(),
                            ..._masterBlok.map((mb) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${mb.kodeBlok} • ${mb.unit}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5)),
                                  subtitle: Text(
                                      'Luas: ${_fmtNum(mb.ha)} Ha | Pokok: ${_fmtInt(mb.pokok)}',
                                      style: const TextStyle(fontSize: 11)),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.red, size: 18),
                                    onPressed: () async {
                                      setModal(() => _masterBlok.remove(mb));
                                      if (mounted) setState(() {});
                                      await _saveData();
                                    },
                                  ),
                                )),
                          ],
                        ),
                        ListView(
                          padding: const EdgeInsets.only(top: 10),
                          children: [
                            DropdownButtonFormField<String>(
                              value: matPekerjaan,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Jenis Pekerjaan',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              items: _jenisPekerjaan
                                  .map((jp) => DropdownMenuItem(
                                      value: jp, child: Text(jp)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModal(() => matPekerjaan = v);
                                }
                              },
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: matNamaCtrl,
                              decoration: const InputDecoration(
                                labelText:
                                    'Nama Material (Contoh: MOP / Glifosat)',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: matDosisCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    decoration: const InputDecoration(
                                      labelText: 'Dosis Baku',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 86,
                                  child: TextField(
                                    controller: matSatCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Satuan',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: () async {
                                final nm = matNamaCtrl.text.trim();
                                if (nm.isEmpty) return;
                                final baru = MasterMaterialItem(
                                  id: 'mm_${DateTime.now().millisecondsSinceEpoch}',
                                  nama: nm,
                                  pekerjaan: matPekerjaan,
                                  satuan: matSatCtrl.text.trim().isEmpty
                                      ? 'L'
                                      : matSatCtrl.text.trim(),
                                  dosisBaku: pD(matDosisCtrl.text),
                                );
                                setModal(() {
                                  final idx = _masterMaterial.indexWhere(
                                      (x) =>
                                          x.nama.toLowerCase() ==
                                              baru.nama.toLowerCase() &&
                                          x.pekerjaan == baru.pekerjaan);
                                  if (idx >= 0) {
                                    _masterMaterial[idx] = baru;
                                  } else {
                                    _masterMaterial.add(baru);
                                  }
                                });
                                if (mounted) setState(() {});
                                matNamaCtrl.clear();
                                matDosisCtrl.text = '0';
                                await _saveData(showSnack: true);
                              },
                              icon: const Icon(Icons.save, size: 16),
                              label: const Text('Simpan Master Material'),
                            ),
                            const Divider(),
                            ..._masterMaterial.map((mm) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${mm.nama} (${mm.pekerjaan})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5)),
                                  subtitle: Text(
                                      'Dosis Baku: ${_fmtNum(mm.dosisBaku)} ${mm.satuan}',
                                      style: const TextStyle(fontSize: 11)),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.red, size: 18),
                                    onPressed: () async {
                                      setModal(
                                          () => _masterMaterial.remove(mm));
                                      if (mounted) setState(() {});
                                      await _saveData();
                                    },
                                  ),
                                )),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup')),
            ],
          ),
        ),
      ),
    );
    }
    Future<void> _dialogFormBlok({MaterialBlokItem? existing}) async {
    final p = existing?.pekerjaan ?? _activePekerjaan;
    final isPupuk = p.toLowerCase().contains('pupuk');

    final blokCtrl = TextEditingController(text: existing?.blok ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? _unit);
    final haCtrl = TextEditingController(
        text: existing != null ? existing.ha.toString() : '');
    final pokokCtrl = TextEditingController(
        text: existing != null ? existing.pokok.toString() : '0');
    final planCtrl = TextEditingController(
        text: existing != null ? existing.planBlok.toString() : '');
    final hiCtrl = TextEditingController(
        text: existing != null ? existing.realisasiHi.toString() : '0');
    final shiCtrl = TextEditingController(
        text: existing != null ? existing.realisasiShi.toString() : '0');
    final hiKgCtrl = TextEditingController(
        text: existing != null ? existing.realisasiHiKg.toString() : '0');
    final shiKgCtrl = TextEditingController(
        text: existing != null ? existing.realisasiShiKg.toString() : '0');

    final matNamaCtrl = TextEditingController(
      text: existing?.namaMaterial ??
          (_defaultMaterialPekerjaan[p] ?? 'Material'),
    );
    final matSatCtrl = TextEditingController(
      text: existing?.satuanMaterial ??
          (_defaultSatuanMaterial[p] ?? (isPupuk ? 'Kg' : 'L')),
    );
    final dosisCtrl = TextEditingController(
        text: existing != null ? existing.dosis.toString() : '');
    final kebCtrl = TextEditingController(
      text: existing != null ? existing.kebutuhanEfektif.toString() : '',
    );
    final pakaiHiCtrl = TextEditingController(
      text: existing != null ? existing.pakaiMaterialHi.toString() : '0',
    );
    final pakaiShiCtrl = TextEditingController(
      text: existing != null ? existing.pakaiMaterialShi.toString() : '0',
    );

    String satuanPlan = existing?.satuanPlan ?? 'Ha';
    bool autoKeb = existing == null || existing.kebutuhanMaterial == 0;

    final extraMatList = <MaterialTambahanItem>[
      ...(existing?.materialTambahan ?? const []),
    ];

    final extraCtrls = <String, TextEditingController>{
      for (final col in _kolomTambahan.where((c) => c.enabled))
        col.key: TextEditingController(text: existing?.extraValues[col.key] ?? ''),
    };

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    void hitungOtomatisKeb() {
      if (!autoKeb) return;
      final kebBaru = pD(planCtrl.text) * pD(dosisCtrl.text);
      kebCtrl.text = kebBaru.toStringAsFixed(2);
    }

    Future<void> tambahMaterialTambahan(
        StateSetter setModal, BuildContext innerCtx) async {
      final nCtrl = TextEditingController();
      final sCtrl = TextEditingController(text: isPupuk ? 'Kg' : 'L');
      final dCtrl = TextEditingController();
      final kCtrl = TextEditingController();
      final phCtrl = TextEditingController(text: '0');
      final psCtrl = TextEditingController(text: '0');

      final ok = await showDialog<bool>(
        context: innerCtx,
        builder: (dCtx) => AlertDialog(
          title: const Text('Tambah Material Tambahan',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Material (Misal: Kieserite / Metil)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Dosis',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 82,
                      child: TextField(
                        controller: sCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Satuan',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: kCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Kebutuhan Material (Opsional)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: phCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Pakai HI',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: psCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Pakai SHI',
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
                onPressed: () => Navigator.pop(dCtx, false),
                child: const Text('Batal')),
            ElevatedButton(
                onPressed: () => Navigator.pop(dCtx, true),
                child: const Text('Tambah')),
          ],
        ),
      );

      if (ok != true || nCtrl.text.trim().isEmpty) return;
      final dVal = pD(dCtrl.text);
      final kVal = kCtrl.text.trim().isEmpty
          ? (pD(planCtrl.text) * dVal)
          : pD(kCtrl.text);

      setModal(() {
        extraMatList.add(
          MaterialTambahanItem(
            id: 'mat_${DateTime.now().millisecondsSinceEpoch}_${extraMatList.length}',
            nama: nCtrl.text.trim(),
            satuan: sCtrl.text.trim().isEmpty ? 'L' : sCtrl.text.trim(),
            dosis: dVal,
            kebutuhan: kVal,
            pakaiHi: pD(phCtrl.text),
            pakaiShi: pD(psCtrl.text),
          ),
        );
      });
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_masterBlok.isNotEmpty) ...[
                  DropdownButtonFormField<MasterBlokMaterial>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Isi Otomatis dari Master Blok',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _masterBlok
                        .map((mb) => DropdownMenuItem(
                              value: mb,
                              child: Text(
                                  '${mb.kodeBlok} (${mb.unit}) • ${_fmtNum(mb.ha)} Ha | ${_fmtInt(mb.pokok)} Pkk',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                    onChanged: (mb) {
                      if (mb == null) return;
                      setModal(() {
                        blokCtrl.text = mb.kodeBlok;
                        unitCtrl.text = mb.unit;
                        haCtrl.text = mb.ha.toString();
                        pokokCtrl.text = mb.pokok.toString();
                        if (planCtrl.text.trim().isEmpty) {
                          planCtrl.text = mb.ha.toString();
                        }
                        hitungOtomatisKeb();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                ],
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
                TextField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Unit (Contoh: Plasma BSP / KOP. MSM)',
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
                          labelText: 'Plan Blok — Luas (Ha)',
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
                          labelText: 'Plan Blok — Pokok',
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
                        controller: planCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setModal(hitungOtomatisKeb),
                        decoration: InputDecoration(
                          labelText: 'Plan Blok ($satuanPlan)',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 96,
                      child: DropdownButtonFormField<String>(
                        value: satuanPlan,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Sat Plan',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Ha', child: Text('Ha')),
                          DropdownMenuItem(value: 'Pokok', child: Text('Pokok')),
                          DropdownMenuItem(value: 'Kg', child: Text('Kg')),
                        ],
                        onChanged: (v) {
                          if (v != null) setModal(() => satuanPlan = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: hiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: isPupuk
                              ? 'Realisasi HI (Ha)'
                              : 'Realisasi HI ($satuanPlan)',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: shiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: isPupuk
                              ? 'Realisasi SHI (Ha)'
                              : 'Realisasi SHI ($satuanPlan)',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                if (isPupuk) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hiKgCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Realisasi HI (Kg)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: shiKgCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Realisasi SHI (Kg)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                if (_masterMaterial.isNotEmpty) ...[
                  DropdownButtonFormField<MasterMaterialItem>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Isi Otomatis dari Master Material',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _masterMaterial
                        .map((mm) => DropdownMenuItem(
                              value: mm,
                              child: Text(
                                  '${mm.nama} • Dosis ${_fmtNum(mm.dosisBaku)} ${mm.satuan}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                    onChanged: (mm) {
                      if (mm == null) return;
                      setModal(() {
                        matNamaCtrl.text = mm.nama;
                        matSatCtrl.text = mm.satuan;
                        dosisCtrl.text = mm.dosisBaku.toString();
                        hitungOtomatisKeb();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: matNamaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Material Utama',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 82,
                      child: TextField(
                        controller: matSatCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Satuan',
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
                        controller: pakaiHiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Pakai Mat. HI',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: pakaiShiCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Pakai Mat. SHI',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Material Tambahan (1 Pekerjaan)',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B))),
                    TextButton.icon(
                      onPressed: () => tambahMaterialTambahan(setModal, innerCtx),
                      icon: const Icon(Icons.add_circle_outline, size: 16),
                      label: const Text('Tambah Mat.',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ],
                ),
                ...extraMatList.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final m = entry.value;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${m.nama} • Dosis ${_fmtNum(m.dosis)} ${m.satuan}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'HI: ${_fmtNum(m.pakaiHi)} | SHI: ${_fmtNum(m.pakaiShi)} | Sisa: ${_fmtNum(m.sisaMaterial)} ${m.satuan}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.red, size: 18),
                      onPressed: () =>
                          setModal(() => extraMatList.removeAt(idx)),
                    ),
                  );
                }),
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

    final planVal = pD(planCtrl.text);
    final dosisVal = pD(dosisCtrl.text);
    final kebVal =
        kebCtrl.text.trim().isEmpty ? (planVal * dosisVal) : pD(kebCtrl.text);

    final nextExtra = <String, String>{
      if (existing != null) ...existing.extraValues,
      for (final e in extraCtrls.entries) e.key: e.value.text.trim(),
    };

    final itemBaru = MaterialBlokItem(
      id: existing?.id ??
          '${p}_${kode}_${DateTime.now().millisecondsSinceEpoch}',
      pekerjaan: p,
      blok: kode,
      unit: unitCtrl.text.trim().isEmpty ? _unit : unitCtrl.text.trim(),
      ha: pD(haCtrl.text),
      pokok: pI(pokokCtrl.text),
      planBlok: planVal,
      satuanPlan: satuanPlan,
      realisasiHi: pD(hiCtrl.text),
      realisasiShi: pD(shiCtrl.text),
      realisasiHiKg: pD(hiKgCtrl.text),
      realisasiShiKg: pD(shiKgCtrl.text),
      namaMaterial:
          matNamaCtrl.text.trim().isEmpty ? 'Material' : matNamaCtrl.text.trim(),
      satuanMaterial: matSatCtrl.text.trim().isEmpty
          ? (isPupuk ? 'Kg' : 'L')
          : matSatCtrl.text.trim(),
      dosis: dosisVal,
      kebutuhanMaterial: kebVal,
      pakaiMaterialHi: pD(pakaiHiCtrl.text),
      pakaiMaterialShi: pD(pakaiShiCtrl.text),
      materialTambahan: extraMatList,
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
            'Edit & Tambah Kolom',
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
                          labelText: 'Nama Kolom Baru',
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
                                title: const Text('Edit Nama Kolom',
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
    String _susunPosterLengkapPerTanggal() {
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final aktifKol = _kolomTambahan.where((c) => c.enabled).toList();
    final buf = StringBuffer()
      ..writeln('📋 *REKAP REALISASI & MATERIAL HARIAN*')
      ..writeln('Tanggal : *$tglStr*')
      ..writeln('Unit/Afd: *$_unit*')
      ..writeln('====================================');

    for (final p in _jenisPekerjaan) {
      final rows = _listByPekerjaan(p);
      final ring = _ringkasanPekerjaan(p);
      final isPupuk = p.toLowerCase().contains('pupuk');
      final satMat = _defaultSatuanMaterial[p] ?? (isPupuk ? 'Kg' : 'L');

      buf
        ..writeln()
        ..writeln('🌿 *$p* (${_defaultMaterialPekerjaan[p] ?? '-'})');

      if (rows.isEmpty) {
        buf.writeln('  • Belum ada blok terinput');
        continue;
      }

      for (final r in rows) {
        buf
          ..writeln()
          ..writeln('  ▪ Blok *${r.blok}* | Unit: *${r.unit}*')
          ..writeln(
              '    Plan: ${_fmtNum(r.planBlok)} ${r.satuanPlan} (Ha: ${_fmtNum(r.ha)} | Pokok: ${_fmtInt(r.pokok)})')
          ..writeln(
              isPupuk
                  ? '    Realisasi: HI ${_fmtNum(r.realisasiHi)} Ha (${_fmtNum(r.realisasiHiKg)} Kg) | SHI ${_fmtNum(r.realisasiShi)} Ha (${_fmtNum(r.realisasiShiKg)} Kg)'
                  : '    Realisasi: HI ${_fmtNum(r.realisasiHi)} ${r.satuanPlan} | SHI ${_fmtNum(r.realisasiShi)} ${r.satuanPlan}')
          ..writeln(
              '    Mat (${r.namaMaterial}): Dosis ${_fmtNum(r.dosis)} | Keb ${_fmtNum(r.kebutuhanEfektif)} ${r.satuanMaterial} | Pakai HI ${_fmtNum(r.pakaiMaterialHi)} | SHI ${_fmtNum(r.pakaiMaterialShi)} | Sisa ${_fmtNum(r.sisaMaterial)} ${r.satuanMaterial}');

        for (final m in r.materialTambahan) {
          buf.writeln(
              '    + ${m.nama}: Dosis ${_fmtNum(m.dosis)} | HI ${_fmtNum(m.pakaiHi)} | SHI ${_fmtNum(m.pakaiShi)} | Sisa ${_fmtNum(m.sisaMaterial)} ${m.satuan}');
        }

        for (final col in aktifKol) {
          final val = (r.extraValues[col.key] ?? '').trim();
          if (val.isNotEmpty) {
            buf.writeln('    • ${col.label}: $val');
          }
        }
      }

      buf.writeln(
          '  ► Total $p: HI ${_fmtNum(ring['hi'] ?? 0)} | SHI ${_fmtNum(ring['shi'] ?? 0)} | Pakai HI ${_fmtNum(ring['pakaiHi'] ?? 0)} | SHI ${_fmtNum(ring['pakaiShi'] ?? 0)} $satMat');
    }

    return buf.toString().trim();
  }

  String _susunPosterShiVsPlan() {
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final buf = StringBuffer()
      ..writeln('📊 *POSTER REALISASI SHI VS PLAN*')
      ..writeln('Tanggal : *$tglStr*')
      ..writeln('Unit/Afd: *$_unit*')
      ..writeln('====================================');

    for (final p in _jenisPekerjaan) {
      final rows = _listByPekerjaan(p);
      final ring = _ringkasanPekerjaan(p);
      final plan = ring['plan'] ?? 0;
      final hi = ring['hi'] ?? 0;
      final shi = ring['shi'] ?? 0;
      final sisaPlan = ring['sisaPlan'] ?? 0;
      final pct = ring['persen'] ?? 0;
      final isPupuk = p.toLowerCase().contains('pupuk');

      buf
        ..writeln()
        ..writeln('📌 *$p* (${_fmtNum(pct, dec: 1)}%)')
        ..writeln(
            '  • Plan: ${_fmtNum(plan)} | HI: ${_fmtNum(hi)} | SHI: ${_fmtNum(shi)} | Sisa Plan: ${_fmtNum(sisaPlan)}')
        ..writeln(
            '  • Mat Pakai HI: ${_fmtNum(ring['pakaiHi'] ?? 0)} | SHI: ${_fmtNum(ring['pakaiShi'] ?? 0)} | Sisa Mat: ${_fmtNum(ring['sisaMaterial'] ?? 0)}');

      for (final r in rows) {
        buf.writeln(
            isPupuk
                ? '    - ${r.blok} (${r.unit}): Plan ${_fmtNum(r.planBlok)} | SHI ${_fmtNum(r.realisasiShi)} Ha (${_fmtNum(r.realisasiShiKg)} Kg) | ${_fmtNum(r.persenVsPlan, dec: 1)}%'
                : '    - ${r.blok} (${r.unit}): Plan ${_fmtNum(r.planBlok)} | SHI ${_fmtNum(r.realisasiShi)} ${r.satuanPlan} | ${_fmtNum(r.persenVsPlan, dec: 1)}%');
      }
    }

    return buf.toString().trim();
  }
    Future<void> _tampilkanSheetPosterWa() async {
    await _saveData(showSnack: false);
    if (!mounted) return;
    String mode = 'lengkap';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final teks = mode == 'lengkap'
              ? _susunPosterLengkapPerTanggal()
              : _susunPosterShiVsPlan();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Poster Rekap Siap Kirim Grup WA',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF064E3B)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Rekap Per Tanggal'),
                          selected: mode == 'lengkap',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: mode == 'lengkap'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) => setModal(() => mode = 'lengkap'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('SHI vs Plan'),
                          selected: mode == 'shi_plan',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: mode == 'shi_plan'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) => setModal(() => mode = 'shi_plan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 280),
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        teks,
                        style: const TextStyle(fontSize: 11.5, height: 1.35),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Share.share(teks);
                      },
                      icon: const Icon(Icons.send, size: 18),
                      label: const Text('Share Langsung ke Grup WA',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final jamStr = DateFormat('HH:mm:ss').format(_jamNow);
    final rowsAktif = _listByPekerjaan(_activePekerjaan);
    final ringAktif = _ringkasanPekerjaan(_activePekerjaan);
    final isPupukAktif = _activePekerjaan.toLowerCase().contains('pupuk');
    final satMatAktif =
        _defaultSatuanMaterial[_activePekerjaan] ?? (isPupukAktif ? 'Kg' : 'L');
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
            Text('Plan, Unit, HI/SHI, Material & Poster WA',
                style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Master Data Blok & Material',
            onPressed: _dialogKelolaMasterData,
            icon: const Icon(Icons.storage_rounded),
          ),
          IconButton(
            tooltip: 'Edit & Tambah Kolom',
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
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 92),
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
                            '$_activePekerjaan (SHI vs Plan)',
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
                        isPupukAktif
                            ? 'Plan: ${_fmtNum(ringAktif['plan'] ?? 0)} | HI: ${_fmtNum(ringAktif['hi'] ?? 0)} Ha (${_fmtNum(ringAktif['hiKg'] ?? 0)} Kg) | SHI: ${_fmtNum(ringAktif['shi'] ?? 0)} Ha (${_fmtNum(ringAktif['shiKg'] ?? 0)} Kg)'
                            : 'Plan: ${_fmtNum(ringAktif['plan'] ?? 0)} | Realisasi HI: ${_fmtNum(ringAktif['hi'] ?? 0)} | SHI: ${_fmtNum(ringAktif['shi'] ?? 0)} | Sisa Plan: ${_fmtNum(ringAktif['sisaPlan'] ?? 0)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Mat Pakai HI: ${_fmtNum(ringAktif['pakaiHi'] ?? 0)} $satMatAktif | SHI: ${_fmtNum(ringAktif['pakaiShi'] ?? 0)} $satMatAktif | Sisa Mat: ${_fmtNum(ringAktif['sisaMaterial'] ?? 0)} $satMatAktif',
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
                      'Belum ada blok untuk $_activePekerjaan. Tekan "Tambah $_activePekerjaan" di bawah.',
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  )
                else
                  ...rowsAktif.map((item) {
                    final itemPupuk = item.isPemupukan;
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
                                Expanded(
                                  child: Text(
                                    'Blok ${item.blok} • Unit ${item.unit} (${_fmtNum(item.persenVsPlan, dec: 1)}%)',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF064E3B)),
                                  ),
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
                              'Plan: ${_fmtNum(item.planBlok)} ${item.satuanPlan} (Ha: ${_fmtNum(item.ha)} | Pokok: ${_fmtInt(item.pokok)})',
                              style: const TextStyle(
                                  fontSize: 11.5, color: Colors.black87),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              itemPupuk
                                  ? 'Realisasi HI: ${_fmtNum(item.realisasiHi)} Ha (${_fmtNum(item.realisasiHiKg)} Kg) | SHI: ${_fmtNum(item.realisasiShi)} Ha (${_fmtNum(item.realisasiShiKg)} Kg)'
                                  : 'Realisasi HI: ${_fmtNum(item.realisasiHi)} ${item.satuanPlan} | SHI: ${_fmtNum(item.realisasiShi)} ${item.satuanPlan} | Sisa Plan: ${_fmtNum(item.sisaPlan)} ${item.satuanPlan}',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF065F46)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Mat (${item.namaMaterial}) Dosis ${_fmtNum(item.dosis)} | Pakai HI: ${_fmtNum(item.pakaiMaterialHi)} | SHI: ${_fmtNum(item.pakaiMaterialShi)} | Sisa: ${_fmtNum(item.sisaMaterial)} ${item.satuanMaterial}',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309)),
                            ),
                            ...item.materialTambahan.map((m) => Text(
                                  '+ ${m.nama}: Dosis ${_fmtNum(m.dosis)} | HI ${_fmtNum(m.pakaiHi)} | SHI ${_fmtNum(m.pakaiShi)} | Sisa ${_fmtNum(m.sisaMaterial)} ${m.satuan}',
                                  style: const TextStyle(
                                      fontSize: 11, color: Color(0xFF1D4ED8)),
                                )),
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
                    );
                  }),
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
                        onPressed: _dialogKelolaKolom,
                        icon: const Icon(Icons.edit_note, size: 18),
                        label: const Text('Edit Kolom',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB45309),
                          side: const BorderSide(color: Color(0xFFB45309)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _dialogKelolaMasterData,
                        icon: const Icon(Icons.storage_rounded, size: 18),
                        label: const Text('Master Data',
                            style: TextStyle(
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
                        onPressed: _tampilkanSheetPosterWa,
                        icon: const Icon(Icons.campaign_rounded, size: 18),
                        label: const Text('Poster WA',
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
