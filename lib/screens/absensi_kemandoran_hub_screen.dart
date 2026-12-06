import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/cloud_sync_service.dart';

class _ItemRawatMaterial {
  String id;
  String templateJenis;
  String namaPekerjaan;
  String blok;
  double haHi;
  double haShi;
  int pokokHi;
  int pokokShi;
  String namaMaterial;
  String satuanMaterial;
  double materialHi;
  double materialShi;

  _ItemRawatMaterial({
    required this.id,
    required this.templateJenis,
    required this.namaPekerjaan,
    required this.blok,
    required this.haHi,
    required this.haShi,
    required this.pokokHi,
    required this.pokokShi,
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
    final legacyHa = _toDouble(j['ha']);
    final legacyPokok = _toInt(j['pokok']);
    final legacyRealHi = _toDouble(j['realisasiHi']);
    final legacyRealShi = _toDouble(j['realisasiShi']);

    return _ItemRawatMaterial(
      id: (j['id'] ?? '').toString(),
      templateJenis: (j['templateJenis'] ?? 'Chemis').toString(),
      namaPekerjaan: (j['namaPekerjaan'] ?? 'Pekerjaan Rawat').toString(),
      blok: (j['blok'] ?? '').toString(),
      haHi: j.containsKey('haHi')
          ? _toDouble(j['haHi'])
          : (legacyRealHi > 0 ? legacyRealHi : legacyHa),
      haShi: j.containsKey('haShi')
          ? _toDouble(j['haShi'])
          : (legacyRealShi > 0 ? legacyRealShi : legacyHa),
      pokokHi: j.containsKey('pokokHi') ? _toInt(j['pokokHi']) : legacyPokok,
      pokokShi: j.containsKey('pokokShi') ? _toInt(j['pokokShi']) : legacyPokok,
      namaMaterial: (j['namaMaterial'] ?? 'Herbisida').toString(),
      satuanMaterial: (j['satuanMaterial'] ?? 'L').toString(),
      materialHi: _toDouble(j['materialHi']),
      materialShi: _toDouble(j['materialShi']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateJenis': templateJenis,
        'namaPekerjaan': namaPekerjaan,
        'blok': blok,
        'haHi': haHi,
        'haShi': haShi,
        'pokokHi': pokokHi,
        'pokokShi': pokokShi,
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
  static const String _prefsKey = 'kencana_absensi_kemandoran_hub_v3';
  static const String _masterRosterKey = 'kencana_master_roster_absensi_v3';

  static const List<String> _statusOptions = [
    'Hadir',
    'Sakit',
    'Izin',
    'Alpha',
    'Cuti',
  ];

  static const Map<String, Map<String, String>> _rawatTemplates = {
    'Chemis': {
      'pekerjaan': 'Chemis Gawangan / Piringan',
      'material': 'Glifosat / Paraquat',
      'satuan': 'L',
    },
    'Pupuk': {
      'pekerjaan': 'Pemupukan Pokok',
      'material': 'Pupuk (MOP / RP / Kieserite)',
      'satuan': 'Kg',
    },
    'Oles Anak Kayu': {
      'pekerjaan': 'Oles Anak Kayu',
      'material': 'Bahan Oles Anak Kayu',
      'satuan': 'L',
    },
  };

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
    'Mandor Chemis': ['Chemis', 'Chemis Gawangan', 'Chemis Piringan'],
    'Mandor Rawat': ['Pupuk', 'Oles Anak Kayu', 'Tebas Gawangan', 'Pruning'],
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

  List<String> _currentKategoriList() {
    final list = _kategoriPerMandor[_selectedMandor];
    if (list == null || list.isEmpty) {
      return ['Umum'];
    }
    return list;
  }

  List<String> _currentAnggotaList() {
    return List<String>.from(_masterAnggota[_rosterKey()] ?? const <String>[]);
  }

  List<_ItemRawatMaterial> _currentRawatList() {
    return List<_ItemRawatMaterial>.from(
        _rawatMaterialHarian[_scopeKey()] ?? const <_ItemRawatMaterial>[]);
  }

  void _migrasikanKeyMasterDanAbsensi({
    String? oldUnit,
    String? newUnit,
    String? oldMandor,
    String? newMandor,
    String? oldKat,
    String? newKat,
  }) {
    final uOld = oldUnit ?? _koperasi;
    final uNew = newUnit ?? _koperasi;
    final mOld = oldMandor ?? _selectedMandor;
    final mNew = newMandor ?? _selectedMandor;
    final kOld = oldKat ?? _selectedKategori;
    final kNew = newKat ?? _selectedKategori;

    final oldRosterKey = '$uOld|$mOld|$kOld';
    final newRosterKey = '$uNew|$mNew|$kNew';

    if (oldRosterKey != newRosterKey &&
        _masterAnggota.containsKey(oldRosterKey)) {
      final listLama = List<String>.from(_masterAnggota.remove(oldRosterKey)!);
      final gabungan = <String>{
        ...?_masterAnggota[newRosterKey],
        ...listLama,
      }.toList();
      _masterAnggota[newRosterKey] = gabungan;
    }

    final oldScopePrefix = '${_tglKey(_tanggal)}|$uOld|$mOld|$kOld';
    final newScopePrefix = '${_tglKey(_tanggal)}|$uNew|$mNew|$kNew';

    if (oldScopePrefix != newScopePrefix) {
      final absenKeysToMove = _kehadiranHarian.keys
          .where((k) => k.startsWith('$oldScopePrefix|'))
          .toList();
      for (final ak in absenKeysToMove) {
        final suffix = ak.substring(oldScopePrefix.length);
        final val = _kehadiranHarian.remove(ak);
        if (val != null) {
          _kehadiranHarian['$newScopePrefix$suffix'] = val;
        }
      }

      if (_catatanHarian.containsKey(oldScopePrefix)) {
        _catatanHarian[newScopePrefix] =
            _catatanHarian.remove(oldScopePrefix)!;
      }

      if (_rawatMaterialHarian.containsKey(oldScopePrefix)) {
        final items = _rawatMaterialHarian.remove(oldScopePrefix)!;
        _rawatMaterialHarian[newScopePrefix] = [
          ...?_rawatMaterialHarian[newScopePrefix],
          ...items,
        ];
      }
    }
  }
    Future<void> _sinkronCloud({bool showSnack = false}) async {
    await _persistHubData(showSnack: false);
    if (!mounted) return;
    setState(() => _isSaving = true);
    try {
      await CloudSyncService.pullAndMergeFromCloud();
      await _loadHubData();
      if (showSnack && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF065F46),
            content: Text('Sinkronisasi cloud & master data selesai.'),
          ),
        );
      }
    } catch (_) {
      if (showSnack && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.orange,
            content: Text('Data tersimpan lokal. Cloud akan dicoba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pilihTanggal() async {
    await _persistHubData();
    if (!mounted) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _tanggal = picked;
        _catatanController.text = _catatanHarian[_scopeKey()] ?? '';
      });
    }
  }

  Future<void> _bukaEditSeluruhMasterDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setModalState) {
          final currentKats = List<String>.from(_currentKategoriList());
          final currentRoster = List<String>.from(_currentAnggotaList());

          Future<void> editStringItem({
            required String title,
            required String initialValue,
            required Future<void> Function(String baru) onSaved,
          }) async {
            final ctrl = TextEditingController(text: initialValue);
            final baru = await showDialog<String>(
              context: innerCtx,
              builder: (dCtx) => AlertDialog(
                title: Text(title),
                content: TextField(
                  controller: ctrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dCtx),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(dCtx, ctrl.text.trim()),
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            );
            if (baru != null && baru.isNotEmpty && baru != initialValue) {
              await onSaved(baru);
              setModalState(() {});
              if (mounted) setState(() {});
              await _persistHubData();
            }
          }

          return AlertDialog(
            title: const Text(
              'Pengaturan & Edit Master Data',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Master Unit / Koperasi',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...List.generate(_unitMasterList.length, (i) {
                      final u = _unitMasterList[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(u),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Color(0xFF1D4ED8)),
                          onPressed: () => editStringItem(
                            title: 'Edit Nama Unit',
                            initialValue: u,
                            onSaved: (baru) async {
                              _migrasikanKeyMasterDanAbsensi(
                                  oldUnit: u, newUnit: baru);
                              _unitMasterList[i] = baru;
                              if (_koperasi == u) _koperasi = baru;
                            },
                          ),
                        ),
                      );
                    }),
                    const Divider(),
                    const Text('2. Master Mandor',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...List.generate(_mandorList.length, (i) {
                      final m = _mandorList[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(m),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Color(0xFF1D4ED8)),
                          onPressed: () => editStringItem(
                            title: 'Edit Nama Mandor',
                            initialValue: m,
                            onSaved: (baru) async {
                              final kats = _kategoriPerMandor.remove(m);
                              _mandorList[i] = baru;
                              if (kats != null) {
                                _kategoriPerMandor[baru] = kats;
                                for (final k in kats) {
                                  _migrasikanKeyMasterDanAbsensi(
                                    oldMandor: m,
                                    newMandor: baru,
                                    oldKat: k,
                                    newKat: k,
                                  );
                                }
                              }
                              if (_selectedMandor == m) {
                                _selectedMandor = baru;
                              }
                            },
                          ),
                        ),
                      );
                    }),
                    const Divider(),
                    Text('3. Kategori ($_selectedMandor)',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...List.generate(currentKats.length, (i) {
                      final k = currentKats[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(k),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Color(0xFF1D4ED8)),
                          onPressed: () => editStringItem(
                            title: 'Edit Kategori Kerja',
                            initialValue: k,
                            onSaved: (baru) async {
                              _migrasikanKeyMasterDanAbsensi(
                                  oldKat: k, newKat: baru);
                              final list =
                                  List<String>.from(_currentKategoriList());
                              if (i < list.length) list[i] = baru;
                              _kategoriPerMandor[_selectedMandor] = list;
                              if (_selectedKategori == k) {
                                _selectedKategori = baru;
                              }
                            },
                          ),
                        ),
                      );
                    }),
                    const Divider(),
                    Text('4. Master Anggota Absensi (${_rosterKey()})',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...List.generate(currentRoster.length, (i) {
                      final nama = currentRoster[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${i + 1}. $nama'),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit, color: Color(0xFF1D4ED8)),
                          onPressed: () => editStringItem(
                            title: 'Edit Nama Anggota Absensi',
                            initialValue: nama,
                            onSaved: (baru) async {
                              final key = _rosterKey();
                              final list = List<String>.from(
                                  _masterAnggota[key] ?? const []);
                              if (i < list.length) list[i] = baru;
                              _masterAnggota[key] = list;
                              final oldK = _absenKey(nama);
                              final newK = _absenKey(baru);
                              if (_kehadiranHarian.containsKey(oldK)) {
                                _kehadiranHarian[newK] =
                                    _kehadiranHarian.remove(oldK)!;
                              }
                            },
                          ),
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
                child: const Text('Selesai'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _tambahAnggota() async {
    final nama = _namaController.text.trim();
    if (nama.isEmpty) return;

    final key = _rosterKey();
    final list = List<String>.from(_masterAnggota[key] ?? const <String>[]);
    if (!list.contains(nama)) {
      list.add(nama);
      _masterAnggota[key] = list;
    }
    _kehadiranHarian[_absenKey(nama)] ??= 'Hadir';
    _namaController.clear();

    setState(() {});
    await _persistHubData();
  }

  Future<void> _editNamaAnggota(int index, String namaLama) async {
    final ctrl = TextEditingController(text: namaLama);
    final namaBaru = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Nama Anggota'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama Pekerja',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (namaBaru == null || namaBaru.isEmpty || namaBaru == namaLama) return;

    final key = _rosterKey();
    final list = List<String>.from(_masterAnggota[key] ?? const <String>[]);
    if (index >= 0 && index < list.length) {
      list[index] = namaBaru;
      _masterAnggota[key] = list;
    }

    final oldAbsenKey = _absenKey(namaLama);
    final newAbsenKey = _absenKey(namaBaru);
    if (_kehadiranHarian.containsKey(oldAbsenKey)) {
      _kehadiranHarian[newAbsenKey] = _kehadiranHarian[oldAbsenKey]!;
      _kehadiranHarian.remove(oldAbsenKey);
    }

    setState(() {});
    await _persistHubData();
  }

  Future<void> _hapusNamaAnggota(String nama) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Nama Anggota?'),
        content: Text('Hapus "$nama" dari master absensi $_selectedMandor?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (yakin != true) return;

    final key = _rosterKey();
    final list = List<String>.from(_masterAnggota[key] ?? const <String>[])
      ..remove(nama);
    _masterAnggota[key] = list;
    _kehadiranHarian.remove(_absenKey(nama));

    setState(() {});
    await _persistHubData();
  }

  Future<void> _setStatusAnggota(String nama, String status) async {
    setState(() {
      _kehadiranHarian[_absenKey(nama)] = status;
    });
    await _persistHubData();
  }

  Future<void> _setSemuaHadir() async {
    final anggota = _currentAnggotaList();
    if (anggota.isEmpty) return;
    setState(() {
      for (final nama in anggota) {
        _kehadiranHarian[_absenKey(nama)] = 'Hadir';
      }
    });
    await _persistHubData(showSnack: true);
  }

  Future<void> _dialogTambahKategori() async {
    _kategoriBaruController.clear();
    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tambah Kategori ($_selectedMandor)'),
        content: TextField(
          controller: _kategoriBaruController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Contoh: Chemis / Pupuk / Oles Anak Kayu',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, _kategoriBaruController.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (hasil != null && hasil.isNotEmpty) {
      final list = List<String>.from(_currentKategoriList());
      if (!list.contains(hasil)) {
        list.add(hasil);
        _kategoriPerMandor[_selectedMandor] = list;
      }
      setState(() {
        _selectedKategori = hasil;
        _catatanController.text = _catatanHarian[_scopeKey()] ?? '';
      });
      await _persistHubData();
    }
  }
   String _deteksiTemplateAwal(_ItemRawatMaterial? existing) {
    if (existing != null &&
        _rawatTemplates.containsKey(existing.templateJenis)) {
      return existing.templateJenis;
    }
    final katLower = _selectedKategori.toLowerCase();
    if (katLower.contains('pupuk')) return 'Pupuk';
    if (katLower.contains('oles') || katLower.contains('kayu')) {
      return 'Oles Anak Kayu';
    }
    return 'Chemis';
  }

  Future<void> _formItemRawatMaterial({_ItemRawatMaterial? existing}) async {
    String selectedTpl = _deteksiTemplateAwal(existing);
    final tplInit = _rawatTemplates[selectedTpl] ?? _rawatTemplates['Chemis']!;

    final kerjaCtrl = TextEditingController(
        text: existing?.namaPekerjaan ?? tplInit['pekerjaan']!);
    final blokCtrl = TextEditingController(text: existing?.blok ?? '');
    final haHiCtrl = TextEditingController(
        text: existing != null ? existing.haHi.toString() : '0');
    final haShiCtrl = TextEditingController(
        text: existing != null ? existing.haShi.toString() : '0');
    final pokokHiCtrl = TextEditingController(
        text: existing != null ? '${existing.pokokHi}' : '0');
    final pokokShiCtrl = TextEditingController(
        text: existing != null ? '${existing.pokokShi}' : '0');
    final matNamaCtrl = TextEditingController(
        text: existing?.namaMaterial ?? tplInit['material']!);
    final satuanCtrl = TextEditingController(
        text: existing?.satuanMaterial ?? tplInit['satuan']!);
    final matHiCtrl = TextEditingController(
        text: existing != null ? existing.materialHi.toString() : '0');
    final matShiCtrl = TextEditingController(
        text: existing != null ? existing.materialShi.toString() : '0');

    double parseD(TextEditingController c) =>
        double.tryParse(c.text.replaceAll(',', '.').trim()) ?? 0;
    int parseI(TextEditingController c) =>
        int.tryParse(c.text.replaceAll('.', '').replaceAll(',', '').trim()) ??
        0;

    final disimpan = await showDialog<_ItemRawatMaterial>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setFormState) {
          void terapkanTemplate(String tplKey) {
            final tpl = _rawatTemplates[tplKey];
            setFormState(() {
              selectedTpl = tplKey;
              if (tpl != null) {
                kerjaCtrl.text = tpl['pekerjaan']!;
                matNamaCtrl.text = tpl['material']!;
                satuanCtrl.text = tpl['satuan']!;
              }
            });
          }

          return AlertDialog(
            title: Text(existing == null
                ? 'Tambah Pekerjaan Rawat (Template HI/SHI)'
                : 'Edit Pekerjaan Rawat (Template HI/SHI)'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pilih Template Pekerjaan Rawat:',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _rawatTemplates.keys.map((tplName) {
                      final active = selectedTpl == tplName;
                      return ChoiceChip(
                        label: Text(tplName,
                            style: const TextStyle(fontSize: 11.5)),
                        selected: active,
                        selectedColor: const Color(0xFF065F46),
                        labelStyle: TextStyle(
                          color: active ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => terapkanTemplate(tplName),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: kerjaCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nama Pekerjaan Rawat',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: blokCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Blok', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: haHiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Realisasi Ha (HI)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: haShiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Realisasi Ha (SHI)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: pokokHiCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Pokok (HI)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: pokokShiCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Pokok (SHI)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: matNamaCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Nama Material',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: satuanCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Satuan',
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: matHiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Material (HI)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: matShiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Material (SHI)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  final namaKerja = kerjaCtrl.text.trim().isEmpty
                      ? selectedTpl
                      : kerjaCtrl.text.trim();
                  final item = _ItemRawatMaterial(
                    id: existing?.id ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    templateJenis: selectedTpl,
                    namaPekerjaan: namaKerja,
                    blok:
                        blokCtrl.text.trim().isEmpty ? '-' : blokCtrl.text.trim(),
                    haHi: parseD(haHiCtrl),
                    haShi: parseD(haShiCtrl),
                    pokokHi: parseI(pokokHiCtrl),
                    pokokShi: parseI(pokokShiCtrl),
                    namaMaterial: matNamaCtrl.text.trim().isEmpty
                        ? 'Material'
                        : matNamaCtrl.text.trim(),
                    satuanMaterial: satuanCtrl.text.trim().isEmpty
                        ? 'Kg'
                        : satuanCtrl.text.trim(),
                    materialHi: parseD(matHiCtrl),
                    materialShi: parseD(matShiCtrl),
                  );
                  Navigator.pop(ctx, item);
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );

    if (disimpan == null) return;

    final key = _scopeKey();
    final list = List<_ItemRawatMaterial>.from(
        _rawatMaterialHarian[key] ?? const <_ItemRawatMaterial>[]);
    final idx = list.indexWhere((e) => e.id == disimpan.id);
    if (idx >= 0) {
      list[idx] = disimpan;
    } else {
      list.add(disimpan);
    }
    _rawatMaterialHarian[key] = list;

    setState(() {});
    await _persistHubData(showSnack: true);
  }

  Future<void> _hapusItemRawat(_ItemRawatMaterial item) async {
    final key = _scopeKey();
    final list = List<_ItemRawatMaterial>.from(
        _rawatMaterialHarian[key] ?? const <_ItemRawatMaterial>[])
      ..removeWhere((e) => e.id == item.id);
    _rawatMaterialHarian[key] = list;
    setState(() {});
    await _persistHubData();
  }

  Map<String, Map<String, int>> _hitungRekapSemuaMandor() {
    final tglPrefix = '${_tglKey(_tanggal)}|$_koperasi|';
    final hasil = <String, Map<String, int>>{};

    for (final mandor in _mandorList) {
      final kats = _kategoriPerMandor[mandor] ?? const ['Umum'];
      int hadir = 0;
      int sakit = 0;
      int izin = 0;
      int alpha = 0;
      int cuti = 0;

      for (final kat in kats) {
        final roster = _masterAnggota['$_koperasi|$mandor|$kat'] ?? const [];
        for (final nama in roster) {
          final key = '$tglPrefix$mandor|$kat|$nama';
          final st = _kehadiranHarian[key] ?? 'Hadir';
          switch (st) {
            case 'Sakit':
              sakit++;
              break;
            case 'Izin':
              izin++;
              break;
            case 'Alpha':
              alpha++;
              break;
            case 'Cuti':
              cuti++;
              break;
            default:
              hadir++;
          }
        }
      }

      hasil[mandor] = {
        'total': hadir + sakit + izin + alpha + cuti,
        'hadir': hadir,
        'sakit': sakit,
        'izin': izin,
        'alpha': alpha,
        'cuti': cuti,
      };
    }

    return hasil;
  }

  String _susunLaporanAsistenWa() {
    final tglStr = DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(_tanggal);
    final rekap = _hitungRekapSemuaMandor();
    final rawatItems = _currentRawatList();

    int grandTotal = 0;
    int grandHadir = 0;

    final buf = StringBuffer()
      ..writeln('*LAPORAN ABSENSI & RAWAT ASISTEN*')
      ..writeln('Tanggal : $tglStr')
      ..writeln('Unit    : $_koperasi ($_estate)')
      ..writeln('====================================');

    rekap.forEach((mandor, d) {
      final total = d['total'] ?? 0;
      final hadir = d['hadir'] ?? 0;
      final persen = total > 0 ? ((hadir / total) * 100) : 0.0;
      grandTotal += total;
      grandHadir += hadir;

      buf.writeln(
        '*$mandor*: TK *$total* | Hadir *$hadir* (*${persen.toStringAsFixed(1)}%* [H:${d['hadir']} S:${d['sakit']} I:${d['izin']} A:${d['alpha']} C:${d['cuti']}])',
      );
    });

    final grandPersen =
        grandTotal > 0 ? ((grandHadir / grandTotal) * 100) : 0.0;

    buf
      ..writeln('------------------------------------')
      ..writeln(
          'TOTAL TK: *$grandTotal* | HADIR: *$grandHadir* (*${grandPersen.toStringAsFixed(1)}%*)');

    if (rawatItems.isNotEmpty) {
      buf
        ..writeln('====================================')
        ..writeln('*PEKERJAAN RAWAT & MATERIAL (HI / SHI)*');
      for (final item in rawatItems) {
        buf.writeln(
          '- *${item.namaPekerjaan}* [${item.templateJenis}] | Blok ${item.blok} | Ha HI/SHI: ${_fmtNum(item.haHi)} / ${_fmtNum(item.haShi)} | Pokok HI/SHI: ${_fmtInt(item.pokokHi)} / ${_fmtInt(item.pokokShi)} | ${item.namaMaterial} HI/SHI: ${_fmtNum(item.materialHi)} / ${_fmtNum(item.materialShi)} ${item.satuanMaterial}',
        );
      }
    }

    final catatan = _catatanController.text.trim();
    if (catatan.isNotEmpty) {
      buf.writeln('Catatan: $catatan');
    }

    return buf.toString().trim();
  }

  Future<void> _bagikanLaporanAsistenWa() async {
    await _persistHubData();
    await Share.share(_susunLaporanAsistenWa());
  }

  Future<void> _bukaPosterAbsensi() async {
    await _persistHubData();
    if (!mounted) return;
    final tglStr = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final rekap = _hitungRekapSemuaMandor();
    final rawatItems = _currentRawatList();

    int grandTotal = 0;
    int grandHadir = 0;
    rekap.forEach((_, d) {
      grandTotal += d['total'] ?? 0;
      grandHadir += d['hadir'] ?? 0;
    });
    final grandPersen =
        grandTotal > 0 ? ((grandHadir / grandTotal) * 100) : 0.0;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          margin: const EdgeInsets.only(top: 56),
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
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'PT KENCANA AGRI • AREA 4',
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
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'POSTER ABSENSI & RAWAT KEMANDORAN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Unit: $_koperasi • TK: $grandTotal • Hadir: $grandHadir (${grandPersen.toStringAsFixed(1)}%)',
                        style: const TextStyle(
                          color: Color(0xFFA7F3D0),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...rekap.entries.map((entry) {
                        final d = entry.value;
                        final t = d['total'] ?? 0;
                        final h = d['hadir'] ?? 0;
                        final p = t > 0 ? ((h / t) * 100) : 0.0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                'TK $t | H $h (${p.toStringAsFixed(1)}%)',
                                style: const TextStyle(
                                  color: Color(0xFFFACC15),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                  );
                      }),
                      if (rawatItems.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'RAWAT & MATERIAL (HI / SHI)',
                          style: TextStyle(
                            color: Color(0xFFFACC15),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...rawatItems.map((r) => Text(
                              '• ${r.namaPekerjaan} (Blok ${r.blok}): Ha ${_fmtNum(r.haHi)}/${_fmtNum(r.haShi)} | Pokok ${_fmtInt(r.pokokHi)}/${_fmtInt(r.pokokShi)} | ${r.namaMaterial} ${_fmtNum(r.materialHi)}/${_fmtNum(r.materialShi)} ${r.satuanMaterial}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            )),
                      ],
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _bagikanLaporanAsistenWa();
                        },
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('Kirim Teks WA'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
    @override
  Widget build(BuildContext context) {
    final anggota = _currentAnggotaList();
    final kategoriList = _currentKategoriList();
    final rawatList = _currentRawatList();
    final tglLabel = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final rekapSemuaMandor = _hitungRekapSemuaMandor();

    final unitDropdownItems = <String>{
      ..._unitMasterList,
      _koperasi,
    }.toList();

    int hadirCount = 0;
    int tidakHadirCount = 0;
    for (final nama in anggota) {
      final st = _kehadiranHarian[_absenKey(nama)] ?? 'Hadir';
      if (st == 'Hadir') {
        hadirCount++;
      } else {
        tidakHadirCount++;
      }
    }

    int grandTotalTk = 0;
    int grandHadirTk = 0;
    rekapSemuaMandor.forEach((_, d) {
      grandTotalTk += d['total'] ?? 0;
      grandHadirTk += d['hadir'] ?? 0;
    });
    final grandPersen =
        grandTotalTk > 0 ? ((grandHadirTk / grandTotalTk) * 100) : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF042F2E),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ABSENSI KEMANDORAN HUB',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
            ),
            Text(
              'Master Data • Absensi • Template Rawat HI/SHI',
              style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan & Edit Master Data',
            onPressed: _bukaEditSeluruhMasterDialog,
            icon: const Icon(Icons.edit_note_rounded),
          ),
          IconButton(
            tooltip: 'Simpan & Sync Cloud',
            onPressed:
                _isSaving ? null : () => _sinkronCloud(showSnack: true),
            icon: const Icon(Icons.cloud_sync),
          ),
          IconButton(
            tooltip: 'Poster Rekap',
            onPressed: _bukaPosterAbsensi,
            icon: const Icon(Icons.image_outlined),
          ),
          IconButton(
            tooltip: 'Bagikan Rekap WA',
            onPressed: _bagikanLaporanAsistenWa,
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF064E3B)),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pilihTanggal,
                                icon: const Icon(Icons.calendar_today,
                                    size: 16),
                                label: Text('Tgl: $tglLabel'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _koperasi,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Unit / Koperasi',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: unitDropdownItems
                                    .map((u) => DropdownMenuItem(
                                          value: u,
                                          child: Text(u,
                                              overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (val) async {
                                  if (val == null) return;
                                  await _persistHubData();
                                  setState(() {
                                    _koperasi = val;
                                    _catatanController.text =
                                        _catatanHarian[_scopeKey()] ?? '';
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedMandor,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Mandor',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: _mandorList
                                    .map((m) => DropdownMenuItem(
                                          value: m,
                                          child: Text(m,
                                              overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (val) async {
                                  if (val == null) return;
                                  await _persistHubData();
                                  final kats =
                                      _kategoriPerMandor[val] ?? ['Umum'];
                                  setState(() {
                                    _selectedMandor = val;
                                    _selectedKategori = kats.first;
                                    _catatanController.text =
                                        _catatanHarian[_scopeKey()] ?? '';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: kategoriList.contains(_selectedKategori)
                                    ? _selectedKategori
                                    : kategoriList.first,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Kategori Kerja',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                                items: kategoriList
                                    .map((k) => DropdownMenuItem(
                                          value: k,
                                          child: Text(k,
                                              overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (val) async {
                                  if (val == null) return;
                                  await _persistHubData();
                                  setState(() {
                                    _selectedKategori = val;
                                    _catatanController.text =
                                        _catatanHarian[_scopeKey()] ?? '';
                                  });
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tambah Kategori',
                              onPressed: _dialogTambahKategori,
                              icon: const Icon(Icons.add_circle,
                                  color: Color(0xFF064E3B)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF064E3B),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Hadir: $hadirCount  •  Absen: $tidakHadirCount  •  TK: ${anggota.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFACC15),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: _setSemuaHadir,
                        icon: const Icon(Icons.done_all, size: 16),
                        label: const Text('Semua Hadir',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _namaController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Tambah nama ke master absensi...',
                          filled: true,
                          fillColor: Colors.white,
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _tambahAnggota(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF064E3B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                      ),
                      onPressed: _tambahAnggota,
                      child: const Text('Tambah'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (anggota.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Belum ada anggota di master data untuk unit, mandor, dan kategori ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontSize: 12.5),
                    ),
                  )
                else
                  ...List.generate(anggota.length, (index) {
                    final nama = anggota[index];
                    final status = _kehadiranHarian[_absenKey(nama)] ?? 'Hadir';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${index + 1}. $nama',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            DropdownButton<String>(
                              value: _statusOptions.contains(status)
                                  ? status
                                  : 'Hadir',
                              underline: const SizedBox.shrink(),
                              items: _statusOptions
                                  .map((st) => DropdownMenuItem(
                                        value: st,
                                        child: Text(st,
                                            style:
                                                const TextStyle(fontSize: 12.5)),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  _setStatusAnggota(nama, val);
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Edit Nama',
                              icon: const Icon(Icons.edit_outlined,
                                  color: Color(0xFF1D4ED8), size: 20),
                              onPressed: () => _editNamaAnggota(index, nama),
                            ),
                            IconButton(
                              tooltip: 'Hapus Nama',
                              icon: const Icon(Icons.person_remove_outlined,
                                  color: Colors.red, size: 20),
                              onPressed: () => _hapusNamaAnggota(nama),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 10),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'PEKERJAAN RAWAT & MATERIAL (HI/SHI)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF064E3B),
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF064E3B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                              ),
                              onPressed: () => _formItemRawatMaterial(),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Template Rawat',
                                  style: TextStyle(fontSize: 11.5)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (rawatList.isEmpty)
                          const Text(
                            'Belum ada item pekerjaan rawat. Tekan "Template Rawat" untuk memilih Chemis, Pupuk, atau Oles Anak Kayu (Blok, Ha HI/SHI, Pokok HI/SHI & Material HI/SHI).',
                            style:
                                TextStyle(fontSize: 12, color: Colors.black54),
                          )
                        else
                          ...rawatList.map((item) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFBBF7D0)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${item.namaPekerjaan} (${item.templateJenis}) • Blok ${item.blok}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13,
                                              color: Color(0xFF064E3B),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Edit Item Rawat',
                                          icon: const Icon(Icons.edit,
                                              size: 18,
                                              color: Color(0xFF1D4ED8)),
                                          onPressed: () => _formItemRawatMaterial(
                                              existing: item),
                                        ),
                                        IconButton(
                                          tooltip: 'Hapus Item Rawat',
                                          icon: const Icon(Icons.delete_outline,
                                              size: 18, color: Colors.red),
                                          onPressed: () =>
                                              _hapusItemRawat(item),
                                        ),
                  ],
                                    ),
                                    Text(
                                      'Ha HI/SHI: ${_fmtNum(item.haHi)} / ${_fmtNum(item.haShi)} | Pokok HI/SHI: ${_fmtInt(item.pokokHi)} / ${_fmtInt(item.pokokShi)}',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Material (${item.namaMaterial}): HI ${_fmtNum(item.materialHi)} ${item.satuanMaterial} | SHI ${_fmtNum(item.materialShi)} ${item.satuanMaterial}',
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF047857)),
                                    ),
                                  ],
                                ),
                              )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'REKAP LAPORAN ASISTEN (SEMUA MANDOR)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF064E3B),
                              ),
                            ),
                            Text(
                              'Total TK: $grandTotalTk (${grandPersen.toStringAsFixed(1)}%)',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        ...rekapSemuaMandor.entries.map((entry) {
                          final d = entry.value;
                          final total = d['total'] ?? 0;
                          final hadir = d['hadir'] ?? 0;
                          final persen =
                              total > 0 ? ((hadir / total) * 100) : 0.0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Text(
                                  'TK: $total | Hadir: $hadir | ${persen.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 12),
                        Text(
                          'Gabungan Hadir: $grandHadirTk dari $grandTotalTk TK (${grandPersen.toStringAsFixed(1)}%)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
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
                    labelText: 'Catatan Lapangan / Keterangan Absensi',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) {
                    _catatanHarian[_scopeKey()] = val;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF064E3B),
                          side: const BorderSide(color: Color(0xFF064E3B)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _bukaPosterAbsensi,
                        icon: const Icon(Icons.image_outlined),
                        label: const Text(
                          'Poster',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _bagikanLaporanAsistenWa,
                        icon: const Icon(Icons.share),
                        label: const Text(
                          'Simpan & Share Laporan WA',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }  
