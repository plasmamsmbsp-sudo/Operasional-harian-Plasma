import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ModeSatuanBlok { ha, pokok, haDanPokok }

String modeSatuanBlokLabel(ModeSatuanBlok m) {
  switch (m) {
    case ModeSatuanBlok.ha:
      return 'Ha';
    case ModeSatuanBlok.pokok:
      return 'Pokok';
    case ModeSatuanBlok.haDanPokok:
      return 'Ha & Pokok';
  }
}

ModeSatuanBlok modeSatuanBlokFromStr(String? s) {
  switch ((s ?? '').toLowerCase()) {
    case 'pokok':
      return ModeSatuanBlok.pokok;
    case 'hadanpokok':
    case 'ha_dan_pokok':
    case 'ha & pokok':
      return ModeSatuanBlok.haDanPokok;
    case 'ha':
    default:
      return ModeSatuanBlok.ha;
  }
}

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
        nama: (j['nama'] ?? 'Material').toString(),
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
class MasterMaterialDosis {
  final String id;
  final String nama;
  final String satuan;
  final double dosis;
  final String basisDosis;

  const MasterMaterialDosis({
    required this.id,
    required this.nama,
    required this.satuan,
    required this.dosis,
    this.basisDosis = 'Ha',
  });

  double hitungKebutuhan({
    required double luasHa,
    required int pokok,
    required double rencanaUtama,
  }) {
    if (basisDosis.toLowerCase() == 'pokok') {
      final acuanPokok = pokok > 0 ? pokok.toDouble() : rencanaUtama;
      return acuanPokok * dosis;
    }
    final acuanHa = luasHa > 0 ? luasHa : rencanaUtama;
    return acuanHa * dosis;
  }

  MasterMaterialDosis copyWith({
    String? nama,
    String? satuan,
    double? dosis,
    String? basisDosis,
  }) =>
      MasterMaterialDosis(
        id: id,
        nama: nama ?? this.nama,
        satuan: satuan ?? this.satuan,
        dosis: dosis ?? this.dosis,
        basisDosis: basisDosis ?? this.basisDosis,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'satuan': satuan,
        'dosis': dosis,
        'basisDosis': basisDosis,
      };

  factory MasterMaterialDosis.fromJson(Map<String, dynamic> j) =>
      MasterMaterialDosis(
        id: (j['id'] ?? '').toString(),
        nama: (j['nama'] ?? 'Material').toString(),
        satuan: (j['satuan'] ?? 'L').toString(),
        dosis: (j['dosis'] as num?)?.toDouble() ?? 0,
        basisDosis: (j['basisDosis'] ?? 'Ha').toString(),
      );
}

class MasterBlokKerja {
  final String id;
  final String afdeling;
  final String kemandoran;
  final String pekerjaan;
  final String kodeBlok;
  final ModeSatuanBlok modeSatuan;
  final double luasHa;
  final int pokok;
  final double rencanaPekerjaan;
  final String satuanRencana;
  final List<MasterMaterialDosis> materialList;

  const MasterBlokKerja({
    required this.id,
    required this.afdeling,
    required this.kemandoran,
    required this.pekerjaan,
    required this.kodeBlok,
    this.modeSatuan = ModeSatuanBlok.ha,
    this.luasHa = 0,
    this.pokok = 0,
    this.rencanaPekerjaan = 0,
    this.satuanRencana = 'Ha',
    this.materialList = const [],
  });

  double get rencanaEfektif {
    if (rencanaPekerjaan > 0) return rencanaPekerjaan;
    if (modeSatuan == ModeSatuanBlok.pokok) return pokok.toDouble();
    return luasHa;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'afdeling': afdeling,
        'kemandoran': kemandoran,
        'pekerjaan': pekerjaan,
        'kodeBlok': kodeBlok,
        'modeSatuan': modeSatuan.name,
        'luasHa': luasHa,
        'pokok': pokok,
        'rencanaPekerjaan': rencanaPekerjaan,
        'satuanRencana': satuanRencana,
        'materialList': materialList.map((e) => e.toJson()).toList(),
      };

  factory MasterBlokKerja.fromJson(Map<String, dynamic> j) => MasterBlokKerja(
        id: (j['id'] ?? '').toString(),
        afdeling: (j['afdeling'] ?? 'Plasma BSP').toString(),
        kemandoran: (j['kemandoran'] ?? 'Kemandoran 1').toString(),
        pekerjaan: (j['pekerjaan'] ?? 'Chemis Gawangan').toString(),
        kodeBlok: (j['kodeBlok'] ?? '').toString().toUpperCase(),
        modeSatuan: modeSatuanBlokFromStr(j['modeSatuan']?.toString()),
        luasHa: (j['luasHa'] as num?)?.toDouble() ?? 0,
        pokok: (j['pokok'] as num?)?.toInt() ?? 0,
        rencanaPekerjaan: (j['rencanaPekerjaan'] as num?)?.toDouble() ?? 0,
        satuanRencana: (j['satuanRencana'] ?? 'Ha').toString(),
        materialList: (j['materialList'] is List)
            ? (j['materialList'] as List)
                .whereType()
                .map((e) => MasterMaterialDosis.fromJson(
                    Map<String, dynamic>.from(e)))
                .toList()
            : const [],
      );
}

class MasterJenisKerjaConfig {
  final String namaPekerjaan;
  final ModeSatuanBlok defaultModeSatuan;
  final String defaultSatuanRencana;
  final List<MasterMaterialDosis> defaultMaterials;

  const MasterJenisKerjaConfig({
    required this.namaPekerjaan,
    required this.defaultModeSatuan,
    required this.defaultSatuanRencana,
    required this.defaultMaterials,
  });

  MasterJenisKerjaConfig copyWith({
    String? namaPekerjaan,
    ModeSatuanBlok? defaultModeSatuan,
    String? defaultSatuanRencana,
    List<MasterMaterialDosis>? defaultMaterials,
  }) =>
      MasterJenisKerjaConfig(
        namaPekerjaan: namaPekerjaan ?? this.namaPekerjaan,
        defaultModeSatuan: defaultModeSatuan ?? this.defaultModeSatuan,
        defaultSatuanRencana: defaultSatuanRencana ?? this.defaultSatuanRencana,
        defaultMaterials: defaultMaterials ?? this.defaultMaterials,
      );

  Map<String, dynamic> toJson() => {
        'namaPekerjaan': namaPekerjaan,
        'defaultModeSatuan': defaultModeSatuan.name,
        'defaultSatuanRencana': defaultSatuanRencana,
        'defaultMaterials': defaultMaterials.map((e) => e.toJson()).toList(),
      };

  factory MasterJenisKerjaConfig.fromJson(Map<String, dynamic> j) =>
      MasterJenisKerjaConfig(
        namaPekerjaan: (j['namaPekerjaan'] ?? '').toString(),
        defaultModeSatuan:
            modeSatuanBlokFromStr(j['defaultModeSatuan']?.toString()),
        defaultSatuanRencana: (j['defaultSatuanRencana'] ?? 'Ha').toString(),
        defaultMaterials: (j['defaultMaterials'] is List)
            ? (j['defaultMaterials'] as List)
                .whereType()
                .map((e) => MasterMaterialDosis.fromJson(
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
  final ModeSatuanBlok modeSatuan;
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
    this.modeSatuan = ModeSatuanBlok.ha,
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
    final acuan = planBlok > 0 ? planBlok : luasEfektif;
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'tanggal': tanggal,
        'afdeling': afdeling,
        'kemandoran': kemandoran,
        'pekerjaan': pekerjaan,
        'blok': blok,
        'modeSatuan': modeSatuan.name,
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
        modeSatuan: modeSatuanBlokFromStr(j['modeSatuan']?.toString()),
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
  static const String _storageKey = 'kencana_ops_material_work_v5';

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

  List<String> _kemandoranList = [
    'Kemandoran 1',
    'Kemandoran 2',
    'Kemandoran 3',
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
  Map<String, MasterJenisKerjaConfig> _masterJenisKerja = {};
  List<MasterBlokKerja> _masterBlokKerja = [];
  List<MaterialBlokItem> _items = [];

  List<MaterialKolomDef> _kolomTambahan = [
    const MaterialKolomDef(
        key: 'tk', label: 'TK (Orang)', isNumeric: true, enabled: true),
  ];

  Map<String, MasterJenisKerjaConfig> _defaultMasterJenisKerja() => {
        'Chemis Gawangan': const MasterJenisKerjaConfig(
          namaPekerjaan: 'Chemis Gawangan',
          defaultModeSatuan: ModeSatuanBlok.ha,
          defaultSatuanRencana: 'Ha',
          defaultMaterials: [
            MasterMaterialDosis(
                id: 'm1',
                nama: 'Paraquat',
                satuan: 'L',
                dosis: 1.5,
                basisDosis: 'Ha'),
            MasterMaterialDosis(
                id: 'm2',
                nama: 'Metil Metsulf.',
                satuan: 'Kg',
                dosis: 0.1,
                basisDosis: 'Ha'),
            MasterMaterialDosis(
                id: 'm3',
                nama: 'Starlon',
                satuan: 'L',
                dosis: 0.5,
                basisDosis: 'Ha'),
          ],
        ),
        'Chemis CPT': const MasterJenisKerjaConfig(
          namaPekerjaan: 'Chemis CPT',
          defaultModeSatuan: ModeSatuanBlok.ha,
          defaultSatuanRencana: 'Ha',
          defaultMaterials: [
            MasterMaterialDosis(
                id: 'cpt1',
                nama: 'Glifosat',
                satuan: 'L',
                dosis: 2.0,
                basisDosis: 'Ha'),
            MasterMaterialDosis(
                id: 'cpt2',
                nama: '2,4-D',
                satuan: 'L',
                dosis: 0.75,
                basisDosis: 'Ha'),
          ],
        ),
        'Oles Anak Kayu': const MasterJenisKerjaConfig(
          namaPekerjaan: 'Oles Anak Kayu',
          defaultModeSatuan: ModeSatuanBlok.haDanPokok,
          defaultSatuanRencana: 'Ha',
          defaultMaterials: [
            MasterMaterialDosis(
                id: 'oak1',
                nama: 'Triclopyr',
                satuan: 'L',
                dosis: 1.0,
                basisDosis: 'Ha'),
            MasterMaterialDosis(
                id: 'oak2',
                nama: 'Solar',
                satuan: 'L',
                dosis: 3.0,
                basisDosis: 'Ha'),
          ],
        ),
        'Pemupukan': const MasterJenisKerjaConfig(
          namaPekerjaan: 'Pemupukan',
          defaultModeSatuan: ModeSatuanBlok.haDanPokok,
          defaultSatuanRencana: 'Kg',
          defaultMaterials: [
            MasterMaterialDosis(
                id: 'pup1',
                nama: 'MOP',
                satuan: 'Kg',
                dosis: 2.0,
                basisDosis: 'Pokok'),
            MasterMaterialDosis(
                id: 'pup2',
                nama: 'Dolomit',
                satuan: 'Kg',
                dosis: 1.5,
                basisDosis: 'Pokok'),
          ],
        ),
      };

  @override
  void initState() {
    super.initState();
    _masterJenisKerja = _defaultMasterJenisKerja();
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
    String? namaMat,
    String? excludeId,
  }) {
    final targetBulan = _bulanKey();
    final targetTgl = _tglKey();
    double prevShi = 0;
    double prevShiKg = 0;
    int prevPokokShi = 0;
    double prevHaPupukShi = 0;
    double prevPakaiMat = 0;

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

        if (namaMat != null && namaMat.isNotEmpty) {
          if (it.namaMaterial.toLowerCase() == namaMat.toLowerCase()) {
            prevPakaiMat += it.pakaiMaterialHi;
          }
          for (final m in it.materialTambahan) {
            if (m.nama.toLowerCase() == namaMat.toLowerCase()) {
              prevPakaiMat += m.pakaiHi;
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
    };
  }
    void _sinkronkanDariRealisasiHi({
    required String pekerjaan,
    required String blok,
    required ModeSatuanBlok modeSatuan,
    required double luasHa,
    required int pokok,
    required double sph,
    required double rencana,
    required double hiVal,
    required TextEditingController shiCtrl,
    required double hiKgVal,
    required TextEditingController shiKgCtrl,
    required int hiPkkVal,
    required TextEditingController shiPkkCtrl,
    required double hiHaPupukVal,
    required TextEditingController shiHaPupukCtrl,
    required List<MaterialTambahanItem> materials,
    String? excludeId,
  }) {
    final prev = _hitungKumulatifSebelumnya(
      pekerjaan: pekerjaan,
      blok: blok,
      excludeId: excludeId,
    );

    final shiBaru = (prev['shi'] ?? 0) + hiVal;
    shiCtrl.text = shiBaru.toStringAsFixed(2);

    final isPup = pekerjaan.toLowerCase().contains('pupuk');
    double efektHaHi = hiVal;
    if (isPup) {
      final shiKgBaru = (prev['shiKg'] ?? 0) + hiKgVal;
      shiKgCtrl.text = shiKgBaru.toStringAsFixed(2);

      final shiPkkBaru = ((prev['pokokShi'] ?? 0).round()) + hiPkkVal;
      shiPkkCtrl.text = shiPkkBaru.toString();

      double haHiAuto = hiHaPupukVal;
      if (haHiAuto <= 0) {
        if (hiPkkVal > 0 && sph > 0) {
          haHiAuto = hiPkkVal / sph;
        } else if (hiKgVal > 0 && rencana > 0 && luasHa > 0) {
          haHiAuto = (hiKgVal / rencana) * luasHa;
        } else if (hiVal > 0 && modeSatuan != ModeSatuanBlok.pokok) {
          haHiAuto = hiVal;
        }
      }
      efektHaHi = haHiAuto;
      final shiHaPupukBaru = (prev['haPupukShi'] ?? 0) + haHiAuto;
      shiHaPupukCtrl.text = shiHaPupukBaru.toStringAsFixed(2);
    }

    for (var i = 0; i < materials.length; i++) {
      final m = materials[i];
      final acuanKeb = modeSatuan == ModeSatuanBlok.pokok
          ? (pokok > 0 ? pokok.toDouble() : rencana)
          : (luasHa > 0 ? luasHa : rencana);
      final kebBaru = acuanKeb * m.dosis;

      final acuanHi = isPup
          ? (hiPkkVal > 0 ? hiPkkVal.toDouble() : efektHaHi)
          : (modeSatuan == ModeSatuanBlok.pokok && hiPkkVal > 0
              ? hiPkkVal.toDouble()
              : hiVal);
      final pakaiHiBaru = acuanHi * m.dosis;

      final prevMat = _hitungKumulatifSebelumnya(
        pekerjaan: pekerjaan,
        blok: blok,
        namaMat: m.nama,
        excludeId: excludeId,
      );
      final pakaiShiBaru = (prevMat['pakaiMat'] ?? 0) + pakaiHiBaru;

      materials[i] = m.copyWith(
        kebutuhan: kebBaru,
        pakaiHi: pakaiHiBaru,
        pakaiShi: pakaiShiBaru,
      );
    }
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
        if (root['kemandoranList'] is List) {
          final kList = (root['kemandoranList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList();
          if (kList.isNotEmpty) _kemandoranList = kList;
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
        if (!_kemandoranList.contains(_kemandoran)) {
          _kemandoranList.add(_kemandoran);
        }

        if (root['kolomTambahan'] is List) {
          _kolomTambahan = (root['kolomTambahan'] as List)
              .whereType()
              .map((e) =>
                  MaterialKolomDef.fromJson(Map<String, dynamic>.from(e)))
              .where((e) => e.key.isNotEmpty && e.label.isNotEmpty)
              .toList();
        }
        if (root['masterJenisKerja'] is Map) {
          (root['masterJenisKerja'] as Map).forEach((k, v) {
            if (v is Map) {
              _masterJenisKerja[k.toString()] =
                  MasterJenisKerjaConfig.fromJson(
                      Map<String, dynamic>.from(v));
            }
          });
        }
        if (root['masterBlokKerja'] is List) {
          _masterBlokKerja = (root['masterBlokKerja'] as List)
              .whereType()
              .map((e) =>
                  MasterBlokKerja.fromJson(Map<String, dynamic>.from(e)))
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
      'kemandoranList': _kemandoranList,
      'kolomTambahan': _kolomTambahan.map((e) => e.toJson()).toList(),
      'masterJenisKerja':
          _masterJenisKerja.map((k, v) => MapEntry(k, v.toJson())),
      'masterBlokKerja': _masterBlokKerja.map((e) => e.toJson()).toList(),
      'byUnitDate': _allByUnitDate,
    };

    await prefs.setString(_storageKey, jsonEncode(root));
    if (showSnack && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF065F46),
          content: Text('Data master & realisasi tersimpan.'),
        ),
      );
    }
  }
    Future<void> _dialogMasterPerJenisKerja() async {
    String pekDipilih = _activePekerjaan;
    String kemDipilih = _kemandoranList.contains(_kemandoran)
        ? _kemandoran
        : (_kemandoranList.isNotEmpty ? _kemandoranList.first : 'Kemandoran 1');

    final kemBaruCtrl = TextEditingController();
    final blokKodeCtrl = TextEditingController();
    final luasHaCtrl = TextEditingController();
    final pokokCtrl = TextEditingController(text: '0');
    final rencanaCtrl = TextEditingController();
    final satuanRenCtrl = TextEditingController();

    final matNamaCtrl = TextEditingController();
    final matSatCtrl = TextEditingController(text: 'L');
    final matDosisCtrl = TextEditingController(text: '0');
    String matBasis = 'Ha';

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    MasterJenisKerjaConfig cfgAktif() => _masterJenisKerja[pekDipilih] ??
        MasterJenisKerjaConfig(
          namaPekerjaan: pekDipilih,
          defaultModeSatuan: ModeSatuanBlok.ha,
          defaultSatuanRencana: 'Ha',
          defaultMaterials: const [],
        );

    ModeSatuanBlok modeAktif = cfgAktif().defaultModeSatuan;
    satuanRenCtrl.text = cfgAktif().defaultSatuanRencana;

    List<MasterMaterialDosis> draftMaterials = cfgAktif()
        .defaultMaterials
        .map((m) => m.copyWith())
        .toList();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final cfg = cfgAktif();
          final blokDiJenisIni = _masterBlokKerja
              .where((b) => b.afdeling == _afdeling && b.pekerjaan == pekDipilih)
              .toList();

          return AlertDialog(
            title: const Text(
              'Master Jenis Kerja, Kemandoran, Blok & Material',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: pekDipilih,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Jenis Kerja',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: _jenisPekerjaan
                          .map((jp) => DropdownMenuItem(
                              value: jp,
                              child: Text(jp,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold))))
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setModal(() {
                          pekDipilih = v;
                          final c = cfgAktif();
                          modeAktif = c.defaultModeSatuan;
                          satuanRenCtrl.text = c.defaultSatuanRencana;
                          draftMaterials = c.defaultMaterials
                              .map((m) => m.copyWith())
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    const Text('Data Kemandoran',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B))),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: kemDipilih,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Kemandoran',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: _kemandoranList
                                .map((k) => DropdownMenuItem(
                                    value: k,
                                    child: Text(k,
                                        style: const TextStyle(fontSize: 12))))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModal(() => kemDipilih = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: kemBaruCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Tambah Kemandoran',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Simpan Kemandoran Baru',
                          onPressed: () async {
                            final nm = kemBaruCtrl.text.trim();
                            if (nm.isEmpty) return;
                            setModal(() {
                              if (!_kemandoranList.contains(nm)) {
                                _kemandoranList.add(nm);
                              }
                              kemDipilih = nm;
                              _kemandoran = nm;
                            });
                            if (mounted) setState(() {});
                            kemBaruCtrl.clear();
                            await _saveData(showSnack: true);
                          },
                          icon: const Icon(Icons.add_circle,
                              color: Color(0xFF065F46)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text('Opsi Blok (Ha / Pokok / Keduanya) & Rencana',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B))),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<ModeSatuanBlok>(
                      value: modeAktif,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Satuan Blok',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: ModeSatuanBlok.values
                          .map((m) => DropdownMenuItem(
                                value: m,
                                child: Text(modeSatuanBlokLabel(m),
                                    style: const TextStyle(fontSize: 12)),
                              ))
                          .toList(),
                      onChanged: (m) {
                        if (m == null) return;
                        setModal(() {
                          modeAktif = m;
                          satuanRenCtrl.text =
                              m == ModeSatuanBlok.pokok ? 'Pokok' : 'Ha';
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: blokKodeCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Kode Blok',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (modeAktif == ModeSatuanBlok.ha ||
                            modeAktif == ModeSatuanBlok.haDanPokok)
                          Expanded(
                            child: TextField(
                              controller: luasHaCtrl,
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
                      ],
                    ),
                                        if (modeAktif == ModeSatuanBlok.pokok ||
                        modeAktif == ModeSatuanBlok.haDanPokok) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: pokokCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah Pokok',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: rencanaCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Rencana Pekerjaan',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 92,
                          child: TextField(
                            controller: satuanRenCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Satuan',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                        'Data Material 1, 2, 3 + Tambah Material & Dosis',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B))),
                    const SizedBox(height: 6),
                    ...draftMaterials.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final mat = entry.value;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        color: const Color(0xFFF8FAFC),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Material ${idx + 1}: ${mat.nama}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Dosis: ${_fmtNum(mat.dosis)} ${mat.satuan} / ${mat.basisDosis}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFFB45309)),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red, size: 18),
                                onPressed: () => setModal(
                                    () => draftMaterials.removeAt(idx)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    TextField(
                      controller: matNamaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Material',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: matDosisCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Dosis',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 72,
                          child: TextField(
                            controller: matSatCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Satuan',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 86,
                          child: DropdownButtonFormField<String>(
                            value: matBasis,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Basis',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Ha', child: Text('Ha')),
                              DropdownMenuItem(
                                  value: 'Pokok', child: Text('Pokok')),
                            ],
                            onChanged: (v) {
                              if (v != null) setModal(() => matBasis = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () {
                        final nm = matNamaCtrl.text.trim();
                        if (nm.isEmpty) return;
                        setModal(() {
                          draftMaterials.add(
                            MasterMaterialDosis(
                              id: 'md_${DateTime.now().millisecondsSinceEpoch}_${draftMaterials.length}',
                              nama: nm,
                              satuan: matSatCtrl.text.trim().isEmpty
                                  ? 'L'
                                  : matSatCtrl.text.trim(),
                              dosis: pD(matDosisCtrl.text),
                              basisDosis: matBasis,
                            ),
                          );
                        });
                        matNamaCtrl.clear();
                        matDosisCtrl.text = '0';
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Material + Dosis'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final satRen = satuanRenCtrl.text.trim().isEmpty
                                  ? (modeAktif == ModeSatuanBlok.pokok
                                      ? 'Pokok'
                                      : 'Ha')
                                  : satuanRenCtrl.text.trim();
                              setModal(() {
                                _masterJenisKerja[pekDipilih] = cfg.copyWith(
                                  defaultModeSatuan: modeAktif,
                                  defaultSatuanRencana: satRen,
                                  defaultMaterials: draftMaterials
                                      .map((m) => m.copyWith())
                                      .toList(),
                                );
                                _kemandoran = kemDipilih;
                              });
                              if (mounted) setState(() {});
                              await _saveData(showSnack: true);
                            },
                            icon: const Icon(Icons.settings_suggest, size: 16),
                            label: const Text('Simpan Default',
                                style: TextStyle(fontSize: 11.5)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final kd = blokKodeCtrl.text.trim().toUpperCase();
                              if (kd.isEmpty) return;
                              final haVal = pD(luasHaCtrl.text);
                              final pkkVal = pI(pokokCtrl.text);
                              final satRen = satuanRenCtrl.text.trim().isEmpty
                                  ? (modeAktif == ModeSatuanBlok.pokok
                                      ? 'Pokok'
                                      : 'Ha')
                                  : satuanRenCtrl.text.trim();
                              final renVal = rencanaCtrl.text.trim().isEmpty
                                  ? (modeAktif == ModeSatuanBlok.pokok
                                      ? pkkVal.toDouble()
                                      : haVal)
                                  : pD(rencanaCtrl.text);

                              final baruBlok = MasterBlokKerja(
                                id: 'mbk_${_afdeling}_${pekDipilih}_$kd',
                                afdeling: _afdeling,
                                kemandoran: kemDipilih,
                                pekerjaan: pekDipilih,
                                kodeBlok: kd,
                                modeSatuan: modeAktif,
                                luasHa: haVal,
                                pokok: pkkVal,
                                rencanaPekerjaan: renVal,
                                satuanRencana: satRen,
                                materialList: draftMaterials
                                    .map((m) => m.copyWith())
                                    .toList(),
                              );

                              setModal(() {
                                _masterJenisKerja[pekDipilih] = cfg.copyWith(
                                  defaultModeSatuan: modeAktif,
                                  defaultSatuanRencana: satRen,
                                  defaultMaterials: draftMaterials
                                      .map((m) => m.copyWith())
                                      .toList(),
                                );
                                _kemandoran = kemDipilih;
                                final idx = _masterBlokKerja.indexWhere((x) =>
                                    x.afdeling == baruBlok.afdeling &&
                                    x.pekerjaan == baruBlok.pekerjaan &&
                                    x.kodeBlok == baruBlok.kodeBlok);
                                if (idx >= 0) {
                                  _masterBlokKerja[idx] = baruBlok;
                                } else {
                                  _masterBlokKerja.add(baruBlok);
                                }
                              });
                              if (mounted) setState(() {});
                              blokKodeCtrl.clear();
                              luasHaCtrl.clear();
                              pokokCtrl.clear();
                              rencanaCtrl.clear();
                              await _saveData(showSnack: true);
                            },
                            icon: const Icon(Icons.save, size: 16),
                            label: const Text('Simpan Blok',
                                style: TextStyle(fontSize: 11.5)),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    ...blokDiJenisIni.map((b) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Blok ${b.kodeBlok} • ${b.kemandoran} (${modeSatuanBlokLabel(b.modeSatuan)})',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Ha: ${_fmtNum(b.luasHa)} | Pokok: ${_fmtInt(b.pokok)} | Rencana: ${_fmtNum(b.rencanaEfektif)} ${b.satuanRencana} | Mat: ${b.materialList.length}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 18),
                            onPressed: () async {
                              setModal(() => _masterBlokKerja.remove(b));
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
    Future<void> _dialogFormBlokMenyesuaikanMaster({
    MaterialBlokItem? existing,
  }) async {
    String pek = existing?.pekerjaan ?? _activePekerjaan;
    bool isPupuk = pek.toLowerCase().contains('pupuk');

    MasterJenisKerjaConfig cfg = _masterJenisKerja[pek] ??
        MasterJenisKerjaConfig(
          namaPekerjaan: pek,
          defaultModeSatuan: ModeSatuanBlok.ha,
          defaultSatuanRencana: 'Ha',
          defaultMaterials: const [],
        );

    ModeSatuanBlok modeSatuan = existing?.modeSatuan ?? cfg.defaultModeSatuan;
    String kem = (existing?.kemandoran ?? '').isNotEmpty
        ? existing!.kemandoran
        : _kemandoran;

    final blokCtrl = TextEditingController(text: existing?.blok ?? '');
    final luasHaCtrl = TextEditingController(
        text: existing != null ? existing.luasHa.toString() : '');
    final pokokCtrl = TextEditingController(
        text: existing != null ? existing.pokok.toString() : '0');
    final sphCtrl = TextEditingController(
        text: existing != null && existing.sph > 0
            ? existing.sph.toString()
            : '136');
    final rencanaCtrl = TextEditingController(
        text: existing != null ? existing.planBlok.toString() : '');
    final satuanRenCtrl = TextEditingController(
        text: existing?.satuanPlan ?? cfg.defaultSatuanRencana);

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

    List<MaterialTambahanItem> inputMaterials = existing != null
        ? [
            MaterialTambahanItem(
              id: 'mat_utama_${existing.id}',
              nama: existing.namaMaterial,
              satuan: existing.satuanMaterial,
              dosis: existing.dosis,
              kebutuhan: existing.kebutuhanEfektif,
              pakaiHi: existing.pakaiMaterialHi,
              pakaiShi: existing.pakaiMaterialShi,
            ),
            ...existing.materialTambahan.map((m) => m.copyWith()),
          ]
        : cfg.defaultMaterials
            .map((m) => MaterialTambahanItem(
                  id: 'mat_${m.id}',
                  nama: m.nama,
                  satuan: m.satuan,
                  dosis: m.dosis,
                  kebutuhan: 0,
                  pakaiHi: 0,
                  pakaiShi: 0,
                ))
            .toList();

    double pD(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;
    int pI(String s) =>
        int.tryParse(s.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;

    void sinkronOtomatis() {
      isPupuk = pek.toLowerCase().contains('pupuk');
      _sinkronkanDariRealisasiHi(
        pekerjaan: pek,
        blok: blokCtrl.text.trim(),
        modeSatuan: modeSatuan,
        luasHa: pD(luasHaCtrl.text),
        pokok: pI(pokokCtrl.text),
        sph: pD(sphCtrl.text),
        rencana: pD(rencanaCtrl.text),
        hiVal: pD(hiCtrl.text),
        shiCtrl: shiCtrl,
        hiKgVal: pD(hiKgCtrl.text),
        shiKgCtrl: shiKgCtrl,
        hiPkkVal: pI(hiPkkCtrl.text),
        shiPkkCtrl: shiPkkCtrl,
        hiHaPupukVal: pD(hiHaPupukCtrl.text),
        shiHaPupukCtrl: shiHaPupukCtrl,
        materials: inputMaterials,
        excludeId: existing?.id,
      );
    }

    void terapkanMasterBlok(MasterBlokKerja mb, StateSetter setModal) {
      setModal(() {
        kem = mb.kemandoran.isNotEmpty ? mb.kemandoran : kem;
        blokCtrl.text = mb.kodeBlok;
        modeSatuan = mb.modeSatuan;
        luasHaCtrl.text = mb.luasHa.toString();
        pokokCtrl.text = mb.pokok.toString();
        rencanaCtrl.text = mb.rencanaEfektif.toString();
        satuanRenCtrl.text = mb.satuanRencana;
        inputMaterials = mb.materialList
            .map((m) => MaterialTambahanItem(
                  id: 'mat_${mb.kodeBlok}_${m.id}',
                  nama: m.nama,
                  satuan: m.satuan,
                  dosis: m.dosis,
                  kebutuhan: 0,
                  pakaiHi: 0,
                  pakaiShi: 0,
                ))
            .toList();
        sinkronOtomatis();
      });
    }

    Future<void> tambahMaterialManual(
        StateSetter setModal, BuildContext innerCtx) async {
      final nCtrl = TextEditingController();
      final sCtrl = TextEditingController(
          text: modeSatuan == ModeSatuanBlok.pokok ? 'Kg' : 'L');
      final dCtrl = TextEditingController(text: '0');

      final ok = await showDialog<bool>(
        context: innerCtx,
        builder: (dCtx) => AlertDialog(
          title: const Text('Tambah Material + Dosis',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Material',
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
            ],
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
      setModal(() {
        inputMaterials.add(
          MaterialTambahanItem(
            id: 'mat_man_${DateTime.now().millisecondsSinceEpoch}',
            nama: nCtrl.text.trim(),
            satuan: sCtrl.text.trim().isEmpty ? 'L' : sCtrl.text.trim(),
            dosis: pD(dCtrl.text),
            kebutuhan: 0,
            pakaiHi: 0,
            pakaiShi: 0,
          ),
        );
        sinkronOtomatis();
      });
    }
          final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModal) {
          final blokMasterTersedia = _masterBlokKerja
              .where((b) => b.afdeling == _afdeling && b.pekerjaan == pek)
              .toList();

          return AlertDialog(
            title: Text(
              existing == null
                  ? 'Input Realisasi (Auto dari HI) — $pek'
                  : 'Edit — ${existing.blok}',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: pek,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jenis Kerja',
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
                        pek = v;
                        isPupuk = v.toLowerCase().contains('pupuk');
                        cfg = _masterJenisKerja[pek] ?? cfg;
                        modeSatuan = cfg.defaultModeSatuan;
                        satuanRenCtrl.text = cfg.defaultSatuanRencana;
                        inputMaterials = cfg.defaultMaterials
                            .map((m) => MaterialTambahanItem(
                                  id: 'mat_${m.id}',
                                  nama: m.nama,
                                  satuan: m.satuan,
                                  dosis: m.dosis,
                                  kebutuhan: 0,
                                  pakaiHi: 0,
                                  pakaiShi: 0,
                                ))
                            .toList();
                        sinkronOtomatis();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _kemandoranList.contains(kem)
                        ? kem
                        : (_kemandoranList.isNotEmpty
                            ? _kemandoranList.first
                            : 'Kemandoran 1'),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kemandoran',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: _kemandoranList
                        .map((k) => DropdownMenuItem(
                            value: k,
                            child: Text(k,
                                style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModal(() => kem = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  if (blokMasterTersedia.isNotEmpty) ...[
                    DropdownButtonFormField<MasterBlokKerja>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Blok dari Master Kerja',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: blokMasterTersedia
                          .map((mb) => DropdownMenuItem(
                                value: mb,
                                child: Text(
                                  '${mb.kodeBlok} • Rencana ${_fmtNum(mb.rencanaEfektif)} ${mb.satuanRencana}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ))
                          .toList(),
                      onChanged: (mb) {
                        if (mb != null) terapkanMasterBlok(mb, setModal);
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: blokCtrl,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setModal(sinkronOtomatis),
                    decoration: const InputDecoration(
                      labelText: 'Kode Blok',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (modeSatuan == ModeSatuanBlok.ha ||
                      modeSatuan == ModeSatuanBlok.haDanPokok) ...[
                    TextField(
                      controller: luasHaCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setModal(sinkronOtomatis),
                      decoration: const InputDecoration(
                        labelText: 'Luas Blok (Ha)',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (modeSatuan == ModeSatuanBlok.pokok ||
                      modeSatuan == ModeSatuanBlok.haDanPokok) ...[
                    TextField(
                      controller: pokokCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setModal(sinkronOtomatis),
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Pokok',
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
                          controller: rencanaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setModal(sinkronOtomatis),
                          decoration: const InputDecoration(
                            labelText: 'Rencana Pekerjaan',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: satuanRenCtrl,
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
                  if (!isPupuk) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: hiCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModal(sinkronOtomatis),
                            decoration: InputDecoration(
                              labelText: 'Isi Realisasi HI (${satuanRenCtrl.text})',
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: shiCtrl,
                            readOnly: true,
                            decoration: InputDecoration(
                              labelText: 'SHI Otomatis (${satuanRenCtrl.text})',
                              isDense: true,
                              border: const OutlineInputBorder(),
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
                              labelText: 'Isi Kg HI',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: shiKgCtrl,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'SHI Kg (Auto)',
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
                              labelText: 'Isi Pokok HI',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: shiPkkCtrl,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'SHI Pokok (Auto)',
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
                              labelText: 'Ha HI (Auto/Isi)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: shiHaPupukCtrl,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'SHI Ha (Auto)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Material & Dosis (Auto dari HI)',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF064E3B))),
                      TextButton.icon(
                        onPressed: () =>
                            tambahMaterialManual(setModal, innerCtx),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text('+ Material',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                  ...inputMaterials.asMap().entries.map((entry) {
                    final i = entry.key;
                    final m = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      color: const Color(0xFFF8FAFC),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${i + 1}. ${m.nama} (Dosis ${_fmtNum(m.dosis)} ${m.satuan})',
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red, size: 16),
                                  onPressed: () => setModal(
                                      () => inputMaterials.removeAt(i)),
                                ),
                              ],
                            ),
                            Text(
                              'Keb: ${_fmtNum(m.kebutuhanEfektif)} ${m.satuan} | Pakai HI: ${_fmtNum(m.pakaiHi)} ${m.satuan} | SHI: ${_fmtNum(m.pakaiShi)} ${m.satuan} | Sisa: ${_fmtNum(m.sisaMaterial)} ${m.satuan}',
                              style: const TextStyle(
                                  fontSize: 11, color: Color(0xFFB45309)),
                            ),
                          ],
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

    final utama = inputMaterials.isNotEmpty
        ? inputMaterials.first
        : const MaterialTambahanItem(
            id: 'mat_default',
            nama: 'Material',
            satuan: 'L',
            dosis: 0,
            kebutuhan: 0,
            pakaiHi: 0,
            pakaiShi: 0,
          );
    final tambahan = inputMaterials.length > 1
        ? inputMaterials.sublist(1)
        : const <MaterialTambahanItem>[];

    final itemBaru = MaterialBlokItem(
      id: existing?.id ??
          '${pek}_${kode}_${DateTime.now().millisecondsSinceEpoch}',
      tanggal: DateFormat('dd-MM-yyyy').format(_tanggal),
      afdeling: _afdeling,
      kemandoran: kem,
      pekerjaan: pek,
      blok: kode,
      modeSatuan: modeSatuan,
      luasHa: pD(luasHaCtrl.text),
      pokok: pI(pokokCtrl.text),
      sph: pD(sphCtrl.text),
      planBlok: pD(rencanaCtrl.text),
      satuanPlan: satuanRenCtrl.text.trim().isEmpty
          ? (modeSatuan == ModeSatuanBlok.pokok ? 'Pokok' : 'Ha')
          : satuanRenCtrl.text.trim(),
      realisasiHi: pD(hiCtrl.text),
      realisasiShi: pD(shiCtrl.text),
      realisasiHiKg: pD(hiKgCtrl.text),
      realisasiShiKg: pD(shiKgCtrl.text),
      realisasiPokokHi: pI(hiPkkCtrl.text),
      realisasiPokokShi: pI(shiPkkCtrl.text),
      realisasiHaPupukHi: pD(hiHaPupukCtrl.text),
      realisasiHaPupukShi: pD(shiHaPupukCtrl.text),
      namaMaterial: utama.nama,
      satuanMaterial: utama.satuan,
      dosis: utama.dosis,
      kebutuhanMaterial: utama.kebutuhanEfektif,
      pakaiMaterialHi: utama.pakaiHi,
      pakaiMaterialShi: utama.pakaiShi,
      materialTambahan: tambahan,
    );

    setState(() {
      _kemandoran = kem;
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
    });

    await _saveData(showSnack: true);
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
              '▪ *Blok : ${r.blok}* (${_fmtNum(r.luasEfektif)} Ha | ${_fmtInt(r.pokok)} Pokok)')
          ..writeln('  Rekomendasi : ${_fmtNum(r.planBlok)} Kg')
          ..writeln(
              '  HI/SHI Kg   : ${_fmtNum(r.realisasiHiKg)} / ${_fmtNum(r.realisasiShiKg)} Kg')
          ..writeln(
              '  HI/SHI Pokok: ${_fmtInt(r.realisasiPokokHi)} / ${_fmtInt(r.realisasiPokokShi)} Pokok')
          ..writeln(
              '  HI/SHI Ha   : ${_fmtNum(r.realisasiHaPupukHi)} / ${_fmtNum(r.realisasiHaPupukShi)} Ha')
          ..writeln('  Sisa Ha     : ${_fmtNum(r.sisaHa)} Ha');
      } else {
        buf
          ..writeln('▪ *Blok : ${r.blok}* (${modeSatuanBlokLabel(r.modeSatuan)})')
          ..writeln(
              '  Rencana     : ${_fmtNum(r.planBlok)} ${r.satuanPlan}')
          ..writeln(
              '  Real HI/SHI : ${_fmtNum(r.realisasiHi)} / ${_fmtNum(r.realisasiShi)} ${r.satuanPlan}')
          ..writeln('  Sisa Ha     : ${_fmtNum(r.sisaHa)} Ha');
      }

      buf
        ..writeln('  *MATERIAL*')
        ..writeln(
            '  1. ${r.namaMaterial} (Dosis ${_fmtNum(r.dosis)} ${r.satuanMaterial}) HI/SHI: ${_fmtNum(r.pakaiMaterialHi)} / ${_fmtNum(r.pakaiMaterialShi)} ${r.satuanMaterial} | Sisa: ${_fmtNum(r.sisaMaterial)} ${r.satuanMaterial}');

      for (var i = 0; i < r.materialTambahan.length; i++) {
        final m = r.materialTambahan[i];
        buf.writeln(
            '  ${i + 2}. ${m.nama} (Dosis ${_fmtNum(m.dosis)} ${m.satuan}) HI/SHI: ${_fmtNum(m.pakaiHi)} / ${_fmtNum(m.pakaiShi)} ${m.satuan} | Sisa: ${_fmtNum(m.sisaMaterial)} ${m.satuan}');
      }
    }

    return buf.toString().trim();
  }

  String _susunRekapShiVsPlanWa() {
    final tglGaris = DateFormat('dd-MM-yyyy').format(_tanggal);
    final buf = StringBuffer()
      ..writeln('*REKAP RENCANA, REALISASI SHI & SISA*')
      ..writeln('Tanggal    : *$tglGaris*')
      ..writeln('Afdeling   : *$_afdeling*')
      ..writeln('══════════════════════════════');

    for (final p in _jenisPekerjaan) {
      final rowsHari = _listByPekerjaan(p);
      final ringHari = _ringkasanPekerjaan(p);
      final planMaster = _masterBlokKerja
          .where((m) => m.afdeling == _afdeling && m.pekerjaan == p)
          .fold<double>(0, (sum, m) => sum + m.rencanaEfektif);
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
        ..writeln('  • Rencana : ${_fmtNum(planEfektif)} (${rowsHari.length} blok)')
        ..writeln('  • SHI     : ${_fmtNum(shiUtama)}')
        ..writeln('  • Sisa    : ${_fmtNum(sisaUtama)}');
    }

    return buf.toString().trim();
  }

  String _susunPosterEleganWa() {
    final tglGaris = DateFormat('dd-MM-yyyy').format(_tanggal);
    final ring = _ringkasanPekerjaan(_activePekerjaan);
    final rows = _listByPekerjaan(_activePekerjaan);
    final isPupuk = _activePekerjaan.toLowerCase().contains('pupuk');

    final buf = StringBuffer()
      ..writeln('╔══════════════════════════════╗')
      ..writeln('   *KENCANA OPS • POSTER HARIAN*')
      ..writeln('╚══════════════════════════════╝')
      ..writeln('📅 Tanggal    : *$tglGaris*')
      ..writeln('🌿 Afdeling   : *$_afdeling*')
      ..writeln('👷 Kemandoran : *$_kemandoran*')
      ..writeln('🛠️ Pekerjaan  : *$_activePekerjaan*')
      ..writeln('──────────────────────────────')
      ..writeln('📊 *CAPAIAN UTAMA*')
      ..writeln(
          isPupuk
              ? '• HI / SHI Kg : *${_fmtNum(ring['hiKg'] ?? 0)} / ${_fmtNum(ring['shiKg'] ?? 0)} Kg*'
              : '• HI / SHI    : *${_fmtNum(ring['hi'] ?? 0)} / ${_fmtNum(ring['shi'] ?? 0)}*')
      ..writeln('• Sisa Ha     : *${_fmtNum(ring['sisaHa'] ?? 0)} Ha*')
      ..writeln('• Capaian     : *${_fmtNum(ring['persen'] ?? 0, dec: 1)}%*')
      ..writeln('──────────────────────────────');

    for (final r in rows) {
      buf.writeln(
          '▪ *${r.blok}* • Sisa ${_fmtNum(r.sisaHa)} Ha • ${_fmtNum(r.persenVsPlan, dec: 1)}%');
    }

    buf
      ..writeln('──────────────────────────────')
      ..writeln('_Auto Sync Realisasi HI • Kencana Ops_');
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
      final sheetMasterKerja = excel['Master_Blok_Kerja'];

      if (defaultSheet != null &&
          defaultSheet != 'Rekap_Total_Jenis_Kerja') {
        excel.delete(defaultSheet);
      }

      final tglStr = DateFormat('dd-MM-yyyy').format(_tanggal);

      sheetRekapJenis.appendRow([
        xls.TextCellValue('REKAP TOTAL MASING-MASING JENIS KERJA'),
        xls.TextCellValue('Tanggal: $tglStr'),
        xls.TextCellValue('Afdeling: $_afdeling'),
        xls.TextCellValue('Kemandoran: $_kemandoran'),
      ]);
      sheetRekapJenis.appendRow([
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Jumlah Blok'),
        xls.TextCellValue('Luas (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Rencana'),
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
          xls.IntCellValue((ring['pokok'] ?? 0).round()),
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

      sheetPerHari.appendRow([
        xls.TextCellValue('Tanggal'),
        xls.TextCellValue('Afdeling'),
        xls.TextCellValue('Kemandoran'),
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Opsi Blok'),
        xls.TextCellValue('Luas (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Rencana'),
        xls.TextCellValue('Satuan'),
        xls.TextCellValue('Realisasi HI'),
        xls.TextCellValue('Realisasi SHI'),
        xls.TextCellValue('Sisa Ha'),
        xls.TextCellValue('Pupuk HI (Kg)'),
        xls.TextCellValue('Pupuk SHI (Kg)'),
        xls.TextCellValue('Pokok HI'),
        xls.TextCellValue('Pokok SHI'),
        xls.TextCellValue('Ha Pupuk HI'),
        xls.TextCellValue('Ha Pupuk SHI'),
        xls.TextCellValue('Material Utama'),
        xls.TextCellValue('Dosis'),
        xls.TextCellValue('Kebutuhan'),
        xls.TextCellValue('Pakai HI'),
        xls.TextCellValue('Pakai SHI'),
        xls.TextCellValue('Sisa Material'),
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
          xls.TextCellValue(modeSatuanBlokLabel(r.modeSatuan)),
          xls.DoubleCellValue(r.luasEfektif),
          xls.IntCellValue(r.pokok),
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
          xls.TextCellValue(r.namaMaterial),
          xls.DoubleCellValue(r.dosis),
          xls.DoubleCellValue(r.kebutuhanEfektif),
          xls.DoubleCellValue(r.pakaiMaterialHi),
          xls.DoubleCellValue(r.pakaiMaterialShi),
          xls.DoubleCellValue(r.sisaMaterial),
          xls.TextCellValue(matTambStr),
        ]);
      }

      sheetMasterKerja.appendRow([
        xls.TextCellValue('Afdeling'),
        xls.TextCellValue('Kemandoran'),
        xls.TextCellValue('Jenis Pekerjaan'),
        xls.TextCellValue('Blok'),
        xls.TextCellValue('Opsi Blok'),
        xls.TextCellValue('Luas (Ha)'),
        xls.TextCellValue('Pokok'),
        xls.TextCellValue('Rencana'),
        xls.TextCellValue('Satuan'),
        xls.TextCellValue('Material & Dosis'),
      ]);

      for (final m in _masterBlokKerja) {
        final listMatStr = m.materialList
            .map((x) =>
                '${x.nama}:${_fmtNum(x.dosis)} ${x.satuan}/${x.basisDosis}')
            .join(' | ');
        sheetMasterKerja.appendRow([
          xls.TextCellValue(m.afdeling),
          xls.TextCellValue(m.kemandoran),
          xls.TextCellValue(m.pekerjaan),
          xls.TextCellValue(m.kodeBlok),
          xls.TextCellValue(modeSatuanBlokLabel(m.modeSatuan)),
          xls.DoubleCellValue(m.luasHa),
          xls.IntCellValue(m.pokok),
          xls.DoubleCellValue(m.rencanaEfektif),
          xls.TextCellValue(m.satuanRencana),
          xls.TextCellValue(listMatStr),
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

    final rencanaMasterAktif = _masterBlokKerja
        .where((m) => m.afdeling == _afdeling && m.pekerjaan == _activePekerjaan)
        .fold<double>(0, (sum, m) => sum + m.rencanaEfektif);
    final rencanaAcuanAktif =
        rencanaMasterAktif > 0 ? rencanaMasterAktif : (ringAktif['plan'] ?? 0);
    final shiAcuanAktif = isPupukAktif
        ? (ringAktif['shiKg'] ?? 0)
        : (ringAktif['shi'] ?? 0);
    final sisaAcuanAktif = (rencanaAcuanAktif - shiAcuanAktif) < 0
        ? 0.0
        : (rencanaAcuanAktif - shiAcuanAktif);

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
            Text('Master Jenis Kerja, Auto HI->SHI & Excel',
                style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Master Jenis Kerja & Blok',
            onPressed: _dialogMasterPerJenisKerja,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF065F46),
        foregroundColor: Colors.white,
        onPressed: () => _dialogFormBlokMenyesuaikanMaster(),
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
                        DropdownButtonFormField<String>(
                          value: _kemandoranList.contains(_kemandoran)
                              ? _kemandoran
                              : (_kemandoranList.isNotEmpty
                                  ? _kemandoranList.first
                                  : 'Kemandoran 1'),
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Kemandoran',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: _kemandoranList
                              .map((k) => DropdownMenuItem(
                                  value: k,
                                  child: Text(k,
                                      style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) async {
                            if (v == null) return;
                            setState(() => _kemandoran = v);
                            await _saveData();
                          },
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
                        'LAPORAN HARI INI & REKAP RENCANA VS SHI & SISA',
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
                        'Rencana: ${_fmtNum(rencanaAcuanAktif)} | SHI: ${_fmtNum(shiAcuanAktif)} | Sisa: ${_fmtNum(sisaAcuanAktif)} (${_fmtNum(ringAktif['persen'] ?? 0, dec: 1)}%)',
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
                                    'Blok ${item.blok} • ${item.kemandoran} (${modeSatuanBlokLabel(item.modeSatuan)})',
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
                                          _dialogFormBlokMenyesuaikanMaster(
                                              existing: item),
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
                                  ? 'Luas: ${_fmtNum(item.luasEfektif)} Ha | Pokok: ${_fmtInt(item.pokok)} | Rek: ${_fmtNum(item.planBlok)} Kg'
                                  : 'Ha: ${_fmtNum(item.luasEfektif)} | Pokok: ${_fmtInt(item.pokok)} | Rencana: ${_fmtNum(item.planBlok)} ${item.satuanPlan} | Sisa Ha: ${_fmtNum(item.sisaHa)} Ha',
                              style: const TextStyle(
                                  fontSize: 11.5, color: Colors.black87),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              itemPupuk
                                  ? 'Kg HI/SHI: ${_fmtNum(item.realisasiHiKg)} / ${_fmtNum(item.realisasiShiKg)} Kg | Pkk HI/SHI: ${_fmtInt(item.realisasiPokokHi)} / ${_fmtInt(item.realisasiPokokShi)} | Ha HI/SHI: ${_fmtNum(item.realisasiHaPupukHi)} / ${_fmtNum(item.realisasiHaPupukShi)} Ha | Sisa Ha: ${_fmtNum(item.sisaHa)} Ha'
                                  : 'Real HI/SHI: ${_fmtNum(item.realisasiHi)} / ${_fmtNum(item.realisasiShi)} ${item.satuanPlan} | Sisa Ha: ${_fmtNum(item.sisaHa)} Ha',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF065F46)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '1. ${item.namaMaterial} (Dosis ${_fmtNum(item.dosis)} ${item.satuanMaterial}) HI/SHI: ${_fmtNum(item.pakaiMaterialHi)} / ${_fmtNum(item.pakaiMaterialShi)} ${item.satuanMaterial} (Sisa: ${_fmtNum(item.sisaMaterial)} ${item.satuanMaterial})',
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309)),
                            ),
                            ...item.materialTambahan.asMap().entries.map((e) {
                              final idx = e.key + 2;
                              final m = e.value;
                              return Text(
                                '$idx. ${m.nama} (Dosis ${_fmtNum(m.dosis)} ${m.satuan}) HI/SHI: ${_fmtNum(m.pakaiHi)} / ${_fmtNum(m.pakaiShi)} ${m.satuan} (Sisa: ${_fmtNum(m.sisaMaterial)} ${m.satuan})',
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
                        onPressed: _dialogMasterPerJenisKerja,
                        icon: const Icon(Icons.tune, size: 18),
                        label: const Text('Master Kerja',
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
    final Map<String, String> _defaultSatuanMaterial = {
    'Chemis Gawangan': 'L',
    'Chemis CPT': 'L',
    'Oles Anak Kayu': 'L',
    'Pemupukan': 'Kg',
  };
}
