import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/ops_models.dart';
import '../services/absensi_report_service.dart';
import '../services/storage_service.dart';

class AbsensiScreen extends StatefulWidget {
  final DateTime? initialTanggal;
  final String? initialAfdeling;
  final String? initialEstate;

  const AbsensiScreen({
    super.key,
    this.initialTanggal,
    this.initialAfdeling,
    this.initialEstate,
  });

  @override
  State<AbsensiScreen> createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _posterKey = GlobalKey();

  DateTime _tanggal = DateTime.now();
  String _afdeling = 'Plasma BSP';
  String _estate = 'PT.STN';
  String _kemandoran = 'Mas Budi';
  KategoriAbsensi _kategori = KategoriAbsensi.tkPanen;
  String _subRawat = 'Semprot & TK Manual';
  final TextEditingController _catatanCtrl = TextEditingController();

  List<String> _mandorList = ['Mas Budi'];
  List<KaryawanKemandoran> _masterKaryawan = [];
  List<ItemAbsensiKaryawan> _anggotaAbsensi = [];
  List<String> _fotoPaths = [];
  List<LaporanAbsensiHarian> _riwayatHariIni = [];
  String? _editingId;
  bool _loading = true;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tanggal = widget.initialTanggal ?? DateTime.now();
    if (widget.initialAfdeling != null && widget.initialAfdeling!.isNotEmpty) {
      _afdeling = widget.initialAfdeling!;
    }
    if (widget.initialEstate != null && widget.initialEstate!.isNotEmpty) {
      _estate = widget.initialEstate!;
    }
    _muatDataAwal();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  bool _samaTanggal(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _muatDataAwal() async {
    setState(() => _loading = true);
    final mandor = await StorageService.getMandorList();
    final masterKar = await StorageService.getKaryawanAbsensiList();
    final semuaLap = await StorageService.getLaporanAbsensiList();

    final hariIni = semuaLap
        .where((l) =>
            _samaTanggal(l.tanggal, _tanggal) &&
            l.afdeling.toLowerCase() == _afdeling.toLowerCase())
        .toList();

    if (!mounted) return;
    setState(() {
      _mandorList = mandor.isNotEmpty ? mandor : ['Mas Budi'];
      if (!_mandorList.contains(_kemandoran)) {
        _kemandoran = _mandorList.first;
      }
      _masterKaryawan = masterKar;
      _riwayatHariIni = hariIni;
      if (_anggotaAbsensi.isEmpty) {
        _isiAnggotaDariMaster(tampilkanPesan: false);
      }
      _loading = false;
    });
  }
    void _isiAnggotaDariMaster({bool tampilkanPesan = true}) {
    final cocok = _masterKaryawan
        .where((k) =>
            k.kemandoran.toLowerCase().trim() ==
                _kemandoran.toLowerCase().trim() &&
            k.kategori == _kategori)
        .toList();

    setState(() {
      _anggotaAbsensi = cocok
          .map((k) => ItemAbsensiKaryawan(
                karyawanId: k.id,
                nama: k.nama,
                status: StatusKehadiran.hadir,
              ))
          .toList();
    });

    if (tampilkanPesan && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cocok.isEmpty
                ? 'Belum ada master anggota untuk $_kemandoran (${_kategori.name}). Tambah manual di bawah.'
                : 'Memuat ${cocok.length} anggota dari Master Data.',
          ),
        ),
      );
    }
  }

  void _setSemuaHadir() {
    setState(() {
      for (final a in _anggotaAbsensi) {
        a.status = StatusKehadiran.hadir;
      }
    });
  }

  Future<void> _tambahAnggotaManual() async {
    final ctrl = TextEditingController();
    final nama = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Anggota Absensi'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama Karyawan / Pekerja',
            hintText: 'Contoh: Budi Santoso',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );

    if (nama != null && nama.isNotEmpty) {
      setState(() {
        _anggotaAbsensi.add(ItemAbsensiKaryawan(
          karyawanId: 'man_${DateTime.now().microsecondsSinceEpoch}',
          nama: nama,
          status: StatusKehadiran.hadir,
        ));
      });
    }
  }

  Future<void> _pilihFoto(ImageSource source) async {
    if (_fotoPaths.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 4 foto bukti absensi.')),
      );
      return;
    }

    try {
      if (source == ImageSource.gallery) {
        final sisaKuota = 4 - _fotoPaths.length;
        final pickedList = await _picker.pickMultiImage(imageQuality: 80);
        if (pickedList.isNotEmpty) {
          final tambahan =
              pickedList.take(sisaKuota).map((x) => x.path).toList();
          setState(() => _fotoPaths.addAll(tambahan));
          if (pickedList.length > sisaKuota && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Hanya $sisaKuota foto ditambahkan (batas maksimal 4 foto).',
                ),
              ),
            );
          }
        }
      } else {
        final shot = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
          preferredCameraDevice: CameraDevice.rear,
        );
        if (shot != null) {
          setState(() => _fotoPaths.add(shot.path));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto: $e')),
        );
      }
    }
  }

  void _hapusFoto(int index) {
    setState(() {
      if (index >= 0 && index < _fotoPaths.length) {
        _fotoPaths.removeAt(index);
      }
    });
  }

  Future<void> _simpanAbsensi() async {
    if (_anggotaAbsensi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi atau muat minimal 1 nama anggota absensi.'),
        ),
      );
      return;
    }

    if (_fotoPaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wajib melampirkan minimal 1 foto absensi (maks. 4 foto).'),
        ),
      );
      return;
    }

    final lap = LaporanAbsensiHarian(
      id: _editingId ?? 'abs_${DateTime.now().millisecondsSinceEpoch}',
      tanggal: _tanggal,
      afdeling: _afdeling.trim().isEmpty ? 'Plasma BSP' : _afdeling.trim(),
      estate: _estate.trim().isEmpty ? 'PT.STN' : _estate.trim(),
      kemandoran: _kemandoran,
      kategori: _kategori,
      subRawat: _kategori == KategoriAbsensi.tkRawat ? _subRawat : '',
      anggotaList: List<ItemAbsensiKaryawan>.from(_anggotaAbsensi),
      fotoPaths: _fotoPaths.take(4).toList(),
      catatan: _catatanCtrl.text.trim(),
    );

    await StorageService.saveLaporanAbsensi(lap);
    await _muatDataAwal();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan absensi berhasil disimpan ke riwayat hari ini.'),
      ),
    );
    _tabController.animateTo(1);
  }

  String _kodeStatus(StatusKehadiran s) {
    switch (s) {
      case StatusKehadiran.hadir:
        return 'H';
      case StatusKehadiran.sakit:
        return 'S';
      case StatusKehadiran.izin:
        return 'I';
      case StatusKehadiran.cuti:
        return 'C';
      case StatusKehadiran.mangkir:
        return 'M';
      case StatusKehadiran.training:
        return 'T';
      case StatusKehadiran.masukBaru:
        return 'B';
      case StatusKehadiran.keluar:
        return 'K';
    }
  }

  String _labelKategoriDropdown(KategoriAbsensi k) {
    switch (k) {
      case KategoriAbsensi.supervisi:
        return '1. Supervisi';
      case KategoriAbsensi.tkPanen:
        return '2. TK Panen';
      case KategoriAbsensi.tkRawat:
        return '3. TK Rawat';
      case KategoriAbsensi.tkLoading:
        return '4. TK Loading';
    }
  }

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _tanggal = picked;
        _anggotaAbsensi = [];
      });
      await _muatDataAwal();
    }
  }

  Future<void> _bagikanRekapDanPoster(
    List<LaporanAbsensiHarian> daftarRekap,
    List<String> fotoPoster,
  ) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final teksWa = AbsensiReportService.buildTeksRekapAsisten(
        tanggal: _tanggal,
        afdeling: _afdeling,
        estate: _estate,
        laporanHariIni: daftarRekap,
        totalFoto: fotoPoster.length,
      );
      await AbsensiReportService.sharePosterAndText(
        boundaryKey: _posterKey,
        captionText: teksWa,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }
    @override
  Widget build(BuildContext context) {
    final rekapHariIni =
        AbsensiReportService.hitungRekapKategori(_riwayatHariIni);
    final fotoGabunganHariIni = <String>[];
    for (final l in _riwayatHariIni) {
      for (final f in l.fotoPaths) {
        if (!fotoGabunganHariIni.contains(f) && fotoGabunganHariIni.length < 4) {
          fotoGabunganHariIni.add(f);
        }
      }
    }
    final fotoUntukPoster =
        fotoGabunganHariIni.isNotEmpty ? fotoGabunganHariIni : _fotoPaths;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF042F2E),
        foregroundColor: Colors.white,
        title: const Text(
          'Absensi & Rekap Asisten',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFACC15),
          labelColor: const Color(0xFFFACC15),
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Input Kemandoran'),
            Tab(text: 'Rekap & Poster WA'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTabInput(),
                _buildTabRekapDanPoster(rekapHariIni, fotoUntukPoster),
              ],
            ),
    );
  }

  Widget _buildTabInput() {
    int hadir = 0;
    int absen = 0;
    for (final a in _anggotaAbsensi) {
      if (a.status == StatusKehadiran.keluar) continue;
      if (a.status == StatusKehadiran.hadir ||
          a.status == StatusKehadiran.training ||
          a.status == StatusKehadiran.masukBaru) {
        hadir++;
      } else {
        absen++;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pilihTanggal,
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          '${AbsensiReportService.namaHari(_tanggal)}, ${AbsensiReportService.formatTglGaris(_tanggal)}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: _afdeling,
                        decoration: const InputDecoration(
                          labelText: 'Afdeling',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) => _afdeling = v,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        initialValue: _estate,
                        decoration: const InputDecoration(
                          labelText: 'Estate',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) => _estate = v,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _kemandoran,
                        decoration: const InputDecoration(
                          labelText: 'Kemandoran',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: _mandorList
                            .map((m) =>
                                DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _kemandoran = val);
                            _isiAnggotaDariMaster(tampilkanPesan: false);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<KategoriAbsensi>(
                        value: _kategori,
                        decoration: const InputDecoration(
                          labelText: 'Kategori TK',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: KategoriAbsensi.values
                            .map((k) => DropdownMenuItem(
                                  value: k,
                                  child: Text(_labelKategoriDropdown(k)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _kategori = val);
                            _isiAnggotaDariMaster(tampilkanPesan: false);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (_kategori == KategoriAbsensi.tkRawat) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _subRawat,
                    decoration: const InputDecoration(
                      labelText: 'Sub Kategori Rawat',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'Semprot & TK Manual',
                          child: Text('Semprot & TK Manual')),
                      DropdownMenuItem(
                          value: 'Semprot', child: Text('Semprot')),
                      DropdownMenuItem(
                          value: 'TK Manual', child: Text('TK Manual')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _subRawat = v);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
                Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Foto Absensi (${_fotoPaths.length}/4 • Min. 1)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _fotoPaths.length >= 4
                              ? null
                              : () => _pilihFoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt, size: 18),
                          label: const Text('Kamera'),
                        ),
                        TextButton.icon(
                          onPressed: _fotoPaths.length >= 4
                              ? null
                              : () => _pilihFoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library, size: 18),
                          label: const Text('Unggah'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_fotoPaths.isEmpty)
                  Container(
                    height: 90,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: const Text(
                      'Belum ada foto. Ambil foto apel/lapangan atau unggah (1 - 4 foto).',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  SizedBox(
                    height: 105,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _fotoPaths.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (ctx, idx) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(_fotoPaths[idx]),
                              width: 105,
                              height: 105,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _hapusFoto(idx),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black87,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'Anggota ($hadir Hadir • $absen Absen)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () =>
                              _isiAnggotaDariMaster(tampilkanPesan: true),
                          child: const Text('Muat Master'),
                        ),
                        TextButton(
                          onPressed: _setSemuaHadir,
                          child: const Text('Semua Hadir'),
                        ),
                        IconButton(
                          onPressed: _tambahAnggotaManual,
                          icon: const Icon(Icons.person_add_alt_1),
                          tooltip: 'Tambah Nama',
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(),
                if (_anggotaAbsensi.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'Tekan "Muat Master" atau ikon "+" untuk menambah anggota.',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                      ),
                    ),
                  )
                else
                  ..._anggotaAbsensi.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nama,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          DropdownButton<StatusKehadiran>(
                            value: item.status,
                            underline: const SizedBox(),
                            items: StatusKehadiran.values
                                .map((s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(
                                        '${s.name.toUpperCase()} (${_kodeStatus(s)})',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => item.status = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        ElevatedButton.icon(
          onPressed: _simpanAbsensi,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF065F46),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.save),
          label: const Text(
            'Simpan Absensi & Lihat Rekap Poster',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildTabRekapDanPoster(
    List<RekapKategoriSummary> rekapList,
    List<String> fotoPoster,
  ) {
    final teksPreview = AbsensiReportService.buildTeksRekapAsisten(
      tanggal: _tanggal,
      afdeling: _afdeling,
      estate: _estate,
      laporanHariIni: _riwayatHariIni,
      totalFoto: fotoPoster.length,
    );

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: const Color(0xFFFEF9C3),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Rekap tanggal ${AbsensiReportService.formatTglGaris(_tanggal)} • $_afdeling ($_estate) • ${_riwayatHariIni.length} input kemandoran tersimpan.',
              style: const TextStyle(
                color: Color(0xFF713F12),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        RepaintBoundary(
          key: _posterKey,
          child: PosterAbsensiPortraitWidget(
            tanggal: _tanggal,
            afdeling: _afdeling,
            estate: _estate,
            judulSub: 'Rekap Asisten',
            fotoPaths: fotoPoster,
            kategoriSummaries: rekapList,
          ),
        ),
        const SizedBox(height: 14),

        ElevatedButton.icon(
          onPressed: _isSharing
              ? null
              : () => _bagikanRekapDanPoster(_riwayatHariIni, fotoPoster),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF042F2E),
            foregroundColor: const Color(0xFFFACC15),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: _isSharing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.share),
          label: Text(
            _isSharing
                ? 'Menyiapkan Poster & Teks WA...'
                : 'Bagikan Poster Potrait & Teks WA',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preview Format Teks WhatsApp',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const Divider(),
                SelectableText(
                  teksPreview,
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
