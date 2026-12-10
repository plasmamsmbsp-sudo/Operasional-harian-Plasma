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
class MasterPupukItem {
  final String id;
  final String bulanKey;
  final String afdeling;
  final String jenisPupuk;
  final String kodeBlok;
  final double rekomendasiKg;
  final double dosisPerPokok;
  final double ha;
  final int pokok;
  final double sph;

  const MasterPupukItem({
    required this.id,
    required this.bulanKey,
    required this.afdeling,
    required this.jenisPupuk,
    required this.kodeBlok,
    required this.rekomendasiKg,
    required this.dosisPerPokok,
    required this.ha,
    required this.pokok,
    required this.sph,
  });

  double get haOtomatis {
    if (sph > 0 && pokok > 0) return pokok / sph;
    return ha;
  }

  int get pokokOtomatis {
    if (pokok > 0) return pokok;
    if (sph > 0 && ha > 0) return (ha * sph).round();
    return 0;
  }

  double get rekomendasiEfektif {
    if (rekomendasiKg > 0) return rekomendasiKg;
    return pokokOtomatis * dosisPerPokok;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bulanKey': bulanKey,
        'afdeling': afdeling,
        'jenisPupuk': jenisPupuk,
        'kodeBlok': kodeBlok,
        'rekomendasiKg': rekomendasiKg,
        'dosisPerPokok': dosisPerPokok,
        'ha': ha,
        'pokok': pokok,
        'sph': sph,
      };

  factory MasterPupukItem.fromJson(Map<String, dynamic> j) =>
      MasterPupukItem(
        id: (j['id'] ?? '').toString(),
        bulanKey: (j['bulanKey'] ?? '2026-12').toString(),
        afdeling: (j['afdeling'] ?? 'Plasma BSP').toString(),
        jenisPupuk: (j['jenisPupuk'] ?? 'MOP').toString(),
        kodeBlok: (j['kodeBlok'] ?? '').toString().toUpperCase(),
        rekomendasiKg: (j['rekomendasiKg'] as num?)?.toDouble() ?? 0,
        dosisPerPokok: (j['dosisPerPokok'] as num?)?.toDouble() ?? 0,
        ha: (j['ha'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        sph: (j['sph'] as num?)?.toDouble() ?? 0,
      );
}

class MasterBlokBulanan {
  final String id;
  final String bulanKey;
  final String afdeling;
  final String kemandoran;
  final String pekerjaan;
  final String kodeBlok;
  final double luasHa;
  final int pokok;
  final double sph;
  final double planBlok;
  final String satuanPlan;
  final String namaMaterial;
  final String satuanMaterial;
  final double dosis;
  final List<MaterialTambahanItem> materialTambahan;

  const MasterBlokBulanan({
    required this.id,
    required this.bulanKey,
    required this.afdeling,
    this.kemandoran = '',
    required this.pekerjaan,
    required this.kodeBlok,
    required this.luasHa,
    this.pokok = 0,
    this.sph = 0,
    required this.planBlok,
    required this.satuanPlan,
    required this.namaMaterial,
    required this.satuanMaterial,
    required this.dosis,
    this.materialTambahan = const [],
  });

  double get luasEfektif =>
      luasHa > 0 ? luasHa : ((sph > 0 && pokok > 0) ? (pokok / sph) : planBlok);

  double get kebutuhanPlan => planBlok * dosis;

  Map<String, dynamic> toJson() => {
        'id': id,
        'bulanKey': bulanKey,
        'afdeling': afdeling,
        'kemandoran': kemandoran,
        'pekerjaan': pekerjaan,
        'kodeBlok': kodeBlok,
        'luasHa': luasHa,
        'pokok': pokok,
        'sph': sph,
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
        afdeling: (j['afdeling'] ?? 'Plasma BSP').toString(),
        kemandoran: (j['kemandoran'] ?? '').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        kodeBlok: (j['kodeBlok'] ?? '').toString().toUpperCase(),
        luasHa: (j['luasHa'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        sph: (j['sph'] as num?)?.toDouble() ?? 0,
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
class MaterialBlokItem {
  final String id;
  final String tanggal;
  final String afdeling;
  final String kemandoran;
  final String pekerjaan;
  final String blok;
  final double luasHa;
  final int pokok;
  final double sph;
  final double planBlok;
  final String satuanPlan;
  final double realisasiHi;
  final double realisasiShi;
  final double realisasiHiKg;
  final double realisasiShiKg;
  final int realisasiPokokHi;
  final int realisasiPokokShi;
  final double realisasiHaPupukHi;
  final double realisasiHaPupukShi;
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
    this.tanggal = '',
    required this.afdeling,
    this.kemandoran = '',
    required this.pekerjaan,
    required this.blok,
    required this.luasHa,
    this.pokok = 0,
    this.sph = 0,
    required this.planBlok,
    required this.satuanPlan,
    required this.realisasiHi,
    required this.realisasiShi,
    this.realisasiHiKg = 0,
    this.realisasiShiKg = 0,
    this.realisasiPokokHi = 0,
    this.realisasiPokokShi = 0,
    this.realisasiHaPupukHi = 0,
    this.realisasiHaPupukShi = 0,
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

  double get luasEfektif {
    if (luasHa > 0) return luasHa;
    if (sph > 0 && pokok > 0) return pokok / sph;
    return planBlok;
  }

  double get kebutuhanEfektif =>
      kebutuhanMaterial > 0 ? kebutuhanMaterial : (planBlok * dosis);

  double get totalPakaiMaterial => pakaiMaterialHi + pakaiMaterialShi;

  double get sisaMaterial =>
      (kebutuhanEfektif - totalPakaiMaterial) < 0
          ? 0
          : (kebutuhanEfektif - totalPakaiMaterial);

  double get sisaHa {
    if (isPemupukan) {
      final acuanHa = luasEfektif > 0 ? luasEfektif : planBlok;
      final diff = acuanHa - realisasiHaPupukShi;
      return diff < 0 ? 0 : diff;
    }
    final acuan = planBlok > 0 ? planBlok : luasEfektif;
    final diff = acuan - realisasiShi;
    return diff < 0 ? 0 : diff;
  }

  double get sisaPlan => sisaHa;

  double get persenVsPlan {
    final acuan = isPemupukan
        ? (planBlok > 0 ? planBlok : luasEfektif)
        : (planBlok > 0 ? planBlok : luasEfektif);
    if (acuan <= 0) return 0;
    final capai = isPemupukan ? realisasiShiKg : realisasiShi;
    return (capai / acuan) * 100;
  }

  int get jumlahTk {
    final raw = (extraValues['tk'] ?? '').replaceAll(',', '.').trim();
    return int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  double get outputPerTk {
    if (jumlahTk <= 0) return 0;
    final out = isPemupukan ? realisasiHaPupukHi : realisasiHi;
    return out / jumlahTk;
  }

  MaterialBlokItem copyWith({
    String? tanggal,
    String? afdeling,
    String? kemandoran,
    String? pekerjaan,
    String? blok,
    double? luasHa,
    int? pokok,
    double? sph,
    double? planBlok,
    String? satuanPlan,
    double? realisasiHi,
    double? realisasiShi,
    double? realisasiHiKg,
    double? realisasiShiKg,
    int? realisasiPokokHi,
    int? realisasiPokokShi,
    double? realisasiHaPupukHi,
    double? realisasiHaPupukShi,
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
        tanggal: tanggal ?? this.tanggal,
        afdeling: afdeling ?? this.afdeling,
        kemandoran: kemandoran ?? this.kemandoran,
        pekerjaan: pekerjaan ?? this.pekerjaan,
        blok: blok ?? this.blok,
        luasHa: luasHa ?? this.luasHa,
        pokok: pokok ?? this.pokok,
        sph: sph ?? this.sph,
        planBlok: planBlok ?? this.planBlok,
        satuanPlan: satuanPlan ?? this.satuanPlan,
        realisasiHi: realisasiHi ?? this.realisasiHi,
        realisasiShi: realisasiShi ?? this.realisasiShi,
        realisasiHiKg: realisasiHiKg ?? this.realisasiHiKg,
        realisasiShiKg: realisasiShiKg ?? this.realisasiShiKg,
        realisasiPokokHi: realisasiPokokHi ?? this.realisasiPokokHi,
        realisasiPokokShi: realisasiPokokShi ?? this.realisasiPokokShi,
        realisasiHaPupukHi: realisasiHaPupukHi ?? this.realisasiHaPupukHi,
        realisasiHaPupukShi: realisasiHaPupukShi ?? this.realisasiHaPupukShi,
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
        'tanggal': tanggal,
        'afdeling': afdeling,
        'kemandoran': kemandoran,
        'pekerjaan': pekerjaan,
        'blok': blok,
        'luasHa': luasHa,
        'pokok': pokok,
        'sph': sph,
        'planBlok': planBlok,
        'satuanPlan': satuanPlan,
        'realisasiHi': realisasiHi,
        'realisasiShi': realisasiShi,
        'realisasiHiKg': realisasiHiKg,
        'realisasiShiKg': realisasiShiKg,
        'realisasiPokokHi': realisasiPokokHi,
        'realisasiPokokShi': realisasiPokokShi,
        'realisasiHaPupukHi': realisasiHaPupukHi,
        'realisasiHaPupukShi': realisasiHaPupukShi,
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
        tanggal: (j['tanggal'] ?? '').toString(),
        afdeling: (j['afdeling'] ?? 'Plasma BSP').toString(),
        kemandoran: (j['kemandoran'] ?? '').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        blok: (j['blok'] ?? '').toString().toUpperCase(),
        luasHa: (j['luasHa'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        sph: (j['sph'] as num?)?.toDouble() ?? 0,
        planBlok: (j['planBlok'] as num?)?.toDouble() ?? 0,
        satuanPlan: (j['satuanPlan'] ?? 'Ha').toString(),
        realisasiHi: (j['realisasiHi'] as num?)?.toDouble() ?? 0,
        realisasiShi: (j['realisasiShi'] as num?)?.toDouble() ?? 0,
        realisasiHiKg: (j['realisasiHiKg'] as num?)?.toDouble() ?? 0,
        realisasiShiKg: (j['realisasiShiKg'] as num?)?.toDouble() ?? 0,
        realisasiPokokHi: (j['realisasiPokokHi'] as num?)?.toInt() ?? 0,
        realisasiPokokShi: (j['realisasiPokokShi'] as num?)?.toInt() ?? 0,
        realisasiHaPupukHi: (j['realisasiHaPupukHi'] as num?)?.toDouble() ?? 0,
        realisasiHaPupukShi: (j['realisasiHaPupukShi'] as num?)?.toDouble() ?? 0,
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
  static const String _storageKey = 'kencana_ops_material_work_v4';

  DateTime _tanggal = DateTime.now();
  DateTime _jamNow = DateTime.now();
  Timer? _timer;

  String _afdeling = 'Plasma BSP';
  String _kemandoran = 'Kemandoran 1';
  List<String> _afdelingList = [
    'Plasma BSP',
    'Plasma MSM',
    'KOP. BSP',
    'KOP. MSM',
    'PT. STN',
  ];

  final List<String> _jenisPekerjaan = [
    'Chemis Gawangan',
    'Chemis CPT',
    'Oles Anak Kayu',
    'Pemupukan',
  ];

  String _activePekerjaan = 'Chemis Gawangan';
  bool _isLoading = true;
  bool _isExporting = false;

  Map<String, dynamic> _allByUnitDate = {};
  List<MasterBlokBulanan> _masterBlokBulanan = [];
  List<MasterPupukItem> _masterPupuk = [];
  List<MaterialBlokItem> _items = [];

  Map<String, String> _defaultMaterialPekerjaan = {
    'Chemis Gawangan': 'Paraquat',
    'Chemis CPT': 'Glifosat',
    'Oles Anak Kayu': 'Triclopyr',
    'Pemupukan': 'MOP',
  };

  Map<String, String> _defaultSatuanMaterial = {
    'Chemis Gawangan': 'L',
    'Chemis CPT': 'L',
    'Oles Anak Kayu': 'L',
    'Pemupukan': 'Kg',
  };

  List<MaterialKolomDef> _kolomTambahan = [
    const MaterialKolomDef(
        key: 'tk', label: 'TK (Orang)', isNumeric: true, enabled: true),
  ];

  @override
  void initState() {
    super.initState();
    if ((widget.initialUnit ?? '').trim().isNotEmpty) {
      _afdeling = widget.initialUnit!.trim();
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

  String _tglKey([DateTime? d]) => DateFormat('yyyy-MM-dd').format(d ?? _tanggal);
  String _bulanKey([DateTime? d]) => DateFormat('yyyy-MM').format(d ?? _tanggal);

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
    int prevPokokShi = 0;
    double prevHaPupukShi = 0;
    double prevPakaiMat = 0;
    double prevPakaiMatTamb = 0;

    _allByUnitDate.forEach((key, val) {
      final parts = key.toString().split('|');
      if (parts.length != 2) return;
      final kUnit = parts[0];
      final kTgl = parts[1];
      if (kUnit != _afdeling) return;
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
        prevPokokShi += it.realisasiPokokHi;
        prevHaPupukShi += it.realisasiHaPupukHi;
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
      'pokokShi': prevPokokShi.toDouble(),
      'haPupukShi': prevHaPupukShi,
      'pakaiMat': prevPakaiMat,
      'pakaiMatTamb': prevPakaiMatTamb,
    };
  }

  Map<String, double> _ringkasanPekerjaan(String pekerjaan) {
    final rows = _listByPekerjaan(pekerjaan);
    double luas = 0,
        pokok = 0,
        plan = 0,
        hi = 0,
        shi = 0,
        sisaHa = 0,
        hiKg = 0,
        shiKg = 0,
        pokokHi = 0,
        pokokShi = 0,
        haPupukHi = 0,
        haPupukShi = 0,
        keb = 0,
        pakaiHi = 0,
        pakaiShi = 0,
        sisaMat = 0;

    for (final r in rows) {
      luas += r.luasEfektif;
      pokok += r.pokok.toDouble();
      plan += r.planBlok > 0 ? r.planBlok : r.luasEfektif;
      hi += r.realisasiHi;
      shi += r.realisasiShi;
      sisaHa += r.sisaHa;
      hiKg += r.realisasiHiKg;
      shiKg += r.realisasiShiKg;
      pokokHi += r.realisasiPokokHi.toDouble();
      pokokShi += r.realisasiPokokShi.toDouble();
      haPupukHi += r.realisasiHaPupukHi;
      haPupukShi += r.realisasiHaPupukShi;
      keb += r.kebutuhanEfektif;
      pakaiHi += r.pakaiMaterialHi;
      pakaiShi += r.pakaiMaterialShi;
      sisaMat += r.sisaMaterial;
    }

    final isPupuk = pekerjaan.toLowerCase().contains('pupuk');
    final acuan = plan > 0 ? plan : luas;
    final capai = isPupuk ? shiKg : shi;
    final pct = acuan > 0 ? ((capai / acuan) * 100) : 0.0;

    return {
      'luas': luas,
      'pokok': pokok,
      'plan': plan,
      'hi': hi,
      'shi': shi,
      'sisaHa': sisaHa,
      'hiKg': hiKg,
      'shiKg': shiKg,
      'pokokHi': pokokHi,
      'pokokShi': pokokShi,
      'haPupukHi': haPupukHi,
      'haPupukShi': haPupukShi,
      'kebutuhan': keb,
      'pakaiHi': pakaiHi,
      'pakaiShi': pakaiShi,
      'totalPakai': pakaiHi + pakaiShi,
      'sisaMaterial': sisaMat,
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
        if (root['afdelingList'] is List) {
          final aList = (root['afdelingList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList();
          if (aList.isNotEmpty) _afdelingList = aList;
        }
        if (root['afdeling'] is String &&
            (root['afdeling'] as String).trim().isNotEmpty &&
            widget.initialUnit == null) {
          _afdeling = (root['afdeling'] as String).trim();
        }
        if (root['kemandoran'] is String &&
            (root['kemandoran'] as String).trim().isNotEmpty) {
          _kemandoran = (root['kemandoran'] as String).trim();
        }
        if (!_afdelingList.contains(_afdeling)) _afdelingList.add(_afdeling);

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
        if (root['masterPupuk'] is List) {
          _masterPupuk = (root['masterPupuk'] as List)
              .whereType()
              .map((e) =>
                  MasterPupukItem.fromJson(Map<String, dynamic>.from(e)))
              .where((e) => e.kodeBlok.isNotEmpty)
              .toList();
        }
        if (root['byUnitDate'] is Map) {
          _allByUnitDate =
              Map<String, dynamic>.from(root['byUnitDate'] as Map);
          final keyUD = '$_afdeling|${_tglKey()}';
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
    _allByUnitDate['$_afdeling|${_tglKey()}'] =
        _items.map((e) => e.toJson()).toList();

    final root = <String, dynamic>{
      'afdeling': _afdeling,
      'kemandoran': _kemandoran,
      'afdelingList': _afdelingList,
      'defaultMaterial': _defaultMaterialPekerjaan,
      'defaultSatuanMaterial': _defaultSatuanMaterial,
      'kolomTambahan': _kolomTambahan.map((e) => e.toJson()).toList(),
      'masterBlokBulanan': _masterBlokBulanan.map((e) => e.toJson()).toList(),
      'masterPupuk': _masterPupuk.map((e) => e.toJson()).toList(),
      'byUnitDate': _allByUnitDate,
    };

    await prefs.setString(_storageKey, jsonEncode(root));
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF065F46),
          content: Text('Data realisasi & master tersimpan.'),
        ),
      );
    }
  }
    Future<void> _dialogMasterPupuk() async {
    String bulanAktif = _bulanKey();
    final jenisCtrl = TextEditingController(text: 'MOP');
    final blokCtrl = TextEditingController();
    final rekKgCtrl = TextEditingController();
    final dosisPkkCtrl = TextEditingController();
    final haCtrl = TextEditingController();
    final pokokCtrl = TextEditingController();
    final sphCtrl = TextEditingController(text: '136');

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    void hitungHaDariPokokSph(StateSetter setModal) {
      final pkk = pI(pokokCtrl.text);
      final sph = pD(sphCtrl.text);
      if (pkk > 0 && sph > 0) {
        haCtrl.text = (pkk / sph).toStringAsFixed(2);
      }
      final dPkk = pD(dosisPkkCtrl.text);
      if (pkk > 0 && dPkk > 0 && rekKgCtrl.text.trim().isEmpty) {
        rekKgCtrl.text = (pkk * dPkk).toStringAsFixed(2);
      }
      setModal(() {});
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final listPupuk = _masterPupuk
              .where((m) => m.bulanKey == bulanAktif && m.afdeling == _afdeling)
              .toList();

          return AlertDialog(
            title: const Text(
              'Master Pupuk (Auto Ha / Pokok / SPH)',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                          child: TextField(
                            controller: blokCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Blok',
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
                            controller: jenisCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Jenis Pupuk (MOP / NPK / Dolomit)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 96,
                          child: TextField(
                            controller: sphCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => hitungHaDariPokokSph(setModal),
                            decoration: const InputDecoration(
                              labelText: 'SPH',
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
                            controller: pokokCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => hitungHaDariPokokSph(setModal),
                            decoration: const InputDecoration(
                              labelText: 'Pokok',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: haCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Ha (Auto Pokok/SPH)',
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
                            controller: dosisPkkCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => hitungHaDariPokokSph(setModal),
                            decoration: const InputDecoration(
                              labelText: 'Dosis / Pokok (Kg)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: rekKgCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Rekomendasi (Kg)',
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
                        final sphVal = pD(sphCtrl.text);
                        final pkkVal = pI(pokokCtrl.text);
                        final haVal = haCtrl.text.trim().isEmpty
                            ? ((sphVal > 0 && pkkVal > 0)
                                ? (pkkVal / sphVal)
                                : 0.0)
                            : pD(haCtrl.text);
                        final dPkkVal = pD(dosisPkkCtrl.text);
                        final rekVal = rekKgCtrl.text.trim().isEmpty
                            ? (pkkVal * dPkkVal)
                            : pD(rekKgCtrl.text);

                        final baru = MasterPupukItem(
                          id: 'mp_${bulanAktif}_${_afdeling}_${kd}_${jenisCtrl.text.trim()}',
                          bulanKey:
                              bulanAktif.isEmpty ? _bulanKey() : bulanAktif,
                          afdeling: _afdeling,
                          jenisPupuk: jenisCtrl.text.trim().isEmpty
                              ? 'Pupuk'
                              : jenisCtrl.text.trim(),
                          kodeBlok: kd,
                          rekomendasiKg: rekVal,
                          dosisPerPokok: dPkkVal,
                          ha: haVal,
                          pokok: pkkVal,
                          sph: sphVal,
                        );
                        setModal(() {
                          final idx = _masterPupuk.indexWhere((x) =>
                              x.bulanKey == baru.bulanKey &&
                              x.afdeling == baru.afdeling &&
                              x.kodeBlok == baru.kodeBlok &&
                              x.jenisPupuk.toLowerCase() ==
                                  baru.jenisPupuk.toLowerCase());
                          if (idx >= 0) {
                            _masterPupuk[idx] = baru;
                          } else {
                            _masterPupuk.add(baru);
                          }
                        });
                        if (mounted) setState(() {});
                        blokCtrl.clear();
                        pokokCtrl.clear();
                        haCtrl.clear();
                        rekKgCtrl.clear();
                        await _saveData(showSnack: true);
                      },
                      icon: const Icon(Icons.save, size: 16),
                      label: const Text('Simpan Master Pupuk'),
                    ),
                    const Divider(),
                    ...listPupuk.map((m) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                              '${m.kodeBlok} • ${m.jenisPupuk} (${_fmtNum(m.haOtomatis)} Ha | ${_fmtInt(m.pokokOtomatis)} Pkk)',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'SPH: ${_fmtNum(m.sph, dec: 0)} | Dosis/Pkk: ${_fmtNum(m.dosisPerPokok)} Kg | Rek: ${_fmtNum(m.rekomendasiEfektif)} Kg',
                              style: const TextStyle(fontSize: 11)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 18),
                            onPressed: () async {
                              setModal(() => _masterPupuk.remove(m));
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
    Future<void> _dialogMasterBulanan() async {
    String bulanAktif = _bulanKey();
    String pekAktif = _activePekerjaan;
    final kemCtrl = TextEditingController(text: _kemandoran);
    final blokCtrl = TextEditingController();
    final luasCtrl = TextEditingController();
    final pokokCtrl = TextEditingController(text: '0');
    final sphCtrl = TextEditingController(text: '136');
    final planCtrl = TextEditingController();
    final matNamaCtrl =
        TextEditingController(text: _defaultMaterialPekerjaan[pekAktif] ?? '');
    final matSatCtrl =
        TextEditingController(text: _defaultSatuanMaterial[pekAktif] ?? 'L');
    final dosisCtrl = TextEditingController(text: '0');

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    void hitungTurunan(StateSetter setModal) {
      final pkk = pI(pokokCtrl.text);
      final sph = pD(sphCtrl.text);
      if (pkk > 0 && sph > 0 && luasCtrl.text.trim().isEmpty) {
        luasCtrl.text = (pkk / sph).toStringAsFixed(2);
      }
      if (planCtrl.text.trim().isEmpty) {
        if (pekAktif.toLowerCase().contains('pupuk')) {
          final d = pD(dosisCtrl.text);
          if (pkk > 0 && d > 0) {
            planCtrl.text = (pkk * d).toStringAsFixed(2);
          }
        } else if (luasCtrl.text.trim().isNotEmpty) {
          planCtrl.text = luasCtrl.text.trim();
        }
      }
      setModal(() {});
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final listBulan = _masterBlokBulanan
              .where((m) => m.bulanKey == bulanAktif && m.afdeling == _afdeling)
              .toList();

          return AlertDialog(
            title: const Text(
              'Master Plan Bulanan (Semua Item)',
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
                          child: TextField(
                            controller: kemCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Kemandoran',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: pekAktif,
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
                          pekAktif = v;
                          matNamaCtrl.text =
                              _defaultMaterialPekerjaan[v] ?? '';
                          matSatCtrl.text = _defaultSatuanMaterial[v] ??
                              (v.toLowerCase().contains('pupuk')
                                  ? 'Kg'
                                  : 'L');
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: blokCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Kode Blok',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: luasCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => hitungTurunan(setModal),
                            decoration: const InputDecoration(
                              labelText: 'Luas (Ha)',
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
                            controller: pokokCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => hitungTurunan(setModal),
                            decoration: const InputDecoration(
                              labelText: 'Pokok',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: sphCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => hitungTurunan(setModal),
                            decoration: const InputDecoration(
                              labelText: 'SPH',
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
                              labelText: 'Material / Jenis Pupuk',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 92,
                          child: TextField(
                            controller: dosisCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => hitungTurunan(setModal),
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
                    TextField(
                      controller: planCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: pekAktif.toLowerCase().contains('pupuk')
                            ? 'Plan Rekomendasi Pupuk (Kg)'
                            : 'Plan Blok (Ha)',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final kd = blokCtrl.text.trim().toUpperCase();
                              if (kd.isEmpty) return;
                              final isPup =
                                  pekAktif.toLowerCase().contains('pupuk');
                              final pkkVal = pI(pokokCtrl.text);
                              final sphVal = pD(sphCtrl.text);
                              final haVal = luasCtrl.text.trim().isEmpty
                                  ? ((pkkVal > 0 && sphVal > 0)
                                      ? (pkkVal / sphVal)
                                      : 0.0)
                                  : pD(luasCtrl.text);
                              final planVal = planCtrl.text.trim().isEmpty
                                  ? (isPup
                                      ? (pkkVal * pD(dosisCtrl.text))
                                      : haVal)
                                  : pD(planCtrl.text);

                              final baru = MasterBlokBulanan(
                                id: 'mb_${bulanAktif}_${_afdeling}_${pekAktif}_$kd',
                                bulanKey: bulanAktif.isEmpty
                                    ? _bulanKey()
                                    : bulanAktif,
                                afdeling: _afdeling,
                                kemandoran: kemCtrl.text.trim(),
                                pekerjaan: pekAktif,
                                kodeBlok: kd,
                                luasHa: haVal,
                                pokok: pkkVal,
                                sph: sphVal,
                                planBlok: planVal,
                                satuanPlan: isPup ? 'Kg' : 'Ha',
                                namaMaterial: matNamaCtrl.text.trim().isEmpty
                                    ? 'Material'
                                    : matNamaCtrl.text.trim(),
                                satuanMaterial: isPup ? 'Kg' : 'L',
                                dosis: pD(dosisCtrl.text),
                              );

                              setModal(() {
                                final idx = _masterBlokBulanan.indexWhere(
                                    (x) =>
                                        x.bulanKey == baru.bulanKey &&
                                        x.afdeling == baru.afdeling &&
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
                              luasCtrl.clear();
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
                                    m.afdeling == _afdeling &&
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
                                final isPup =
                                    m.pekerjaan.toLowerCase().contains('pupuk');
                                _items.add(
                                  MaterialBlokItem(
                                    id: '${m.pekerjaan}_${m.kodeBlok}_${DateTime.now().millisecondsSinceEpoch}_$ditambah',
                                    tanggal: _tglKey(),
                                    afdeling: m.afdeling,
                                    kemandoran: m.kemandoran.isNotEmpty
                                        ? m.kemandoran
                                        : _kemandoran,
                                    pekerjaan: m.pekerjaan,
                                    blok: m.kodeBlok,
                                    luasHa: m.luasEfektif,
                                    pokok: m.pokok,
                                    sph: m.sph,
                                    planBlok: m.planBlok,
                                    satuanPlan: m.satuanPlan,
                                    realisasiHi: 0,
                                    realisasiShi: prev['shi'] ?? 0,
                                    realisasiHiKg: 0,
                                    realisasiShiKg: prev['shiKg'] ?? 0,
                                    realisasiPokokHi: 0,
                                    realisasiPokokShi:
                                        (prev['pokokShi'] ?? 0).round(),
                                    realisasiHaPupukHi: 0,
                                    realisasiHaPupukShi:
                                        prev['haPupukShi'] ?? 0,
                                    namaMaterial: m.namaMaterial,
                                    satuanMaterial: m.satuanMaterial,
                                    dosis: m.dosis,
                                    kebutuhanMaterial:
                                        isPup ? m.planBlok : m.kebutuhanPlan,
                                    pakaiMaterialHi: 0,
                                    pakaiMaterialShi: prev['pakaiMat'] ?? 0,
                                    materialTambahan: m.materialTambahan,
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
                                      '$ditambah blok plan bulan$bulanAktif ditarik ke realisasi hari ini.'),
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
                              '${m.kodeBlok} •${m.pekerjaan} (Plan ${_fmtNum(m.planBlok)}${m.satuanPlan})',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'Ha: ${_fmtNum(m.luasEfektif)} \vert{} Pokok:${_fmtInt(m.pokok)} | ${m.namaMaterial} (Dosis${_fmtNum(m.dosis)})',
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
    Future<void> _dialogFormBlok({MaterialBlokItem? existing}) async {
    String p = existing?.pekerjaan ?? _activePekerjaan;
    bool isPupuk = p.toLowerCase().contains('pupuk');

    final tglCtrl = TextEditingController(
      text: (existing?.tanggal ?? '').isNotEmpty
          ? existing!.tanggal
          : DateFormat('dd-MM-yyyy').format(_tanggal),
    );
    final afdCtrl = TextEditingController(text: existing?.afdeling ?? _afdeling);
    final kemCtrl = TextEditingController(
        text: (existing?.kemandoran ?? '').isNotEmpty
            ? existing!.kemandoran
            : _kemandoran);
    final blokCtrl = TextEditingController(text: existing?.blok ?? '');
    final luasCtrl = TextEditingController(
        text: existing != null ? existing.luasHa.toString() : '');
    final pokokCtrl = TextEditingController(
        text: existing != null ? existing.pokok.toString() : '0');
    final sphCtrl = TextEditingController(
        text: existing != null && existing.sph > 0
            ? existing.sph.toString()
            : '136');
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
    final hiPkkCtrl = TextEditingController(
        text: existing != null ? existing.realisasiPokokHi.toString() : '0');
    final shiPkkCtrl = TextEditingController(
        text: existing != null ? existing.realisasiPokokShi.toString() : '0');
    final hiHaPupukCtrl = TextEditingController(
        text: existing != null ? existing.realisasiHaPupukHi.toString() : '0');
    final shiHaPupukCtrl = TextEditingController(
        text: existing != null ? existing.realisasiHaPupukShi.toString() : '0');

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

    void sinkronOtomatis() {
      isPupuk = p.toLowerCase().contains('pupuk');
      final pkk = pI(pokokCtrl.text);
      final sph = pD(sphCtrl.text);
      if (pkk > 0 && sph > 0 && luasCtrl.text.trim().isEmpty) {
        luasCtrl.text = (pkk / sph).toStringAsFixed(2);
      }

      if (autoKeb) {
        if (isPupuk) {
          final dPkk = pD(dosisCtrl.text);
          if (planCtrl.text.trim().isEmpty && pkk > 0 && dPkk > 0) {
            planCtrl.text = (pkk * dPkk).toStringAsFixed(2);
          }
          kebCtrl.text = pD(planCtrl.text).toStringAsFixed(2);
        } else {
          final acuan = pD(planCtrl.text) > 0
              ? pD(planCtrl.text)
              : pD(luasCtrl.text);
          kebCtrl.text = (acuan * pD(dosisCtrl.text)).toStringAsFixed(2);
        }
      }

      if (autoShi) {
        final prev = _hitungKumulatifSebelumnya(
          pekerjaan: p,
          blok: blokCtrl.text.trim(),
          excludeId: existing?.id,
        );
        final hiVal = pD(hiCtrl.text);
        final shiVal = (prev['shi'] ?? 0) + hiVal;
        shiCtrl.text = shiVal.toStringAsFixed(2);

        final hiKgVal = pD(hiKgCtrl.text);
        final shiKgVal = (prev['shiKg'] ?? 0) + hiKgVal;
        hiKgCtrl.text = hiKgVal.toStringAsFixed(2);
        shiKgCtrl.text = shiKgVal.toStringAsFixed(2);

        final hiPkkVal = pI(hiPkkCtrl.text);
        final shiPkkVal = ((prev['pokokShi'] ?? 0).round()) + hiPkkVal;
        shiPkkCtrl.text = shiPkkVal.toString();

        // Otomatis Realisasi Ha pupuk dari Pokok HI / SPH atau proporsi Kg
        double haHiPupuk = pD(hiHaPupukCtrl.text);
        if (haHiPupuk == 0) {
          if (hiPkkVal > 0 && sph > 0) {
            haHiPupuk = hiPkkVal / sph;
          } else if (hiKgVal > 0 && pD(planCtrl.text) > 0 && pD(luasCtrl.text) > 0) {
            haHiPupuk = (hiKgVal / pD(planCtrl.text)) * pD(luasCtrl.text);
          }
        }
        final shiHaPupuk = (prev['haPupukShi'] ?? 0) + haHiPupuk;
        hiHaPupukCtrl.text = haHiPupuk.toStringAsFixed(2);
        shiHaPupukCtrl.text = shiHaPupuk.toStringAsFixed(2);

        final pakaiShiVal = (prev['pakaiMat'] ?? 0) + pD(pakaiHiCtrl.text);
        pakaiShiCtrl.text = pakaiShiVal.toStringAsFixed(2);
      }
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
                if (_masterBlokBulanan
                    .any((m) => m.materialTambahan.isNotEmpty)) ...[
                  TextField(
                    controller: nCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'Nama Material (Metil Metsulf. / Starlon / Borate)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ] else ...[
                  TextField(
                    controller: nCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'Nama Material (Metil Metsulf. / Starlon / Borate)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: dCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) {
                          final acuan = pD(planCtrl.text) > 0
                              ? pD(planCtrl.text)
                              : pD(luasCtrl.text);
                          kCtrl.text =
                              (acuan * pD(dCtrl.text)).toStringAsFixed(2);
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
                    labelText: 'Kebutuhan Material',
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
      final acuan =
          pD(planCtrl.text) > 0 ? pD(planCtrl.text) : pD(luasCtrl.text);
      final kVal =
          kCtrl.text.trim().isEmpty ? (acuan * dVal) : pD(kCtrl.text);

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
        builder: (innerCtx, setModal) {
          final luasVal = pD(luasCtrl.text);
          final shiVal = isPupuk ? pD(shiHaPupukCtrl.text) : pD(shiCtrl.text);
          final sisaHaAuto =
              (luasVal - shiVal) < 0 ? 0.0 : (luasVal - shiVal);

          return AlertDialog(
            title: Text(
              existing == null
                  ? 'Input Realisasi Harian — $p'
                  : 'Edit Realisasi ${existing.blok} ($p)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: p,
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
                        p = v;
                        isPupuk = v.toLowerCase().contains('pupuk');
                        matNamaCtrl.text =
                            _defaultMaterialPekerjaan[v] ?? 'Material';
                        matSatCtrl.text = _defaultSatuanMaterial[v] ??
                            (isPupuk ? 'Kg' : 'L');
                        sinkronOtomatis();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: tglCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Tanggal',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: afdCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Afdeling',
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
                          controller: kemCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Kemandoran',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: blokCtrl,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (_) => setModal(sinkronOtomatis),
                          decoration: const InputDecoration(
                            labelText: 'Blok (Contoh: E015)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_masterBlokBulanan.any((m) => m.pekerjaan == p)) ...[
                    DropdownButtonFormField<MasterBlokBulanan>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Ambil dari Master Plan Bulanan',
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
                          afdCtrl.text = mb.afdeling;
                          if (mb.kemandoran.isNotEmpty) {
                            kemCtrl.text = mb.kemandoran;
                          }
                          luasCtrl.text = mb.luasEfektif.toString();
                          pokokCtrl.text = mb.pokok.toString();
                          if (mb.sph > 0) sphCtrl.text = mb.sph.toString();
                          planCtrl.text = mb.planBlok.toString();
                          matNamaCtrl.text = mb.namaMaterial;
                          matSatCtrl.text = mb.satuanMaterial;
                          dosisCtrl.text = mb.dosis.toString();
                          extraMatList
                            ..clear()
                            ..addAll(mb.materialTambahan);
                          sinkronOtomatis();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (isPupuk && _masterPupuk.isNotEmpty) ...[
                    DropdownButtonFormField<MasterPupukItem>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Ambil dari Master Pupuk (SPH/Ha/Pokok)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: _masterPupuk
                          .map((mp) => DropdownMenuItem(
                                value: mp,
                                child: Text(
                                    '${mp.kodeBlok} • ${mp.jenisPupuk} (${_fmtNum(mp.haOtomatis)} Ha | ${_fmtInt(mp.pokokOtomatis)} Pkk)',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12)),
                              ))
                          .toList(),
                      onChanged: (mp) {
                        if (mp == null) return;
                        setModal(() {
                          blokCtrl.text = mp.kodeBlok;
                          afdCtrl.text = mp.afdeling;
                          pokokCtrl.text = mp.pokokOtomatis.toString();
                          sphCtrl.text = mp.sph.toString();
                          luasCtrl.text = mp.haOtomatis.toStringAsFixed(2);
                          matNamaCtrl.text = mp.jenisPupuk;
                          matSatCtrl.text = 'Kg';
                          dosisCtrl.text = mp.dosisPerPokok.toString();
                          planCtrl.text =
                              mp.rekomendasiEfektif.toStringAsFixed(2);
                          sinkronOtomatis();
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: luasCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setModal(sinkronOtomatis),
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
                          controller: planCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setModal(sinkronOtomatis),
                          decoration: InputDecoration(
                            labelText: isPupuk
                                ? 'Rekomendasi Pupuk (Kg)'
                                : 'Plan Blok (Ha)',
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
                            controller: pokokCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setModal(sinkronOtomatis),
                            decoration: const InputDecoration(
                              labelText: 'Jumlah Pokok',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 92,
                          child: TextField(
                            controller: sphCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModal(sinkronOtomatis),
                            decoration: const InputDecoration(
                              labelText: 'SPH',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (!isPupuk) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: hiCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModal(sinkronOtomatis),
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
                            onChanged: (_) =>
                                setModal(() => autoShi = false),
                            decoration: const InputDecoration(
                              labelText: 'Realisasi SHI (Ha)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: hiKgCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModal(sinkronOtomatis),
                            decoration: const InputDecoration(
                              labelText: 'Realisasi Kg HI',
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
                            onChanged: (_) =>
                                setModal(() => autoShi = false),
                            decoration: const InputDecoration(
                              labelText: 'Realisasi Kg SHI',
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
                            controller: hiPkkCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setModal(sinkronOtomatis),
                            decoration: const InputDecoration(
                              labelText: 'Realisasi Pokok HI',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: shiPkkCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) =>
                                setModal(() => autoShi = false),
                            decoration: const InputDecoration(
                              labelText: 'Realisasi Pokok SHI',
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
                            controller: hiHaPupukCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModal(sinkronOtomatis),
                            decoration: const InputDecoration(
                              labelText: 'Real. Ha HI (Auto)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: shiHaPupukCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) =>
                                setModal(() => autoShi = false),
                            decoration: const InputDecoration(
                              labelText: 'Real. Ha SHI (Auto)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'Sisa Ha (Otomatis Sinkron): ${_fmtNum(sisaHaAuto)} Ha',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF065F46)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: matNamaCtrl,
                          decoration: InputDecoration(
                            labelText: isPupuk
                                ? 'Jenis Pupuk'
                                : 'Material Utama (Misal: Paraquat)',
                            isDense: true,
                            border: const OutlineInputBorder(),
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
                          onChanged: (_) => setModal(sinkronOtomatis),
                          decoration: InputDecoration(
                            labelText: isPupuk
                                ? 'Dosis / Pokok (Kg)'
                                : 'Dosis Material',
                            isDense: true,
                            border: const OutlineInputBorder(),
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
                          onChanged: (_) => setModal(sinkronOtomatis),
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
                          onChanged: (_) =>
                              setModal(() => autoShi = false),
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
                      const Text('Penggunaan Material Tambahan',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF064E3B))),
                      TextButton.icon(
                        onPressed: () =>
                            tambahMaterialTambahan(setModal, innerCtx),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text('+ Tambah Mat.',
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
                        '${idx + 1}. ${m.nama} • Dosis ${_fmtNum(m.dosis)} ${m.satuan} (Keb ${_fmtNum(m.kebutuhanEfektif)})',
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
                            ? const TextInputType.numberWithOptions(
                                decimal: true)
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
          );
        },
      ),
    );

    if (saved != true) return;
    final kode = blokCtrl.text.trim().toUpperCase();
    if (kode.isEmpty) return;

    final pkkVal = pI(pokokCtrl.text);
    final sphVal = pD(sphCtrl.text);
    final luasFinal = luasCtrl.text.trim().isEmpty
        ? ((pkkVal > 0 && sphVal > 0) ? (pkkVal / sphVal) : 0.0)
        : pD(luasCtrl.text);
    final dosisVal = pD(dosisCtrl.text);
    final planFinal = planCtrl.text.trim().isEmpty
        ? (isPupuk ? (pkkVal * dosisVal) : luasFinal)
        : pD(planCtrl.text);
    final kebFinal = kebCtrl.text.trim().isEmpty
        ? (isPupuk ? planFinal : (planFinal * dosisVal))
        : pD(kebCtrl.text);

    final nextExtra = <String, String>{
      if (existing != null) ...existing.extraValues,
      for (final e in extraCtrls.entries) e.key: e.value.text.trim(),
    };

    final itemBaru = MaterialBlokItem(
      id: existing?.id ??
          '${p}_${kode}_${DateTime.now().millisecondsSinceEpoch}',
      tanggal: tglCtrl.text.trim().isEmpty
          ? DateFormat('dd-MM-yyyy').format(_tanggal)
          : tglCtrl.text.trim(),
      afdeling: afdCtrl.text.trim().isEmpty ? _afdeling : afdCtrl.text.trim(),
      kemandoran: kemCtrl.text.trim(),
      pekerjaan: p,
      blok: kode,
      luasHa: luasFinal,
      pokok: pkkVal,
      sph: sphVal,
      planBlok: planFinal,
      satuanPlan: isPupuk ? 'Kg' : 'Ha',
      realisasiHi: pD(hiCtrl.text),
      realisasiShi: pD(shiCtrl.text),
      realisasiHiKg: pD(hiKgCtrl.text),
      realisasiShiKg: pD(shiKgCtrl.text),
      realisasiPokokHi: pI(hiPkkCtrl.text),
      realisasiPokokShi: pI(shiPkkCtrl.text),
      realisasiHaPupukHi: pD(hiHaPupukCtrl.text),
      realisasiHaPupukShi: pD(shiHaPupukCtrl.text),
      namaMaterial:
          matNamaCtrl.text.trim().isEmpty ? 'Material' : matNamaCtrl.text.trim(),
      satuanMaterial: matSatCtrl.text.trim().isEmpty
          ? (isPupuk ? 'Kg' : 'L')
          : matSatCtrl.text.trim(),
      dosis: dosisVal,
      kebutuhanMaterial: kebFinal,
      pakaiMaterialHi: pD(pakaiHiCtrl.text),
      pakaiMaterialShi: pD(pakaiShiCtrl.text),
      materialTambahan: extraMatList,
      extraValues: nextExtra,
    );

    setState(() {
      _kemandoran = itemBaru.kemandoran.isNotEmpty
          ? itemBaru.kemandoran
          : _kemandoran;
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
    String _susunLaporanHariIniWa() {
    final tglGaris = DateFormat('dd-MM-yyyy').format(_tanggal);
    final rows = _listByPekerjaan(_activePekerjaan);
    final isPupuk = _activePekerjaan.toLowerCase().contains('pupuk');

    final buf = StringBuffer()
      ..writeln('*LAPORAN REALISASI HARIAN*')
      ..writeln('Tanggal    : *$tglGaris*')
      ..writeln('Afdeling   : *$_afdeling*')
      ..writeln('Kemandoran : *$_kemandoran*')
      ..writeln('Pekerjaan  : *$_activePekerjaan*')
      ..writeln('══════════════════════════════');

    if (rows.isEmpty) {
      buf.writeln('Belum ada data blok untuk $_activePekerjaan hari ini.');
      return buf.toString().trim();
    }

    for (final r in rows) {
      buf.writeln();
      if (isPupuk) {
        buf
          ..writeln(
              '▪ *Blok : ${r.blok}* (${_fmtNum(r.luasEfektif)} Ha | ${_fmtInt(r.pokok)} Pokok | SPH ${_fmtNum(r.sph, dec: 0)})')
          ..writeln(
              '  Rekomendasi Pupuk : ${_fmtNum(r.planBlok)} Kg  (Dosis/Pkk: ${_fmtNum(r.dosis)} Kg)')
          ..writeln(
              '  Realisasi Kg HI/SHI: ${_fmtNum(r.realisasiHiKg)} / ${_fmtNum(r.realisasiShiKg)} Kg')
          ..writeln(
              '  Realisasi Pkk HI/SHI: ${_fmtInt(r.realisasiPokokHi)} / ${_fmtInt(r.realisasiPokokShi)} Pokok')
          ..writeln(
              '  Realisasi Ha HI/SHI: ${_fmtNum(r.realisasiHaPupukHi)} / ${_fmtNum(r.realisasiHaPupukShi)} Ha')
          ..writeln('  Sisa Ha            : ${_fmtNum(r.sisaHa)} Ha');
      } else {
        buf
          ..writeln(
              '▪ *Blok : ${r.blok}* (${_fmtNum(r.luasEfektif)} Ha)')
          ..writeln(
              '  Real Hi/Shi : ${_fmtNum(r.realisasiHi)} / ${_fmtNum(r.realisasiShi)} Ha')
          ..writeln('  Sisa Ha     : ${_fmtNum(r.sisaHa)} Ha');
      }

      if (r.jumlahTk > 0) {
        buf
          ..writeln('  TK          : ${r.jumlahTk} orang')
          ..writeln('  Output/TK   : ${_fmtNum(r.outputPerTk)} Ha');
      }

      buf
        ..writeln('  *PENGGUNAAN MATERIAL*')
        ..writeln(
            '  1. ${r.namaMaterial} Hi/Shi : ${_fmtNum(r.pakaiMaterialHi)} / ${_fmtNum(r.pakaiMaterialShi)} ${r.satuanMaterial} (Sisa: ${_fmtNum(r.sisaMaterial)} ${r.satuanMaterial})');

      for (var i = 0; i < r.materialTambahan.length; i++) {
        final m = r.materialTambahan[i];
        buf.writeln(
            '  ${i + 2}. ${m.nama} Hi/Shi : ${_fmtNum(m.pakaiHi)} / ${_fmtNum(m.pakaiShi)} ${m.satuan} (Sisa: ${_fmtNum(m.sisaMaterial)} ${m.satuan})');
      }
    }

    return buf.toString().trim();
  }

  String _susunRekapShiVsPlanWa() {
    final tglGaris = DateFormat('dd-MM-yyyy').format(_tanggal);
    final blnStr = _bulanKey();
    final masterBulan = _masterBlokBulanan
        .where((m) => m.bulanKey == blnStr && m.afdeling == _afdeling)
        .toList();

    final buf = StringBuffer()
      ..writeln('*REKAP PLAN, REALISASI SHI & SISA*')
      ..writeln('Tanggal    : *$tglGaris*')
      ..writeln('Afdeling   : *$_afdeling*')
      ..writeln('Periode    : *$blnStr*')
      ..writeln('══════════════════════════════');

    for (final p in _jenisPekerjaan) {
      final rowsHari = _listByPekerjaan(p);
      final ringHari = _ringkasanPekerjaan(p);
      final planMaster = masterBulan
          .where((m) => m.pekerjaan == p)
          .fold<double>(0, (sum, m) => sum + m.planBlok);
      final planEfektif =
          planMaster > 0 ? planMaster : (ringHari['plan'] ?? 0);
      final isPupuk = p.toLowerCase().contains('pupuk');
      final shiUtama =
          isPupuk ? (ringHari['shiKg'] ?? 0) : (ringHari['shi'] ?? 0);
      final sisaUtama =
          (planEfektif - shiUtama) < 0 ? 0.0 : (planEfektif - shiUtama);
      final pct = planEfektif > 0 ? ((shiUtama / planEfektif) * 100) : 0.0;

      buf
        ..writeln()
        ..writeln('📌 *$p* (${_fmtNum(pct, dec: 1)}%)')
        ..writeln(
            '  • Plan Master : ${_fmtNum(planEfektif)} ${isPupuk ? 'Kg' : 'Ha'} (${rowsHari.length} blok aktif)')
        ..writeln(
            isPupuk
                ? '  • Realisasi SHI: ${_fmtNum(ringHari['shiKg'] ?? 0)} Kg | ${_fmtInt((ringHari['pokokShi'] ?? 0).round())} Pokok | ${_fmtNum(ringHari['haPupukShi'] ?? 0)} Ha'
                : '  • Realisasi SHI: ${_fmtNum(ringHari['shi'] ?? 0)} Ha | Sisa Ha: ${_fmtNum(ringHari['sisaHa'] ?? 0)} Ha')
        ..writeln(
            '  • Sisa vs Plan: ${_fmtNum(sisaUtama)} ${isPupuk ? 'Kg' : 'Ha'}');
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
      ..writeln('   *KENCANA OPS • EXECUTIVE POSTER*')
      ..writeln('╚══════════════════════════════╝')
      ..writeln('📅 Tanggal    : *$tglGaris*')
      ..writeln('🌿 Afdeling   : *$_afdeling*')
      ..writeln('👷 Kemandoran : *$_kemandoran*')
      ..writeln('🛠️ Pekerjaan  : *$_activePekerjaan*')
      ..writeln('──────────────────────────────')
      ..writeln('📊 *RINGKASAN CAPAIAN HARI INI*')
      ..writeln('• Plan / Rek. : *${_fmtNum(ring['plan'] ?? 0)}*')
      ..writeln(
          isPupuk
              ? '• Real. HI    : *${_fmtNum(ring['hiKg'] ?? 0)} Kg* | *${_fmtInt((ring['pokokHi'] ?? 0).round())} Pkk* \vert{} *${_fmtNum(ring['haPupukHi'] ?? 0)} Ha*'
              : '• Real. HI    : *${_fmtNum(ring['hi'] ?? 0)} Ha*')
      ..writeln(
          isPupuk
              ? '• Real. SHI   : *${_fmtNum(ring['shiKg'] ?? 0)} Kg* | *${_fmtInt((ring['pokokShi'] ?? 0).round())} Pkk* \vert{} *${_fmtNum(ring['haPupukShi'] ?? 0)} Ha*'
              : '• Real. SHI   : *${_fmtNum(ring['shi'] ?? 0)} Ha*')
      ..writeln('• Sisa Ha     : *${_fmtNum(ring['sisaHa'] ?? 0)} Ha*')
      ..writeln('• Capaian     : *${_fmtNum(ring['persen'] ?? 0, dec: 1)}%*')
      ..writeln('──────────────────────────────')
      ..writeln('🧪 *MATERIAL & SISA*')
      ..writeln('• Pakai HI  : *${_fmtNum(ring['pakaiHi'] ?? 0)}$satMat*')
      ..writeln('• Pakai SHI : *${_fmtNum(ring['pakaiShi'] ?? 0)}$satMat*')
      ..writeln('• Sisa Mat. : *${_fmtNum(ring['sisaMaterial'] ?? 0)}$satMat*')
      ..writeln('──────────────────────────────');

    for (final r in rows) {
      buf.writeln(
          '▪ *${r.blok}* (${_fmtNum(r.luasEfektif)} Ha) • Sisa ${_fmtNum(r.sisaHa)} Ha • ${_fmtNum(r.persenVsPlan, dec: 1)}%');
    }

    buf
      ..writeln('──────────────────────────────')
      ..writeln('_Kencana Ops Daily • Auto Sync_');
    return buf.toString().trim();
  }

  Future<void> _exportExcelProfesional() async {
    if (_isExporting) return;
    await _saveData(showSnack: false);
    setState(() => _isExporting = true);

    try {
      final excel = xls.Excel.createExcel();
      final defaultSheet = excel.getDefaultSheet();
      final sheetRekapJenis = excel['Rekap_Total_Jenis_Kerja'];
      final sheetPerHari = excel['Data_Realisasi_Per_Hari'];
      final sheetMasterPlan = excel['Master_Plan_Bulanan'];
      final sheetMasterPupuk = excel['Master_Pupuk'];

      if (defaultSheet != null &&
          defaultSheet != 'Rekap_Total_Jenis_Kerja') {
        excel.delete(defaultSheet);
      }

      final tglStr = DateFormat('dd-MM-yyyy').format(_tanggal);

      // 1. Rekap total masing-masing jenis kerja
      sheetRekapJenis.appendRow([
        xls.TextCellValue('REKAP TOTAL MASING-MASING JENIS KERJA'),
        xls.TextCellValue('Tanggal: $tglStr'),
        xls.TextCellValue('Afdeling: $_afdeling'),
        xls.TextCellValue('Kemandoran: $_kemandoran'),
      ]);
      sheetRekapJenis.appendRow([
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Jumlah Blok'),
        xls.TextCellValue('Luas Master (Ha)'),
        xls.TextCellValue('Plan / Rekomendasi'),
        xls.TextCellValue('Realisasi HI'),
        xls.TextCellValue('Realisasi SHI'),
        xls.TextCellValue('Sisa Ha'),
        xls.TextCellValue('Pupuk HI (Kg)'),
        xls.TextCellValue('Pupuk SHI (Kg)'),
        xls.TextCellValue('Pokok HI'),
        xls.TextCellValue('Pokok SHI'),
        xls.TextCellValue('Ha Pupuk HI'),
        xls.TextCellValue('Ha Pupuk SHI'),
        xls.TextCellValue('Capaian (%)'),
        xls.TextCellValue('Mat Pakai HI'),
        xls.TextCellValue('Mat Pakai SHI'),
        xls.TextCellValue('Sisa Material'),
      ]);

      for (final p in _jenisPekerjaan) {
        final rows = _listByPekerjaan(p);
        final ring = _ringkasanPekerjaan(p);
        sheetRekapJenis.appendRow([
          xls.TextCellValue(p),
          xls.IntCellValue(rows.length),
          xls.DoubleCellValue(ring['luas'] ?? 0),
          xls.DoubleCellValue(ring['plan'] ?? 0),
          xls.DoubleCellValue(ring['hi'] ?? 0),
          xls.DoubleCellValue(ring['shi'] ?? 0),
          xls.DoubleCellValue(ring['sisaHa'] ?? 0),
          xls.DoubleCellValue(ring['hiKg'] ?? 0),
          xls.DoubleCellValue(ring['shiKg'] ?? 0),
          xls.IntCellValue((ring['pokokHi'] ?? 0).round()),
          xls.IntCellValue((ring['pokokShi'] ?? 0).round()),
          xls.DoubleCellValue(ring['haPupukHi'] ?? 0),
          xls.DoubleCellValue(ring['haPupukShi'] ?? 0),
          xls.DoubleCellValue(ring['persen'] ?? 0),
          xls.DoubleCellValue(ring['pakaiHi'] ?? 0),
          xls.DoubleCellValue(ring['pakaiShi'] ?? 0),
          xls.DoubleCellValue(ring['sisaMaterial'] ?? 0),
        ]);
      }

      // 2. Semua data per hari
      sheetPerHari.appendRow([
        xls.TextCellValue('Tanggal'),
        xls.TextCellValue('Afdeling'),
        xls.TextCellValue('Kemandoran'),
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Luas (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('SPH'),
        xls.TextCellValue('Plan / Rek.'),
        xls.TextCellValue('Satuan Plan'),
        xls.TextCellValue('Realisasi HI'),
        xls.TextCellValue('Realisasi SHI'),
        xls.TextCellValue('Sisa Ha'),
        xls.TextCellValue('Pupuk HI (Kg)'),
        xls.TextCellValue('Pupuk SHI (Kg)'),
        xls.TextCellValue('Pokok HI'),
        xls.TextCellValue('Pokok SHI'),
        xls.TextCellValue('Ha Pupuk HI'),
        xls.TextCellValue('Ha Pupuk SHI'),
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
                '${m.nama} (Dosis${_fmtNum(m.dosis)}, HI ${_fmtNum(m.pakaiHi)}, SHI${_fmtNum(m.pakaiShi)}, Sisa ${_fmtNum(m.sisaMaterial)}${m.satuan})')
            .join(' | ');
        sheetPerHari.appendRow([
          xls.TextCellValue(r.tanggal.isNotEmpty ? r.tanggal : tglStr),
          xls.TextCellValue(r.afdeling),
          xls.TextCellValue(r.kemandoran),
          xls.TextCellValue(r.pekerjaan),
          xls.TextCellValue(r.blok),
          xls.DoubleCellValue(r.luasEfektif),
          xls.IntCellValue(r.pokok),
          xls.DoubleCellValue(r.sph),
          xls.DoubleCellValue(r.planBlok),
          xls.TextCellValue(r.satuanPlan),
          xls.DoubleCellValue(r.realisasiHi),
          xls.DoubleCellValue(r.realisasiShi),
          xls.DoubleCellValue(r.sisaHa),
          xls.DoubleCellValue(r.realisasiHiKg),
          xls.DoubleCellValue(r.realisasiShiKg),
          xls.IntCellValue(r.realisasiPokokHi),
          xls.IntCellValue(r.realisasiPokokShi),
          xls.DoubleCellValue(r.realisasiHaPupukHi),
          xls.DoubleCellValue(r.realisasiHaPupukShi),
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

      // 3. Master Plan Bulanan
      sheetMasterPlan.appendRow([
        xls.TextCellValue('Bulan'),
        xls.TextCellValue('Afdeling'),
        xls.TextCellValue('Kemandoran'),
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Luas (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('SPH'),
        xls.TextCellValue('Plan Blok'),
        xls.TextCellValue('Satuan'),
        xls.TextCellValue('Material'),
        xls.TextCellValue('Dosis'),
      ]);

      for (final m in _masterBlokBulanan) {
        sheetMasterPlan.appendRow([
          xls.TextCellValue(m.bulanKey),
          xls.TextCellValue(m.afdeling),
          xls.TextCellValue(m.kemandoran),
          xls.TextCellValue(m.pekerjaan),
          xls.TextCellValue(m.kodeBlok),
          xls.DoubleCellValue(m.luasEfektif),
          xls.IntCellValue(m.pokok),
          xls.DoubleCellValue(m.sph),
          xls.DoubleCellValue(m.planBlok),
          xls.TextCellValue(m.satuanPlan),
          xls.TextCellValue(m.namaMaterial),
          xls.DoubleCellValue(m.dosis),
        ]);
      }

      // 4. Master Pupuk
      sheetMasterPupuk.appendRow([
        xls.TextCellValue('Bulan'),
        xls.TextCellValue('Afdeling'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Jenis Pupuk'),
        xls.TextCellValue('Rekomendasi (Kg)'),
        xls.TextCellValue('Dosis / Pokok (Kg)'),
        xls.TextCellValue('Ha (Auto Pokok/SPH)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('SPH'),
      ]);

      for (final mp in _masterPupuk) {
        sheetMasterPupuk.appendRow([
          xls.TextCellValue(mp.bulanKey),
          xls.TextCellValue(mp.afdeling),
          xls.TextCellValue(mp.kodeBlok),
          xls.TextCellValue(mp.jenisPupuk),
          xls.DoubleCellValue(mp.rekomendasiEfektif),
          xls.DoubleCellValue(mp.dosisPerPokok),
          xls.DoubleCellValue(mp.haOtomatis),
          xls.IntCellValue(mp.pokokOtomatis),
          xls.DoubleCellValue(mp.sph),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final fileName =
          'Rekap_Ops_${_afdeling.replaceAll(' ', '_')}_$tglStr.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (mounted) {
        await Share.shareXFiles(
          [XFile(file.path)],
          text:
              'Rekapan Excel Harian & Rekap Total Jenis Kerja ($_afdeling -$tglStr)',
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
    String tabAktif = 'hari_ini';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final teks = tabAktif == 'hari_ini'
              ? _susunLaporanHariIniWa()
              : (tabAktif == 'shi_plan'
                  ? _susunRekapShiVsPlanWa()
                  : _susunPosterEleganWa());

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Laporan WA, Rekap SHI vs Plan & Poster',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF064E3B)),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Laporan Hari Ini'),
                          selected: tabAktif == 'hari_ini',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: tabAktif == 'hari_ini'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) =>
                              setModal(() => tabAktif = 'hari_ini'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Rekap SHI vs Plan'),
                          selected: tabAktif == 'shi_plan',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: tabAktif == 'shi_plan'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) =>
                              setModal(() => tabAktif = 'shi_plan'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Poster Elegan'),
                          selected: tabAktif == 'poster',
                          selectedColor: const Color(0xFF065F46),
                          labelStyle: TextStyle(
                              color: tabAktif == 'poster'
                                  ? Colors.white
                                  : Colors.black87,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold),
                          onSelected: (_) =>
                              setModal(() => tabAktif = 'poster'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 300),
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
    final unitItems = <String>{..._afdelingList, _afdeling}.toList();

    final planMasterAktif = _masterBlokBulanan
        .where((m) =>
            m.bulanKey == _bulanKey() &&
            m.afdeling == _afdeling &&
            m.pekerjaan == _activePekerjaan)
        .fold<double>(0, (sum, m) => sum + m.planBlok);
    final planAcuanAktif =
        planMasterAktif > 0 ? planMasterAktif : (ringAktif['plan'] ?? 0);
    final shiAcuanAktif = isPupukAktif
        ? (ringAktif['shiKg'] ?? 0)
        : (ringAktif['shi'] ?? 0);
    final sisaAcuanAktif = (planAcuanAktif - shiAcuanAktif) < 0
        ? 0.0
        : (planAcuanAktif - shiAcuanAktif);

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
            Text('Laporan Hari Ini, SHI vs Plan, Master Pupuk & Excel',
                style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Master Plan Bulanan',
            onPressed: _dialogMasterBulanan,
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            tooltip: 'Master Pupuk (SPH/Ha/Pokok)',
            onPressed: _dialogMasterPupuk,
            icon: const Icon(Icons.grass_rounded),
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
        label: Text('Input $_activePekerjaan',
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
                      Text('$_afdeling • $_kemandoran • $tglStr',
                          style: const TextStyle(
                              color: Color(0xFFA7F3D0),
                              fontSize: 11,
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
                                    const Icon(Icons.calendar_today, size: 15),
                                label: Text(tglStr,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _afdeling,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Afdeling',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: unitItems
                                    .map((u) => DropdownMenuItem(
                                        value: u,
                                        child: Text(u,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12))))
                                    .toList(),
                                onChanged: (val) async {
                                  if (val == null) return;
                                  await _saveData();
                                  setState(() => _afdeling = val);
                                  await _loadData();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: _kemandoran,
                          decoration: const InputDecoration(
                            labelText: 'Kemandoran',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) => _kemandoran = v.trim(),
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
                      const Text(
                        'LAPORAN HARI INI & REKAP PLAN SHI VS PLAN & SISA',
                        style: TextStyle(
                            color: Color(0xFFFACC15),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isPupukAktif
                            ? 'Hari Ini: ${_fmtNum(ringAktif['hiKg'] ?? 0)} Kg | ${_fmtInt((ringAktif['pokokHi'] ?? 0).round())} Pkk | ${_fmtNum(ringAktif['haPupukHi'] ?? 0)} Ha'
                            : 'Hari Ini: ${_fmtNum(ringAktif['hi'] ?? 0)} Ha | SHI: ${_fmtNum(ringAktif['shi'] ?? 0)} Ha | Sisa Ha: ${_fmtNum(ringAktif['sisaHa'] ?? 0)} Ha',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Plan Master: ${_fmtNum(planAcuanAktif)} ${isPupukAktif ? 'Kg' : 'Ha'} | SHI: ${_fmtNum(shiAcuanAktif)} | Sisa vs Plan: ${_fmtNum(sisaAcuanAktif)} (${_fmtNum(ringAktif['persen'] ?? 0, dec: 1)}%)',
                        style: const TextStyle(
                            color: Color(0xFFA7F3D0),
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Material Pakai HI: ${_fmtNum(ringAktif['pakaiHi'] ?? 0)} $satMatAktif | SHI: ${_fmtNum(ringAktif['pakaiShi'] ?? 0)} $satMatAktif | Sisa Mat: ${_fmtNum(ringAktif['sisaMaterial'] ?? 0)} $satMatAktif',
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
                      'Belum ada realisasi $_activePekerjaan untuk tanggal $tglStr. Tekan "Input $_activePekerjaan" di bawah.',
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
                                    'Blok ${item.blok} • ${item.afdeling} (${item.kemandoran})',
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
                              itemPupuk
                                  ? 'Luas: ${_fmtNum(item.luasEfektif)} Ha | Pokok: ${_fmtInt(item.pokok)} | SPH: ${_fmtNum(item.sph, dec: 0)} | Rek: ${_fmtNum(item.planBlok)} Kg'
                                  : 'Luas: ${_fmtNum(item.luasEfektif)} Ha | Plan: ${_fmtNum(item.planBlok)} Ha | Sisa Ha: ${_fmtNum(item.sisaHa)} Ha',
                              style: const TextStyle(
                                  fontSize: 11.5, color: Colors.black87),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              itemPupuk
                                  ? 'Kg HI/SHI: ${_fmtNum(item.realisasiHiKg)} / ${_fmtNum(item.realisasiShiKg)} Kg | Pkk HI/SHI: ${_fmtInt(item.realisasiPokokHi)} / ${_fmtInt(item.realisasiPokokShi)} | Ha HI/SHI: ${_fmtNum(item.realisasiHaPupukHi)} / ${_fmtNum(item.realisasiHaPupukShi)} Ha | Sisa Ha: ${_fmtNum(item.sisaHa)} Ha'
                                  : 'Real Hi/Shi: ${_fmtNum(item.realisasiHi)} / ${_fmtNum(item.realisasiShi)} Ha | Sisa Ha: ${_fmtNum(item.sisaHa)} Ha',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF065F46)),
                            ),
                            if (item.jumlahTk > 0)
                              Text(
                                'TK: ${item.jumlahTk} orang | Output/TK: ${_fmtNum(item.outputPerTk)} Ha',
                                style: const TextStyle(
                                    fontSize: 11.5, color: Colors.black87),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              '1. ${item.namaMaterial} Hi/Shi: ${_fmtNum(item.pakaiMaterialHi)} / ${_fmtNum(item.pakaiMaterialShi)} ${item.satuanMaterial} (Sisa: ${_fmtNum(item.sisaMaterial)} ${item.satuanMaterial})',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309)),
                            ),
                            ...item.materialTambahan.asMap().entries.map((e) {
                              final idx = e.key + 2;
                              final m = e.value;
                              return Text(
                                '$idx. ${m.nama} Hi/Shi: ${_fmtNum(m.pakaiHi)} / ${_fmtNum(m.pakaiShi)} ${m.satuan} (Sisa: ${_fmtNum(m.sisaMaterial)} ${m.satuan})',
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFF1D4ED8)),
                              );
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
