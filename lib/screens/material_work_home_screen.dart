import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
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
  double get totalPakai => pakaiShi > pakaiHi ? pakaiShi : (pakaiHi + pakaiShi);
  double get sisaMaterial =>
      (kebutuhanEfektif - totalPakai) < 0 ? 0 : (kebutuhanEfektif - totalPakai);
  double get selisihMaterial => kebutuhanEfektif - (pakaiHi + pakaiShi);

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
class MasterBlokBulanan {
  final String id;
  final String bulanKey; // YYYY-MM
  final String unit;
  final String pekerjaan;
  final String kodeBlok;
  final double ha;
  final int pokok;
  final double planBlok;
  final String satuanPlan;
  final String namaMaterial;
  final String satuanMaterial;
  final double dosis;
  final List<MaterialTambahanItem> materialTambahan;

  const MasterBlokBulanan({
    required this.id,
    required this.bulanKey,
    required this.unit,
    required this.pekerjaan,
    required this.kodeBlok,
    required this.ha,
    required this.pokok,
    required this.planBlok,
    required this.satuanPlan,
    required this.namaMaterial,
    required this.satuanMaterial,
    required this.dosis,
    this.materialTambahan = const [],
  });

  double get kebutuhanPlan => planBlok * dosis;

  Map<String, dynamic> toJson() => {
        'id': id,
        'bulanKey': bulanKey,
        'unit': unit,
        'pekerjaan': pekerjaan,
        'kodeBlok': kodeBlok,
        'ha': ha,
        'pokok': pokok,
        'planBlok': planBlok,
        'satuanPlan': satuanPlan,
        'namaMaterial': namaMaterial,
        'satuanMaterial': satuanMaterial,
        'dosis': dosis,
        'materialTambahan': materialTambahan.map((e) => e.toJson()).toList(),
      };

  factory MasterBlokBulanan.fromJson(Map<String, dynamic> j) =>
      MasterBlokBulanan(
        id: (j['id'] ?? '').toString(),
        bulanKey: (j['bulanKey'] ?? '2026-12').toString(),
        unit: (j['unit'] ?? 'Plasma BSP').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        kodeBlok: (j['kodeBlok'] ?? '').toString().toUpperCase(),
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        planBlok: (j['planBlok'] as num?)?.toDouble() ?? 0,
        satuanPlan: (j['satuanPlan'] ?? 'Ha').toString(),
        namaMaterial: (j['namaMaterial'] ?? 'Material').toString(),
        satuanMaterial: (j['satuanMaterial'] ?? 'L').toString(),
        dosis: (j['dosis'] as num?)?.toDouble() ?? 0,
        materialTambahan: (j['materialTambahan'] is List)
            ? (j['materialTambahan'] as List)
                .whereType()
                .map((e) => MaterialTambahanItem.fromJson(
                    Map<String, dynamic>.from(e)))
                .toList()
            : const [],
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

  int get jumlahTk {
    final raw = (extraValues['tk'] ?? '').replaceAll(',', '.').trim();
    return int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  double get outputPerTk => jumlahTk > 0 ? (realisasiHi / jumlahTk) : 0;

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
  static const String _storageKey = 'kencana_ops_material_work_v3';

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

  Map<String, dynamic> _allByUnitDate = {};
  List<MasterBlokBulanan> _masterBlokBulanan = [];
  List<MasterMaterialItem> _masterMaterial = [];
  List<MaterialBlokItem> _items = [];

  Map<String, String> _defaultMaterialPekerjaan = {
    'Chemis Gawangan': 'Paraquat',
    'Chemis CPT': 'Glifosat',
    'Pemupukan': 'MOP',
    'Oles Anak Kayu': 'Triclopyr',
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

  String _tglKey([DateTime? d]) =>
      DateFormat('yyyy-MM-dd').format(d ?? _tanggal);

  String _bulanKey([DateTime? d]) =>
      DateFormat('yyyy-MM').format(d ?? _tanggal);

  String _fmtNum(double v, {int dec = 2}) {
    if (dec == 0) return NumberFormat('#,##0', 'id_ID').format(v.round());
    return v.toStringAsFixed(dec);
  }

  String _fmtInt(int v) => NumberFormat('#,##0', 'id_ID').format(v);

  List<MaterialBlokItem> _listByPekerjaan(String pekerjaan) =>
      _items.where((e) => e.pekerjaan == pekerjaan).toList();

  Map<String, double> _hitungKumulatifSebelumnya({
    required String pekerjaan,
    required String blok,
    String? namaMatTambahan,
    String? excludeId,
  }) {
    final targetBulan = _bulanKey();
    final targetTgl = _tglKey();
    double prevShi = 0;
    double prevShiKg = 0;
    double prevPakaiMat = 0;
    double prevPakaiMatTamb = 0;

    _allByUnitDate.forEach((key, val) {
      final parts = key.toString().split('|');
      if (parts.length != 2) return;
      final kUnit = parts[0];
      final kTgl = parts[1];
      if (kUnit != _unit) return;
      if (!kTgl.startsWith(targetBulan)) return;
      if (kTgl.compareTo(targetTgl) >= 0) return;
      if (val is! List) return;

      for (final raw in val) {
        if (raw is! Map) continue;
        final it =
            MaterialBlokItem.fromJson(Map<String, dynamic>.from(raw));
        if (excludeId != null && it.id == excludeId) continue;
        if (it.pekerjaan != pekerjaan ||
            it.blok.toUpperCase() != blok.toUpperCase()) {
          continue;
        }
        prevShi += it.realisasiHi;
        prevShiKg += it.realisasiHiKg;
        prevPakaiMat += it.pakaiMaterialHi;

        if (namaMatTambahan != null && namaMatTambahan.isNotEmpty) {
          for (final m in it.materialTambahan) {
            if (m.nama.toLowerCase() == namaMatTambahan.toLowerCase()) {
              prevPakaiMatTamb += m.pakaiHi;
            }
          }
        }
      }
    });

    return {
      'shi': prevShi,
      'shiKg': prevShiKg,
      'pakaiMat': prevPakaiMat,
      'pakaiMatTamb': prevPakaiMatTamb,
    };
  }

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
      _allByUnitDate = {};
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
        if (root['masterBlokBulanan'] is List) {
          _masterBlokBulanan = (root['masterBlokBulanan'] as List)
              .whereType()
              .map((e) =>
                  MasterBlokBulanan.fromJson(Map<String, dynamic>.from(e)))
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
          _allByUnitDate =
              Map<String, dynamic>.from(root['byUnitDate'] as Map);
          final keyUD = '$_unit|${_tglKey()}';
          final listRaw = _allByUnitDate[keyUD];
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
    _allByUnitDate['$_unit|${_tglKey()}'] =
        _items.map((e) => e.toJson()).toList();

    final root = <String, dynamic>{
      'unit': _unit,
      'unitList': _unitList,
      'defaultMaterial': _defaultMaterialPekerjaan,
      'defaultSatuanMaterial': _defaultSatuanMaterial,
      'kolomTambahan': _kolomTambahan.map((e) => e.toJson()).toList(),
      'masterBlokBulanan': _masterBlokBulanan.map((e) => e.toJson()).toList(),
      'masterMaterial': _masterMaterial.map((e) => e.toJson()).toList(),
      'byUnitDate': _allByUnitDate,
    };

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
    Future<void> _dialogMasterBulanan() async {
    String bulanAktif = _bulanKey();
    String pekAktif = _activePekerjaan;
    final blokCtrl = TextEditingController();
    final haCtrl = TextEditingController();
    final pokokCtrl = TextEditingController(text: '0');
    final planCtrl = TextEditingController();
    String satPlan = pekAktif.toLowerCase().contains('pupuk') ? 'Ha' : 'Ha';
    final matNamaCtrl =
        TextEditingController(text: _defaultMaterialPekerjaan[pekAktif] ?? '');
    final matSatCtrl =
        TextEditingController(text: _defaultSatuanMaterial[pekAktif] ?? 'L');
    final dosisCtrl = TextEditingController(text: '0');

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final listBulan = _masterBlokBulanan
              .where((m) => m.bulanKey == bulanAktif && m.unit == _unit)
              .toList();

          return AlertDialog(
            title: const Text(
              'Master Blok Plan per Bulan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: TextEditingController(text: bulanAktif),
                            onChanged: (v) =>
                                setModal(() => bulanAktif = v.trim()),
                            decoration: const InputDecoration(
                              labelText: 'Bulan (YYYY-MM)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: pekAktif,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pekerjaan',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: _jenisPekerjaan
                                .map((jp) => DropdownMenuItem(
                                    value: jp,
                                    child: Text(jp,
                                        style:
                                            const TextStyle(fontSize: 12))))
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setModal(() {
                                pekAktif = v;
                                matNamaCtrl.text =
                                    _defaultMaterialPekerjaan[v] ?? '';
                                matSatCtrl.text =
                                    _defaultSatuanMaterial[v] ??
                                        (v.toLowerCase().contains('pupuk')
                                            ? 'Kg'
                                            : 'L');
                              });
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
                            controller: blokCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Kode Blok (E015)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: planCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Plan Blok ($satPlan)',
                              isDense: true,
                              border: const OutlineInputBorder(),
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
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: matNamaCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Material Plan',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: dosisCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Dosis',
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
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final kd = blokCtrl.text.trim().toUpperCase();
                              if (kd.isEmpty) return;
                              final baru = MasterBlokBulanan(
                                id: 'mb_${bulanAktif}_${_unit}_${pekAktif}_$kd',
                                bulanKey: bulanAktif.isEmpty
                                    ? _bulanKey()
                                    : bulanAktif,
                                unit: _unit,
                                pekerjaan: pekAktif,
                                kodeBlok: kd,
                                ha: pD(haCtrl.text),
                                pokok: pI(pokokCtrl.text),
                                planBlok: pD(planCtrl.text),
                                satuanPlan: satPlan,
                                namaMaterial: matNamaCtrl.text.trim().isEmpty
                                    ? 'Material'
                                    : matNamaCtrl.text.trim(),
                                satuanMaterial: matSatCtrl.text.trim().isEmpty
                                    ? 'L'
                                    : matSatCtrl.text.trim(),
                                dosis: pD(dosisCtrl.text),
                              );
                              setModal(() {
                                final idx = _masterBlokBulanan.indexWhere(
                                    (x) =>
                                        x.bulanKey == baru.bulanKey &&
                                        x.unit == baru.unit &&
                                        x.pekerjaan == baru.pekerjaan &&
                                        x.kodeBlok == baru.kodeBlok);
                                if (idx >= 0) {
                                  _masterBlokBulanan[idx] = baru;
                                } else {
                                  _masterBlokBulanan.add(baru);
                                }
                              });
                              if (mounted) setState(() {});
                              blokCtrl.clear();
                              planCtrl.clear();
                              await _saveData(showSnack: true);
                            },
                            icon: const Icon(Icons.save, size: 16),
                            label: const Text('Simpan Plan',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final targetRows = _masterBlokBulanan
                                .where((m) =>
                                    m.bulanKey == bulanAktif &&
                                    m.unit == _unit &&
                                    m.pekerjaan == pekAktif)
                                .toList();
                            int ditambah = 0;
                            setState(() {
                              for (final m in targetRows) {
                                final sudahAda = _items.any((it) =>
                                    it.pekerjaan == m.pekerjaan &&
                                    it.blok.toUpperCase() ==
                                        m.kodeBlok.toUpperCase());
                                if (sudahAda) continue;
                                final prev = _hitungKumulatifSebelumnya(
                                    pekerjaan: m.pekerjaan, blok: m.kodeBlok);
                                _items.add(
                                  MaterialBlokItem(
                                    id: '${m.pekerjaan}_${m.kodeBlok}_${DateTime.now().millisecondsSinceEpoch}_$ditambah',
                                    pekerjaan: m.pekerjaan,
                                    blok: m.kodeBlok,
                                    unit: m.unit,
                                    ha: m.ha,
                                    pokok: m.pokok,
                                    planBlok: m.planBlok,
                                    satuanPlan: m.satuanPlan,
                                    realisasiHi: 0,
                                    realisasiShi: prev['shi'] ?? 0,
                                    realisasiHiKg: 0,
                                    realisasiShiKg: prev['shiKg'] ?? 0,
                                    namaMaterial: m.namaMaterial,
                                    satuanMaterial: m.satuanMaterial,
                                    dosis: m.dosis,
                                    kebutuhanMaterial: m.kebutuhanPlan,
                                    pakaiMaterialHi: 0,
                                    pakaiMaterialShi: prev['pakaiMat'] ?? 0,
                                  ),
                                );
                                ditambah++;
                              }
                            });
                            await _saveData(showSnack: false);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '$ditambah blok plan bulan $bulanAktif dimasukkan ke hari ini.'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.playlist_add_check, size: 16),
                          label: const Text('Tarik ke Hari Ini',
                              style: TextStyle(fontSize: 11.5)),
                        ),
                      ],
                    ),
                    const Divider(),
                    ...listBulan.map((m) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                              '${m.kodeBlok} • ${m.pekerjaan} (Plan ${_fmtNum(m.planBlok)} ${m.satuanPlan})',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'Ha: ${_fmtNum(m.ha)} | Pokok: ${_fmtInt(m.pokok)} | ${m.namaMaterial} (Dosis ${_fmtNum(m.dosis)} ${m.satuanMaterial})',
                              style: const TextStyle(fontSize: 11)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 18),
                            onPressed: () async {
                              setModal(() => _masterBlokBulanan.remove(m));
                              if (mounted) setState(() {});
                              await _saveData();
                            },
                          ),
                        )),
                  ],
                ),
              ),
            ),
            actions: [
              ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup')),
            ],
          );
        },
      ),
    );
    }
    Future<void> _dialogMasterMaterial() async {
    final matNamaCtrl = TextEditingController();
    String matPekerjaan = _activePekerjaan;
    final matSatCtrl = TextEditingController(
        text: _defaultSatuanMaterial[_activePekerjaan] ?? 'L');
    final matDosisCtrl = TextEditingController(text: '0');

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) => AlertDialog(
          title: const Text(
            'Master Material & Dosis Baku',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                            value: jp,
                            child: Text(jp,
                                style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setModal(() {
                        matPekerjaan = v;
                        matSatCtrl.text = _defaultSatuanMaterial[v] ??
                            (v.toLowerCase().contains('pupuk') ? 'Kg' : 'L');
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: matNamaCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'Nama Material (Paraquat / Metil Metsulf. / Starlon / MOP)',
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
                          keyboardType: const TextInputType.numberWithOptions(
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
                        final idx = _masterMaterial.indexWhere((x) =>
                            x.nama.toLowerCase() == baru.nama.toLowerCase() &&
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
                                fontWeight: FontWeight.bold, fontSize: 12.5)),
                        subtitle: Text(
                            'Dosis Baku: ${_fmtNum(mm.dosisBaku)}${mm.satuan}',
                            style: const TextStyle(fontSize: 11)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 18),
                          onPressed: () async {
                            setModal(() => _masterMaterial.remove(mm));
                            if (mounted) setState(() {});
                            await _saveData();
                          },
                        ),
                      )),
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup')),
          ],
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
    bool autoShi = existing == null;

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

    void hitungOtomatisShi() {
      if (!autoShi) return;
      final prev = _hitungKumulatifSebelumnya(
        pekerjaan: p,
        blok: blokCtrl.text.trim(),
        excludeId: existing?.id,
      );
      final shiBaru = (prev['shi'] ?? 0) + pD(hiCtrl.text);
      final shiKgBaru = (prev['shiKg'] ?? 0) + pD(hiKgCtrl.text);
      final pakaiShiBaru = (prev['pakaiMat'] ?? 0) + pD(pakaiHiCtrl.text);
      shiCtrl.text = shiBaru.toStringAsFixed(2);
      hiKgCtrl.text = hiKgCtrl.text;
      shiKgCtrl.text = shiKgBaru.toStringAsFixed(2);
      pakaiShiCtrl.text = pakaiShiBaru.toStringAsFixed(2);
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
          title: const Text('Tambah Material (Rumus Sama)',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_masterMaterial.isNotEmpty) ...[
                  DropdownButtonFormField<MasterMaterialItem>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pilih dari Master Material',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _masterMaterial
                        .map((mm) => DropdownMenuItem(
                              value: mm,
                              child: Text(
                                  '${mm.nama} (${_fmtNum(mm.dosisBaku)} ${mm.satuan})',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                    onChanged: (mm) {
                      if (mm == null) return;
                      nCtrl.text = mm.nama;
                      sCtrl.text = mm.satuan;
                      dCtrl.text = mm.dosisBaku.toString();
                      final kebAuto = pD(planCtrl.text) * mm.dosisBaku;
                      kCtrl.text = kebAuto.toStringAsFixed(2);
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: nCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Material (Misal: Metil Metsulf. / Starlon)',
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
                        onChanged: (_) {
                          final kAuto = pD(planCtrl.text) * pD(dCtrl.text);
                          kCtrl.text = kAuto.toStringAsFixed(2);
                        },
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
                    labelText: 'Kebutuhan Material (Otomatis Plan x Dosis)',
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
                        onChanged: (_) {
                          final prev = _hitungKumulatifSebelumnya(
                            pekerjaan: p,
                            blok: blokCtrl.text.trim(),
                            namaMatTambahan: nCtrl.text.trim(),
                            excludeId: existing?.id,
                          );
                          final shiMat =
                              (prev['pakaiMatTamb'] ?? 0) + pD(phCtrl.text);
                          psCtrl.text = shiMat.toStringAsFixed(2);
                        },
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
                          labelText: 'Pakai SHI (Auto)',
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
                if (_masterBlokBulanan.isNotEmpty) ...[
                  DropdownButtonFormField<MasterBlokBulanan>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Isi Otomatis dari Master Blok Plan Bulan',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _masterBlokBulanan
                        .where((m) => m.pekerjaan == p)
                        .map((mb) => DropdownMenuItem(
                              value: mb,
                              child: Text(
                                  '${mb.kodeBlok} (${mb.bulanKey}) • Plan ${_fmtNum(mb.planBlok)} ${mb.satuanPlan}',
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
                        planCtrl.text = mb.planBlok.toString();
                        satuanPlan = mb.satuanPlan;
                        matNamaCtrl.text = mb.namaMaterial;
                        matSatCtrl.text = mb.satuanMaterial;
                        dosisCtrl.text = mb.dosis.toString();
                        hitungOtomatisKeb();
                        hitungOtomatisShi();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: blokCtrl,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setModal(hitungOtomatisShi),
                  decoration: const InputDecoration(
                    labelText: 'Kode Blok (Contoh: E015)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Unit / Kop (Contoh: BSP / Plasma BSP)',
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
                        onChanged: (_) => setModal(hitungOtomatisShi),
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
                        onChanged: (_) => setModal(() => autoShi = false),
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
                          onChanged: (_) => setModal(hitungOtomatisShi),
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
                          onChanged: (_) => setModal(() => autoShi = false),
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
                        onChanged: (_) => setModal(hitungOtomatisShi),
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
                        onChanged: (_) => setModal(() => autoShi = false),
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
                      '${m.nama} • Dosis ${_fmtNum(m.dosis)} ${m.satuan} (Keb ${_fmtNum(m.kebutuhanEfektif)})',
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
    String _susunLaporanWaProfesional() {
    final tglGaris = DateFormat('dd-MM-yyyy').format(_tanggal);
    final rows = _listByPekerjaan(_activePekerjaan);
    final isPupuk = _activePekerjaan.toLowerCase().contains('pupuk');

    final buf = StringBuffer()
      ..writeln('*LAPORAN REALISASI OPERASIONAL HARIAN*')
      ..writeln('Tanggal : *$tglGaris*')
      ..writeln('Aktivitas: *$_activePekerjaan*')
      ..writeln('Kop/Unit: *${_unit.toUpperCase()}*')
      ..writeln('──────────────────────────────');

    if (rows.isEmpty) {
      buf.writeln('Belum ada realisasi blok untuk $_activePekerjaan.');
      return buf.toString().trim();
    }

    for (final r in rows) {
      buf.writeln();
      if (isPupuk) {
        buf
          ..writeln(
              '• Blok : *${r.blok}* (Plan: ${_fmtNum(r.planBlok)} ${r.satuanPlan} | Pokok: ${_fmtInt(r.pokok)})')
          ..writeln(
              '  Realisasi HI  : ${_fmtNum(r.realisasiHi)} Ha  |  ${_fmtNum(r.realisasiHiKg)} Kg')
          ..writeln(
              '  Realisasi SHI : ${_fmtNum(r.realisasiShi)} Ha  |  ${_fmtNum(r.realisasiShiKg)} Kg')
          ..writeln('  Sisa Plan     : ${_fmtNum(r.sisaPlan)} ${r.satuanPlan}');
      } else {
        buf
          ..writeln(
              '• Blok : *${r.blok}* (${_fmtNum(r.planBlok > 0 ? r.planBlok : r.ha)} ${r.satuanPlan})')
          ..writeln('  Realisasi Hi  : ${_fmtNum(r.realisasiHi)} ${r.satuanPlan}')
          ..writeln('  Realisasi SHi : ${_fmtNum(r.realisasiShi)} ${r.satuanPlan}')
          ..writeln('  Sisa          : ${_fmtNum(r.sisaPlan)} ${r.satuanPlan}');
      }

      if (r.jumlahTk > 0) {
        buf
          ..writeln('  TK            : ${r.jumlahTk} orang')
          ..writeln(
              '  Output/TK     : ${_fmtNum(r.outputPerTk)} ${r.satuanPlan}');
      }

      final mandorVal = (r.extraValues['mandor'] ?? '').trim();
      if (mandorVal.isNotEmpty) {
        buf.writeln('  Mandor        : $mandorVal');
      }

      buf
        ..writeln('  *MATERIAL*')
        ..writeln(
            '  ${r.namaMaterial} Hi/Shi : ${_fmtNum(r.pakaiMaterialHi)} / ${_fmtNum(r.pakaiMaterialShi)} ${r.satuanMaterial}');

      for (final m in r.materialTambahan) {
        buf.writeln(
            '  ${m.nama} Hi/Shi : ${_fmtNum(m.pakaiHi)} / ${_fmtNum(m.pakaiShi)} ${m.satuan}');
      }
    }

    return buf.toString().trim();
    }
    String _susunPosterEleganWa() {
    final tglGaris = DateFormat('dd-MM-yyyy').format(_tanggal);
    final ring = _ringkasanPekerjaan(_activePekerjaan);
    final rows = _listByPekerjaan(_activePekerjaan);
    final isPupuk = _activePekerjaan.toLowerCase().contains('pupuk');
    final satMat =
        _defaultSatuanMaterial[_activePekerjaan] ?? (isPupuk ? 'Kg' : 'L');

    final buf = StringBuffer()
      ..writeln('╔══════════════════════════════╗')
      ..writeln('   *KENCANA OPS • EXECUTIVE BRIEF*')
      ..writeln('╚══════════════════════════════╝')
      ..writeln('📅 Tanggal  : *$tglGaris*')
      ..writeln('🏢 Kop/Unit : *${_unit.toUpperCase()}*')
      ..writeln('🛠️ Aktivitas: *$_activePekerjaan*')
      ..writeln('──────────────────────────────')
      ..writeln('📈 *RINGKASAN CAPAIAN*')
      ..writeln('• Plan Blok : *${_fmtNum(ring['plan'] ?? 0)}*')
      ..writeln(
          isPupuk
              ? '• Real. HI  : *${_fmtNum(ring['hi'] ?? 0)} Ha* (${_fmtNum(ring['hiKg'] ?? 0)} Kg)'
              : '• Real. HI  : *${_fmtNum(ring['hi'] ?? 0)}*')
      ..writeln(
          isPupuk
              ? '• Real. SHI : *${_fmtNum(ring['shi'] ?? 0)} Ha* (${_fmtNum(ring['shiKg'] ?? 0)} Kg)'
              : '• Real. SHI : *${_fmtNum(ring['shi'] ?? 0)}*')
      ..writeln('• Sisa Plan : *${_fmtNum(ring['sisaPlan'] ?? 0)}*')
      ..writeln('• Progres   : *${_fmtNum(ring['persen'] ?? 0, dec: 1)}%*')
      ..writeln('──────────────────────────────')
      ..writeln('🧪 *PEMAKAIAN MATERIAL*')
      ..writeln('• HI  : *${_fmtNum(ring['pakaiHi'] ?? 0)} $satMat*')
      ..writeln('• SHI : *${_fmtNum(ring['pakaiShi'] ?? 0)} $satMat*')
      ..writeln('• Sisa: *${_fmtNum(ring['sisaMaterial'] ?? 0)} $satMat*')
      ..writeln('──────────────────────────────');

    for (final r in rows) {
      buf.writeln(
          '▪ *${r.blok}* (${r.unit}) • HI ${_fmtNum(r.realisasiHi)} | SHI ${_fmtNum(r.realisasiShi)} (${_fmtNum(r.persenVsPlan, dec: 1)}%)');
    }

    buf
      ..writeln('──────────────────────────────')
      ..writeln('_Generated by Kencana Ops Daily_');
    return buf.toString().trim();
  }

  Future<void> _exportExcelProfesional() async {
    if (_isExporting) return;
    await _saveData(showSnack: false);
    setState(() => _isExporting = true);

    try {
      final excel = xls.Excel.createExcel();
      final defaultSheet = excel.getDefaultSheet();
      final sheetRing = excel['Ringkasan_SHI_vs_Plan'];
      final sheetDetail = excel['Detail_Realisasi_Material'];
      final sheetPlanBln = excel['Plan_Bulanan_Master'];
      if (defaultSheet != null &&
          defaultSheet != 'Ringkasan_SHI_vs_Plan') {
        excel.delete(defaultSheet);
      }

      final tglStr = DateFormat('dd-MM-yyyy').format(_tanggal);

      sheetRing.appendRow([
        xls.TextCellValue('KENCANA OPS - REKAP SHI VS PLAN'),
        xls.TextCellValue('Tanggal: $tglStr'),
        xls.TextCellValue('Unit: $_unit'),
      ]);
      sheetRing.appendRow([
        xls.TextCellValue('Pekerjaan'),
        xls.TextCellValue('Jumlah Blok'),
        xls.TextCellValue('Plan'),
        xls.TextCellValue('Realisasi HI'),
        xls.TextCellValue('Realisasi SHI'),
        xls.TextCellValue('Sisa Plan'),
        xls.TextCellValue('Capaian (%)'),
        xls.TextCellValue('Material Pakai HI'),
        xls.TextCellValue('Material Pakai SHI'),
        xls.TextCellValue('Sisa Material'),
      ]);

      for (final p in _jenisPekerjaan) {
        final rows = _listByPekerjaan(p);
        final ring = _ringkasanPekerjaan(p);
        sheetRing.appendRow([
          xls.TextCellValue(p),
          xls.IntCellValue(rows.length),
          xls.DoubleCellValue(ring['plan'] ?? 0),
          xls.DoubleCellValue(ring['hi'] ?? 0),
          xls.DoubleCellValue(ring['shi'] ?? 0),
          xls.DoubleCellValue(ring['sisaPlan'] ?? 0),
          xls.DoubleCellValue(ring['persen'] ?? 0),
          xls.DoubleCellValue(ring['pakaiHi'] ?? 0),
          xls.DoubleCellValue(ring['pakaiShi'] ?? 0),
          xls.DoubleCellValue(ring['sisaMaterial'] ?? 0),
        ]);
      }

      sheetDetail.appendRow([
        xls.TextCellValue('Tanggal'),
        xls.TextCellValue('Unit'),
        xls.TextCellValue('Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Ha'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Plan'),
        xls.TextCellValue('Sat Plan'),
        xls.TextCellValue('Realisasi HI'),
        xls.TextCellValue('Realisasi SHI'),
        xls.TextCellValue('Realisasi HI (Kg)'),
        xls.TextCellValue('Realisasi SHI (Kg)'),
        xls.TextCellValue('TK'),
        xls.TextCellValue('Output/TK'),
        xls.TextCellValue('Material Utama'),
        xls.TextCellValue('Dosis'),
        xls.TextCellValue('Kebutuhan'),
        xls.TextCellValue('Pakai HI'),
        xls.TextCellValue('Pakai SHI'),
        xls.TextCellValue('Sisa Material'),
        xls.TextCellValue('Satuan'),
        xls.TextCellValue('Material Tambahan'),
      ]);

      for (final r in _items) {
        final matTambStr = r.materialTambahan
            .map((m) =>
                '${m.nama} (Dosis ${_fmtNum(m.dosis)}, HI ${_fmtNum(m.pakaiHi)}, SHI ${_fmtNum(m.pakaiShi)}, Sisa ${_fmtNum(m.sisaMaterial)} ${m.satuan})')
            .join(' | ');
        sheetDetail.appendRow([
          xls.TextCellValue(tglStr),
          xls.TextCellValue(r.unit),
          xls.TextCellValue(r.pekerjaan),
          xls.TextCellValue(r.blok),
          xls.DoubleCellValue(r.ha),
          xls.IntCellValue(r.pokok),
          xls.DoubleCellValue(r.planBlok),
          xls.TextCellValue(r.satuanPlan),
          xls.DoubleCellValue(r.realisasiHi),
          xls.DoubleCellValue(r.realisasiShi),
          xls.DoubleCellValue(r.realisasiHiKg),
          xls.DoubleCellValue(r.realisasiShiKg),
          xls.IntCellValue(r.jumlahTk),
          xls.DoubleCellValue(r.outputPerTk),
          xls.TextCellValue(r.namaMaterial),
          xls.DoubleCellValue(r.dosis),
          xls.DoubleCellValue(r.kebutuhanEfektif),
          xls.DoubleCellValue(r.pakaiMaterialHi),
          xls.DoubleCellValue(r.pakaiMaterialShi),
          xls.DoubleCellValue(r.sisaMaterial),
          xls.TextCellValue(r.satuanMaterial),
          xls.TextCellValue(matTambStr),
        ]);
      }

      sheetPlanBln.appendRow([
        xls.TextCellValue('Bulan'),
        xls.TextCellValue('Unit'),
        xls.TextCellValue('Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Ha'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Plan Blok'),
        xls.TextCellValue('Sat Plan'),
        xls.TextCellValue('Material'),
        xls.TextCellValue('Dosis'),
        xls.TextCellValue('Kebutuhan Plan'),
        xls.TextCellValue('Satuan'),
      ]);

      for (final m in _masterBlokBulanan) {
        sheetPlanBln.appendRow([
          xls.TextCellValue(m.bulanKey),
          xls.TextCellValue(m.unit),
          xls.TextCellValue(m.pekerjaan),
          xls.TextCellValue(m.kodeBlok),
          xls.DoubleCellValue(m.ha),
          xls.IntCellValue(m.pokok),
          xls.DoubleCellValue(m.planBlok),
          xls.TextCellValue(m.satuanPlan),
          xls.TextCellValue(m.namaMaterial),
          xls.DoubleCellValue(m.dosis),
          xls.DoubleCellValue(m.kebutuhanPlan),
          xls.TextCellValue(m.satuanMaterial),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final fileName =
          'Rekap_Material_${_unit.replaceAll(' ', '_')}_$tglStr.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (mounted) {
        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'Rekap Profesional Material & Realisasi ($_unit - $tglStr)',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              backgroundColor: Colors.red,
              content: Text('Gagal export Excel: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
    Future<void> _tampilkanSheetLaporanWa() async {
    await _saveData(showSnack: false);
    if (!mounted) return;
    String mode = 'harian';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final teks = mode == 'harian'
              ? _susunLaporanWaProfesional()
              : _susunPosterEleganWa();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Laporan & Poster Siap Kirim Grup WA',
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
                          label: const Text('Laporan WA Hari Ini'),
                          selected: mode == 'harian',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: mode == 'harian'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) => setModal(() => mode = 'harian'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Poster Elegan WA'),
                          selected: mode == 'poster',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: mode == 'poster'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) => setModal(() => mode = 'poster'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 290),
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
                      label: const Text('Kirim Langsung ke Grup WA',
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
            Text('Plan Bulanan, SHI Otomatis, WA & Excel',
                style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Master Blok Plan Bulanan',
            onPressed: _dialogMasterBulanan,
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            tooltip: 'Master Material & Dosis',
            onPressed: _dialogMasterMaterial,
            icon: const Icon(Icons.inventory_2_outlined),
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
                            if (item.jumlahTk > 0)
                              Text(
                                'TK: ${item.jumlahTk} orang | Output/TK: ${_fmtNum(item.outputPerTk)} ${item.satuanPlan}',
                                style: const TextStyle(
                                    fontSize: 11.5, color: Colors.black87),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              'Mat (${item.namaMaterial}) Dosis ${_fmtNum(item.dosis)} | Keb ${_fmtNum(item.kebutuhanEfektif)} | Pakai HI: ${_fmtNum(item.pakaiMaterialHi)} | SHI: ${_fmtNum(item.pakaiMaterialShi)} | Sisa: ${_fmtNum(item.sisaMaterial)} ${item.satuanMaterial}',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309)),
                            ),
                            ...item.materialTambahan.map((m) => Text(
                                  '+ ${m.nama}: Dosis ${_fmtNum(m.dosis)} | Keb ${_fmtNum(m.kebutuhanEfektif)} | HI ${_fmtNum(m.pakaiHi)} | SHI ${_fmtNum(m.pakaiShi)} | Sisa ${_fmtNum(m.sisaMaterial)} ${m.satuan}',
                                  style: const TextStyle(
                                      fontSize: 11, color: Color(0xFF1D4ED8)),
                                )),
                            ...aktifKol.map((col) {
                              if (col.key == 'tk') return const SizedBox.shrink();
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
                        onPressed: _dialogMasterBulanan,
                        icon: const Icon(Icons.calendar_month, size: 18),
                        label: const Text('Plan Bulan',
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
                        onPressed: _exportExcelProfesional,
                        icon: Icon(
                            _isExporting
                                ? Icons.hourglass_top
                                : Icons.table_view_rounded,
                            size: 18),
                        label: Text(
                            _isExporting ? 'Proses...' : 'Export Excel',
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
                        onPressed: _tampilkanSheetLaporanWa,
                        icon: const Icon(Icons.campaign_rounded, size: 18),
                        label: const Text('WA & Poster',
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
