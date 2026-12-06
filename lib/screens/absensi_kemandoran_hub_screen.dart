import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/cloud_sync_service.dart';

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
  static const String _prefsKey = 'kencana_absensi_kemandoran_hub_v1';
  static const String _masterRosterKey = 'kencana_master_roster_absensi_v1';

  static const List<String> _unitOptions = [
    'KOP. BSP',
    'KOP. MSM',
    'PT. STN',
    'Plasma BSP',
    'Plasma MSM',
  ];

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

  /// Key: `unit|mandor|kategori` -> daftar nama anggota di master data
  Map<String, List<String>> _masterAnggota = {};

  /// Key: `yyyy-MM-dd|unit|mandor|kategori|nama` -> status kehadiran
  Map<String, String> _kehadiranHarian = {};

  /// Key: `yyyy-MM-dd|unit|mandor|kategori` -> catatan harian
  Map<String, String> _catatanHarian = {};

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

  String _tglKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  String _rosterKey() => '$_koperasi|$_selectedMandor|$_selectedKategori';

  String _absenKey(String nama) =>
      '${_tglKey(_tanggal)}|$_koperasi|$_selectedMandor|$_selectedKategori|$nama';

  String _noteKey() =>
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
        final decodedMaster = jsonDecode(rawMaster);
        _masterAnggota = _parseRosterMap(decodedMaster);
      }

      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;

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
      }

      if (!_mandorList.contains(_selectedMandor)) {
        _selectedMandor = _mandorList.first;
      }
      final kats = _currentKategoriList();
      if (!kats.contains(_selectedKategori)) {
        _selectedKategori = kats.first;
      }
      _catatanController.text = _catatanHarian[_noteKey()] ?? '';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _persistHubData({bool showSnack = false}) async {
    setState(() => _isSaving = true);
    try {
      _catatanHarian[_noteKey()] = _catatanController.text.trim();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_masterRosterKey, jsonEncode(_masterAnggota));

      final payload = jsonEncode({
        'updatedAt': DateTime.now().toIso8601String(),
        'mandorList': _mandorList,
        'kategoriPerMandor': _kategoriPerMandor,
        'masterAnggota': _masterAnggota,
        'kehadiranHarian': _kehadiranHarian,
        'catatanHarian': _catatanHarian,
      });
      await prefs.setString(_prefsKey, payload);

      if (showSnack && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF065F46),
            content: Text('Master data & absensi tersimpan di perangkat.'),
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
            content: Text('Master data & absensi berhasil disinkronkan.'),
          ),
        );
      }
    } catch (_) {
      if (showSnack && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.orange,
            content:
                Text('Tersimpan lokal. Sinkronisasi cloud akan dicoba lagi.'),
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
        _catatanController.text = _catatanHarian[_noteKey()] ?? '';
      });
    }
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
            hintText: 'Contoh: Chemis Piringan / Langsir',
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
        _catatanController.text = _catatanHarian[_noteKey()] ?? '';
      });
      await _persistHubData();
    }
  }

  Map<String, Map<String, int>> _hitungRekapSemuaMandor() {
    final tglPrefix = '${_tglKey(_tanggal)}|$_koperasi|';
    final hasil = <String, Map<String, int>>{};

    for (final mandor in _mandorList) {
      final kats = _kategoriPerMandor[mandor] ?? const ['Umum'];
      final namaUnik = <String>{};
      for (final kat in kats) {
        final roster = _masterAnggota['$_koperasi|$mandor|$kat'] ?? const [];
        namaUnik.addAll(roster);
      }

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

      final totalTk = hadir + sakit + izin + alpha + cuti;
      hasil[mandor] = {
        'total': totalTk,
        'hadir': hadir,
        'sakit': sakit,
        'izin': izin,
        'alpha': alpha,
        'cuti': cuti,
        'anggotaUnik': namaUnik.length,
      };
    }

    return hasil;
  }

  String _susunLaporanAsistenWa() {
    final tglStr = DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(_tanggal);
    final rekap = _hitungRekapSemuaMandor();

    int grandTotal = 0;
    int grandHadir = 0;
    int grandTidakHadir = 0;

    final buf = StringBuffer()
      ..writeln('*LAPORAN ABSENSI ASISTEN (ALL MANDOR)*')
      ..writeln('Tanggal : $tglStr')
      ..writeln('Unit    : $_koperasi ($_estate)')
      ..writeln('====================================');

    rekap.forEach((mandor, d) {
      final total = d['total'] ?? 0;
      final hadir = d['hadir'] ?? 0;
      final tidakHadir = total - hadir;
      final persen = total > 0 ? ((hadir / total) * 100) : 0.0;

      grandTotal += total;
      grandHadir += hadir;
      grandTidakHadir += tidakHadir;

      buf.writeln(
        '*$mandor*: Total TK *$total* | Hadir *$hadir* | Absen *$tidakHadir* (*${persen.toStringAsFixed(1)}%* [H:${d['hadir']} S:${d['sakit']} I:${d['izin']} A:${d['alpha']} C:${d['cuti']}])',
      );
    });

    final grandPersen =
        grandTotal > 0 ? ((grandHadir / grandTotal) * 100) : 0.0;

    buf
      ..writeln('====================================')
      ..writeln('TOTAL TK KESELURUHAN : *$grandTotal*')
      ..writeln('TOTAL HADIR          : *$grandHadir*')
      ..writeln('TOTAL TIDAK HADIR    : *$grandTidakHadir*')
      ..writeln('PERSENTASE KEHADIRAN : *${grandPersen.toStringAsFixed(1)}%*');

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
      builder: (ctx) => Container(
        margin: const EdgeInsets.only(top: 60),
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFFF8FAFC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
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
                    'POSTER REKAP ABSENSI KEMANDORAN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Unit: $_koperasi • Total TK: $grandTotal • Hadir: $grandHadir (${grandPersen.toStringAsFixed(1)}%)',
                    style: const TextStyle(
                      color: Color(0xFFA7F3D0),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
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
  }
    @override
  Widget build(BuildContext context) {
    final anggota = _currentAnggotaList();
    final kategoriList = _currentKategoriList();
    final tglLabel = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);
    final rekapSemuaMandor = _hitungRekapSemuaMandor();

    final unitDropdownItems = <String>{
      ..._unitOptions,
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
              'Master Anggota • Rekap Asisten • Cloud Sync',
              style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0)),
            ),
          ],
        ),
        actions: [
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
                                        _catatanHarian[_noteKey()] ?? '';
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
                                        _catatanHarian[_noteKey()] ?? '';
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
                                        _catatanHarian[_noteKey()] ?? '';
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
                    _catatanHarian[_noteKey()] = val;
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
}
