import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/cloud_sync_service.dart';

class _ItemRawatMaterial {
  String id;
  String namaPekerjaan;
  String blok;
  int pokok;
  double ha;
  double realisasiHi;
  double realisasiShi;
  String namaMaterial;
  String satuanMaterial;
  double materialHi;
  double materialShi;

  _ItemRawatMaterial({
    required this.id,
    required this.namaPekerjaan,
    required this.blok,
    required this.pokok,
    required this.ha,
    required this.realisasiHi,
    required this.realisasiShi,
    required this.namaMaterial,
    required this.satuanMaterial,
    required this.materialHi,
    required this.materialShi,
  });

  static double _toDouble(dynamic v, [double fallback = 0]) {
    if (v is num) return v.toDouble();
    if (v is String) {
      return double.tryParse(v.replaceAll(',', '.').trim()) ?? fallback;
    }
    return fallback;
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.round();
    if (v is String) {
      return int.tryParse(v.replaceAll('.', '').replaceAll(',', '').trim()) ??
          fallback;
    }
    return fallback;
  }

  factory _ItemRawatMaterial.fromJson(Map<String, dynamic> j) {
    return _ItemRawatMaterial(
      id: (j['id'] ?? '').toString(),
      namaPekerjaan: (j['namaPekerjaan'] ?? 'Pekerjaan Rawat').toString(),
      blok: (j['blok'] ?? '').toString(),
      pokok: _toInt(j['pokok']),
      ha: _toDouble(j['ha']),
      realisasiHi: _toDouble(j['realisasiHi']),
      realisasiShi: _toDouble(j['realisasiShi']),
      namaMaterial: (j['namaMaterial'] ?? 'Material').toString(),
      satuanMaterial: (j['satuanMaterial'] ?? 'Kg').toString(),
      materialHi: _toDouble(j['materialHi']),
      materialShi: _toDouble(j['materialShi']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'namaPekerjaan': namaPekerjaan,
        'blok': blok,
        'pokok': pokok,
        'ha': ha,
        'realisasiHi': realisasiHi,
        'realisasiShi': realisasiShi,
        'namaMaterial': namaMaterial,
        'satuanMaterial': satuanMaterial,
        'materialHi': materialHi,
        'materialShi': materialShi,
      };
}

class AbsensiKemandoranHubScreen extends StatefulWidget {
  final DateTime? initialTanggal;
  final String? initialKoperasi;
  final String? initialEstate;

  const AbsensiKemandoranHubScreen({
    super.key,
    this.initialTanggal,
    this.initialKoperasi,
    this.initialEstate,
  });

  @override
  State<AbsensiKemandoranHubScreen> createState() =>
      _AbsensiKemandoranHubScreenState();
}

class _AbsensiKemandoranHubScreenState
    extends State<AbsensiKemandoranHubScreen> {
  static const String _prefsKey = 'kencana_absensi_kemandoran_hub_v2';
  static const String _masterRosterKey = 'kencana_master_roster_absensi_v2';

  static const List<String> _statusOptions = [
    'Hadir',
    'Sakit',
    'Izin',
    'Alpha',
    'Cuti',
  ];

  late DateTime _tanggal;
  late String _koperasi;
  late String _estate;

  String _selectedMandor = 'Mandor Panen';
  String _selectedKategori = 'Panen';
  bool _isLoading = true;
  bool _isSaving = false;

  final List<String> _unitMasterList = [
    'KOP. BSP',
    'KOP. MSM',
    'PT. STN',
    'Plasma BSP',
    'Plasma MSM',
  ];

  final List<String> _mandorList = [
    'Mandor Panen',
    'Mandor Chemis',
    'Mandor Rawat',
    'Mandor Transport',
  ];

  final Map<String, List<String>> _kategoriPerMandor = {
    'Mandor Panen': ['Panen', 'Kutipan Brondolan', 'Langsir'],
    'Mandor Chemis': ['Chemis Gawangan', 'Chemis Piringan', 'Semprot'],
    'Mandor Rawat': ['Tebas Gawangan', 'Pruning', 'Pemupukan'],
    'Mandor Transport': ['Muat TBS', 'Angkut PKS', 'Restan'],
  };

  Map<String, List<String>> _masterAnggota = {};
  Map<String, String> _kehadiranHarian = {};
  Map<String, String> _catatanHarian = {};
  Map<String, List<_ItemRawatMaterial>> _rawatMaterialHarian = {};

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _kategoriBaruController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tanggal = widget.initialTanggal ?? DateTime.now();

    final rawKop = (widget.initialKoperasi ?? '').trim();
    final upperKop = rawKop.toUpperCase();
    if (upperKop.contains('MSM')) {
      _koperasi = upperKop.contains('KOP') ? 'KOP. MSM' : 'Plasma MSM';
    } else if (upperKop.contains('STN')) {
      _koperasi = 'PT. STN';
    } else if (upperKop.contains('BSP')) {
      _koperasi = upperKop.contains('KOP') ? 'KOP. BSP' : 'Plasma BSP';
    } else if (rawKop.isNotEmpty) {
      _koperasi = rawKop;
    } else {
      _koperasi = 'KOP. BSP';
    }

    if (!_unitMasterList.contains(_koperasi)) {
      _unitMasterList.add(_koperasi);
    }

    _estate = (widget.initialEstate ?? '').trim().isNotEmpty
        ? widget.initialEstate!.trim()
        : 'PT. STN';

    _loadHubData();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kategoriBaruController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  String _fmtNum(double v) => NumberFormat('#,##0.##', 'id_ID').format(v);
  String _fmtInt(int v) => NumberFormat('#,##0', 'id_ID').format(v);

  String _tglKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  String _rosterKey() => '$_koperasi|$_selectedMandor|$_selectedKategori';

  String _absenKey(String nama) =>
      '${_tglKey(_tanggal)}|$_koperasi|$_selectedMandor|$_selectedKategori|$nama';

  String _scopeKey() =>
      '${_tglKey(_tanggal)}|$_koperasi|$_selectedMandor|$_selectedKategori';

  Map<String, List<String>> _parseRosterMap(dynamic rawMap) {
    final res = <String, List<String>>{};
    if (rawMap is Map) {
      rawMap.forEach((k, v) {
        if (v is List) {
          res[k.toString()] = v
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }
      });
    }
    return res;
  }

  Future<void> _loadHubData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();

      final rawMaster = prefs.getString(_masterRosterKey);
      if (rawMaster != null && rawMaster.isNotEmpty) {
        _masterAnggota = _parseRosterMap(jsonDecode(rawMaster));
      }

      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;

        if (decoded['unitMasterList'] is List) {
          final loadedUnits = (decoded['unitMasterList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (loadedUnits.isNotEmpty) {
            _unitMasterList
              ..clear()
              ..addAll(loadedUnits);
          }
        }

        if (decoded['mandorList'] is List) {
          final loadedMandor = (decoded['mandorList'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (loadedMandor.isNotEmpty) {
            _mandorList
              ..clear()
              ..addAll(loadedMandor);
          }
        }

        if (decoded['kategoriPerMandor'] is Map) {
          final mapKat = decoded['kategoriPerMandor'] as Map<String, dynamic>;
          _kategoriPerMandor.clear();
          mapKat.forEach((k, v) {
            if (v is List) {
              _kategoriPerMandor[k] = v
                  .map((item) => item.toString().trim())
                  .where((item) => item.isNotEmpty)
                  .toList();
            }
          });
        }

        if (decoded['masterAnggota'] is Map) {
          final fromHub = _parseRosterMap(decoded['masterAnggota']);
          fromHub.forEach((k, listNama) {
            final merged = <String>{
              ...?_masterAnggota[k],
              ...listNama,
            }.toList();
            _masterAnggota[k] = merged;
          });
        }

        if (decoded['kehadiranHarian'] is Map) {
          final mapAbsen = decoded['kehadiranHarian'] as Map<String, dynamic>;
          _kehadiranHarian = mapAbsen.map(
            (k, v) => MapEntry(k, v.toString()),
          );
        }

        if (decoded['catatanHarian'] is Map) {
          final mapNote = decoded['catatanHarian'] as Map<String, dynamic>;
          _catatanHarian = mapNote.map(
            (k, v) => MapEntry(k, v.toString()),
          );
        }

        if (decoded['rawatMaterialHarian'] is Map) {
          final mapRawat =
              decoded['rawatMaterialHarian'] as Map<String, dynamic>;
          _rawatMaterialHarian.clear();
          mapRawat.forEach((k, v) {
            if (v is List) {
              _rawatMaterialHarian[k] = v
                  .whereType()
                  .map((item) => _ItemRawatMaterial.fromJson(
                      Map<String, dynamic>.from(item)))
                  .toList();
            }
          });
        }
      }

      if (!_unitMasterList.contains(_koperasi)) {
        _unitMasterList.add(_koperasi);
      }
      if (!_mandorList.contains(_selectedMandor)) {
        _selectedMandor = _mandorList.first;
      }
      final kats = _currentKategoriList();
      if (!kats.contains(_selectedKategori)) {
        _selectedKategori = kats.first;
      }
      _catatanController.text = _catatanHarian[_scopeKey()] ?? '';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _persistHubData({bool showSnack = false}) async {
    setState(() => _isSaving = true);
    try {
      _catatanHarian[_scopeKey()] = _catatanController.text.trim();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_masterRosterKey, jsonEncode(_masterAnggota));

      final rawatJson = <String, dynamic>{};
      _rawatMaterialHarian.forEach((k, items) {
        rawatJson[k] = items.map((e) => e.toJson()).toList();
      });

      final payload = jsonEncode({
        'updatedAt': DateTime.now().toIso8601String(),
        'unitMasterList': _unitMasterList,
        'mandorList': _mandorList,
        'kategoriPerMandor': _kategoriPerMandor,
        'masterAnggota': _masterAnggota,
        'kehadiranHarian': _kehadiranHarian,
        'catatanHarian': _catatanHarian,
        'rawatMaterialHarian': rawatJson,
      });
      await prefs.setString(_prefsKey, payload);

      if (showSnack && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF065F46),
            content: Text('Master data, absensi & rawat tersimpan.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
  
