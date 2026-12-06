import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  /// Key: `unit|mandor|kategori` -> daftar nama anggota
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

  Future<void> _loadHubData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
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
          final mapAnggota = decoded['masterAnggota'] as Map<String, dynamic>;
          _masterAnggota = mapAnggota.map(
            (k, v) => MapEntry(
              k,
              v is List
                  ? v
                      .map((item) => item.toString().trim())
                      .where((item) => item.isNotEmpty)
                      .toList()
                  : <String>[],
            ),
          );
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
      final payload = jsonEncode({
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
            content: Text('Absensi Kemandoran tersimpan di perangkat.'),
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

  Future<void> _hapusAnggota(String nama) async {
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

  String _susunLaporanWa() {
    final tglStr = DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(_tanggal);
    final anggota = _currentAnggotaList();
    final catatan = _catatanController.text.trim();

    int hadir = 0;
    int sakit = 0;
    int izin = 0;
    int alpha = 0;
    int cuti = 0;

    final buf = StringBuffer()
      ..writeln('*ABSENSI KEMANDORAN HUB*')
      ..writeln('Tanggal  : $tglStr')
      ..writeln('Unit     : $_koperasi ($_estate)')
      ..writeln('Mandor   : $_selectedMandor')
      ..writeln('Kategori : $_selectedKategori')
      ..writeln('--------------------------------');

    if (anggota.isEmpty) {
      buf.writeln('Belum ada anggota terdaftar pada kategori ini.');
    } else {
      for (int i = 0; i < anggota.length; i++) {
        final nama = anggota[i];
        final st = _kehadiranHarian[_absenKey(nama)] ?? 'Hadir';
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
        buf.writeln('${i + 1}. $nama — *$st*');
      }
    }

    buf
      ..writeln('--------------------------------')
      ..writeln(
          'Rekap: H=$hadir | S=$sakit | I=$izin | A=$alpha | C=$cuti (Total: ${anggota.length})');

    if (catatan.isNotEmpty) {
      buf.writeln('Catatan: $catatan');
    }

    return buf.toString().trim();
  }

  Future<void> _bagikanKeWa() async {
    await _persistHubData();
    await Share.share(_susunLaporanWa());
  }
    @override
  Widget build(BuildContext context) {
    final anggota = _currentAnggotaList();
    final kategoriList = _currentKategoriList();
    final tglLabel = DateFormat('dd MMM yyyy', 'id_ID').format(_tanggal);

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
              'Master Anggota • Kategori Mandor • Offline First',
              style: TextStyle(fontSize: 10.5, color: Color(0xFFA7F3D0)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Simpan Absensi',
            onPressed: _isSaving ? null : () => _persistHubData(showSnack: true),
            icon: const Icon(Icons.save_rounded),
          ),
          IconButton(
            tooltip: 'Bagikan Rekap WA',
            onPressed: _bagikanKeWa,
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
                                  final kats = _kategoriPerMandor[val] ?? ['Umum'];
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
                        'Hadir: $hadirCount  •  Absen/Ket: $tidakHadirCount  •  Total: ${anggota.length}',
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
                          hintText: 'Tambah nama anggota / pekerja...',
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
                      'Belum ada anggota pada unit, mandor, dan kategori ini. Ketik nama di atas lalu tekan Tambah.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontSize: 12.5),
                    ),
                  )
                else
                  ...anggota.map((nama) {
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
                                nama,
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
                              tooltip: 'Hapus dari master',
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 20),
                              onPressed: () => _hapusAnggota(nama),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 8),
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
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _bagikanKeWa,
                  icon: const Icon(Icons.share),
                  label: const Text(
                    'Simpan & Bagikan Rekap WA',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
    );
  }
}
