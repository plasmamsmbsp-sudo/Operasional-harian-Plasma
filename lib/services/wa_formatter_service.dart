import 'package:intl/intl.dart';
import '../models/ops_models.dart';

/// Item material untuk laporan WA (Chemis / Pupuk / Material Blok).
class WaMaterialItem {
  final String nama;
  final String satuan; // 'L', 'Kg', 'g'
  final double dosisPerHa;
  final double luasRencanaHa;
  final double realisasiHiHa;
  final double realisasiShiHa;
  final double? stokAwal;
  final double? manualPakaiHi;
  final double? manualPakaiShi;

  const WaMaterialItem({
    required this.nama,
    required this.satuan,
    this.dosisPerHa = 0,
    this.luasRencanaHa = 0,
    this.realisasiHiHa = 0,
    this.realisasiShiHa = 0,
    this.stokAwal,
    this.manualPakaiHi,
    this.manualPakaiShi,
  });

  double get kebutuhan =>
      luasRencanaHa > 0 && dosisPerHa > 0 ? luasRencanaHa * dosisPerHa : 0;

  double get pakaiHi => (manualPakaiHi != null && manualPakaiHi! > 0)
      ? manualPakaiHi!
      : realisasiHiHa * dosisPerHa;

  double get pakaiShi => (manualPakaiShi != null && manualPakaiShi! > 0)
      ? manualPakaiShi!
      : realisasiShiHa * dosisPerHa;

  double get sisa {
    final dasar = stokAwal ?? kebutuhan;
    final diff = dasar - pakaiShi;
    return diff < 0 ? 0 : diff;
  }
}

/// Kalkulator & normalisasi material (Paraquat, Metil Metsulfuron, dll.)
/// agar penggunaan di WA selalu mengikuti realisasi Ha HI dan SHI.
class MaterialWaCalculator {
  MaterialWaCalculator._();

  static String normalizeKey(String raw) {
    final s = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    if (s.contains('metsulfuron') || s.contains('metil')) {
      return 'metil_metsulfuron';
    }
    if (s.contains('paraquat')) return 'paraquat';
    return s;
  }

  static String normalizeDisplayName(String raw, String key) {
    final trimmed = raw.trim();
    if (key == 'metil_metsulfuron') return 'Metil Metsulfuron';
    if (key == 'paraquat') return 'Paraquat';
    return trimmed;
  }

  static String normalizeUnit(String raw, String key) {
    final u = raw.trim().toLowerCase();
    if (u == 'l' || u == 'liter') return 'L';
    if (u == 'kg' || u == 'kgs') return 'Kg';
    if (u == 'g' || u == 'gr' || u == 'gram') return 'g';
    return key == 'paraquat' ? 'L' : 'Kg';
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '.').trim()) ?? 0.0;
  }

  /// Mengubah list material blok/rencana menjadi daftar [WaMaterialItem]
  /// dengan perhitungan otomatis dari realisasi Ha HI & SHI.
  static List<WaMaterialItem> fromBlokMaterials({
    required List> materials,
    required double luasRencanaHa,
    required double realisasiHiHa,
    required double realisasiShiHa,
  }) {
    final Map<String, WaMaterialItem> merged = {};

    for (final m in materials) {
      final rawNama = (m['nama'] ?? m['material'] ?? '').toString().trim();
      if (rawNama.isEmpty) continue;

      final key = normalizeKey(rawNama);
      final displayName = normalizeDisplayName(rawNama, key);
      final satuan = normalizeUnit((m['satuan'] ?? '').toString(), key);

      final dosisPerHa = _toDouble(
        m['dosisPerHa'] ?? m['dosis'] ?? m['normaPerHa'],
      );
      final kebManual = _toDouble(m['kebutuhan'] ?? m['kebMat']);
      final stokAwal =
          m.containsKey('stokAwal') ? _toDouble(m['stokAwal']) : null;

      final calcHi = dosisPerHa > 0
          ? realisasiHiHa * dosisPerHa
          : _toDouble(m['realHi'] ?? m['realisasiHi'] ?? m['pakaiHi']);
      final calcShi = dosisPerHa > 0
          ? realisasiShiHa * dosisPerHa
          : _toDouble(m['realShi'] ?? m['realisasiShi'] ?? m['pakaiShi']);

      final rencanaHa = kebManual > 0 && dosisPerHa > 0
          ? (kebManual / dosisPerHa)
          : luasRencanaHa;

      final prev = merged[key];
      if (prev == null) {
        merged[key] = WaMaterialItem(
          nama: displayName,
          satuan: satuan,
          dosisPerHa: dosisPerHa,
          luasRencanaHa: rencanaHa,
          realisasiHiHa: realisasiHiHa,
          realisasiShiHa: realisasiShiHa,
          stokAwal: stokAwal,
          manualPakaiHi: calcHi,
          manualPakaiShi: calcShi,
        );
      } else {
        merged[key] = WaMaterialItem(
          nama: prev.nama,
          satuan: prev.satuan,
          dosisPerHa: prev.dosisPerHa > 0 ? prev.dosisPerHa : dosisPerHa,
          luasRencanaHa: prev.luasRencanaHa + rencanaHa,
          realisasiHiHa: realisasiHiHa,
          realisasiShiHa: realisasiShiHa,
          stokAwal: (prev.stokAwal ?? 0) + (stokAwal ?? 0),
          manualPakaiHi: (prev.manualPakaiHi ?? 0) + calcHi,
          manualPakaiShi: (prev.manualPakaiShi ?? 0) + calcShi,
        );
      }
    }

    return merged.values.toList();
  }
}

class WaFormatterService {
  static String fmtNum(double val, {int maxDec = 2}) {
    if (val == 0) return '0';
    final absVal = val.abs();
    final effectiveDec =
        (absVal > 0 && absVal < 0.1 && maxDec < 3) ? 3 : maxDec;
    final fixed = double.parse(val.toStringAsFixed(effectiveDec));
    if (fixed == fixed.roundToDouble()) {
      return NumberFormat('#,##0', 'id_ID').format(fixed.round());
    }
    final pattern = effectiveDec == 3 ? '#,##0.###' : '#,##0.##';
    return NumberFormat(pattern, 'id_ID').format(fixed);
  }

  static String generateWhatsAppText(
    RealisasiLaporan data, {
    List<WaMaterialItem> materialItems = const [],
  }) {
    switch (data.jenisTemplate) {
      case JenisTemplate.panenDual:
        return _formatPanenDual(data, materialItems: materialItems);
      case JenisTemplate.singleTarget:
        return _formatSingleTarget(data, materialItems: materialItems);
      case JenisTemplate.multiSubTarget:
        return _formatMultiSubTarget(data, materialItems: materialItems);
      case JenisTemplate.lhpPanen:
        return _formatLhpPanen(data);
      case JenisTemplate.restanPanen:
        return _formatRestanPanen(data);
      case JenisTemplate.lhpRestanGabungan:
        return _formatLhpRestanGabungan(data);
    }
  }

  static String _buildMaterialBlock(
    RealisasiLaporan data,
    List<WaMaterialItem> materialItems,
  ) {
    if (materialItems.isEmpty) return '';

    final totalHiHa = data.items.fold<double>(0, (s, e) => s + e.actualHi);
    final totalShiHa = data.items.fold<double>(0, (s, e) => s + e.actualShi);

    final sb = StringBuffer();
    sb.writeln('');
    sb.writeln('*Material Blok :*');
    for (final m in materialItems) {
      final hiHa = m.realisasiHiHa > 0 ? m.realisasiHiHa : totalHiHa;
      final shiHa = m.realisasiShiHa > 0 ? m.realisasiShiHa : totalShiHa;

      final pakaiHi = (m.manualPakaiHi != null && m.manualPakaiHi! > 0)
          ? m.manualPakaiHi!
          : hiHa * m.dosisPerHa;
      final pakaiShi = (m.manualPakaiShi != null && m.manualPakaiShi! > 0)
          ? m.manualPakaiShi!
          : shiHa * m.dosisPerHa;

      final keb = m.kebutuhan;
      final dasar = m.stokAwal ?? keb;
      final sisa = (dasar - pakaiShi) < 0 ? 0.0 : (dasar - pakaiShi);

      sb.writeln('  - *${m.nama}*');
      sb.writeln('    Kebutuhan : ${fmtNum(keb, maxDec: 3)} ${m.satuan}');
      sb.writeln(
          '    Pakai HI  : *${fmtNum(pakaiHi, maxDec: 3)} ${m.satuan}* (${fmtNum(hiHa)} Ha)');
      sb.writeln(
          '    Pakai SHI : *${fmtNum(pakaiShi, maxDec: 3)} ${m.satuan}* (${fmtNum(shiHa)} Ha)');
      sb.writeln('    Sisa      : *${fmtNum(sisa, maxDec: 3)} ${m.satuan}*');
    }
    return sb.toString().trimRight();
  }

  // FORMAT 1: LHP HARIAN PER BLOK & PEMANEN
  static String _formatLhpPanen(RealisasiLaporan data) {
    final tgl = DateFormat('dd/MM/yyyy').format(data.tanggal);
    final sb = StringBuffer();
    sb.writeln('*LAPORAN HARIAN PANEN (LHP)*');
    sb.writeln('Tgl : $tgl');
    sb.writeln('Unit: ${data.koperasi}');
    if (data.mandor.isNotEmpty) {
      sb.writeln('Mandor: ${data.mandor}');
    }

    int grandJjg = 0;
    double grandHa = 0;
    double grandBrndl = 0;
    int grandHk = 0;

    for (final b in data.blokLhpList) {
      sb.writeln('');
      sb.writeln(
          '*BLOK ${b.kodeBlok}*${b.isScoutHarvesting ? ' _(Scout harvesting)_' : ''}');
      for (int i = 0; i < b.pemanenList.length; i++) {
        final p = b.pemanenList[i];
        sb.writeln(
            '${i + 1}. ${p.nama} = ${p.jjg} jjg | ${fmtNum(p.ha)} ha | brndl ${fmtNum(p.brndl)} kg');
      }
      sb.writeln(
          'Sub Total: ${b.totalJjg} jjg | ${fmtNum(b.totalHa)} ha | brndl ${fmtNum(b.totalBrndl)} kg | HK ${b.totalHk}');
      grandJjg += b.totalJjg;
      grandHa += b.totalHa;
      grandBrndl += b.totalBrndl;
      grandHk += b.totalHk;
    }

    sb.writeln('');
    sb.writeln('====================');
    sb.writeln('*TOTAL PANEN  : $grandJjg jjg*');
    sb.writeln('*TOTAL LUAS   : ${fmtNum(grandHa)} ha*');
    sb.writeln('*TOTAL BRNDL  : ${fmtNum(grandBrndl)} kg*');
    sb.writeln('*TOTAL HK     : $grandHk HK*');
    if (data.catatan.isNotEmpty) {
      sb.writeln('Catatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 2: RESTAN & PANEN
  static String _formatRestanPanen(RealisasiLaporan data) {
    final r = data.restanData ?? RestanData();
    final hari = DateFormat('EEEE', 'id_ID').format(data.tanggal);
    final hariCap = hari[0].toUpperCase() + hari.substring(1);
    final tgl = DateFormat('dd-MM-yyyy').format(data.tanggal);
    final kopClean =
        data.koperasi.replaceAll('KOP.', '').replaceAll('KOP', '').trim();

    final sb = StringBuffer();
    sb.writeln('Restan dan panen');
    sb.writeln('Hari / tgl : $hariCap, $tgl');
    sb.writeln('Kop : $kopClean');
    sb.writeln('');
    sb.writeln(
        'Restan kmrn : ${r.restanKmrnJjg} jjg (${fmtNum(r.restanKmrnKg)} kg) | Brdl ${fmtNum(r.restanKmrnBrndlKg)} kg');
    sb.writeln(
        'Panen Hi : ${r.panenHiJjg} jjg (${fmtNum(r.panenHiKg)} kg) | Brdl ${fmtNum(r.brondolKg)} kg');
    sb.writeln(
        'Kirim Hi : ${r.totalKirimJjg} jjg (${fmtNum(r.totalKirimKg)} kg) | Brdl ${fmtNum(r.totalKirimBrndlKg)} kg');
    sb.writeln(
        'Restan Hi : ${r.restanHiJjg} jjg (${fmtNum(r.restanHiKg)} kg) | Brdl ${fmtNum(r.restanHiBrndlKg)} kg');

    if (r.kirimList.isNotEmpty) {
      sb.writeln('');
      sb.writeln('√ Kirim Hi');
      for (final k in r.kirimList) {
        sb.writeln(
            '${k.blok.padRight(9)}= ${k.jjg} jjg (${fmtNum(k.kg)} kg) | Brdl ${fmtNum(k.brndlKg)} kg');
      }
    }

    sb.writeln('');
    sb.writeln('√ Blok restan');
    if (r.blokRestanList.isEmpty) {
      sb.writeln('- Nihil (0 jjg)');
    } else {
      for (final b in r.blokRestanList) {
        sb.writeln(
            '${b.blok.padRight(9)}= ${b.jjg} jjg (${fmtNum(b.kg)} kg) | Brdl ${fmtNum(b.brndlKg)} kg');
      }
    }

    sb.writeln('');
    sb.writeln(
        '√ Restan terminal = ${r.totalTerminalJjg} jjg (${fmtNum(r.totalTerminalKg)} kg) | Brdl ${fmtNum(r.totalTerminalBrndlKg)} kg');
    for (final t in r.terminalRestanList) {
      sb.writeln(
          '${t.blok.padRight(9)}= ${t.jjg} jjg (${fmtNum(t.kg)} kg) | Brdl ${fmtNum(t.brndlKg)} kg');
    }

    if (data.catatan.isNotEmpty) {
      sb.writeln('');
      sb.writeln('Catatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 3: LHP & RESTAN GABUNGAN
  static String _formatLhpRestanGabungan(RealisasiLaporan data) {
    final r = data.restanData ?? RestanData();
    final hari = DateFormat('EEEE', 'id_ID').format(data.tanggal);
    final hariCap = hari[0].toUpperCase() + hari.substring(1);
    final tgl = DateFormat('dd-MM-yyyy').format(data.tanggal);
    final kopClean =
        data.koperasi.replaceAll('KOP.', '').replaceAll('KOP', '').trim();

    final sb = StringBuffer();
    sb.writeln('*LHP & RESTAN HARIAN*');
    sb.writeln('Hari/Tgl : $hariCap, $tgl');
    sb.writeln('Kop      : $kopClean');
    sb.writeln('==============================');

    sb.writeln('*1. PANEN HARI INI (LHP)*');
    if (r.panenPerBlokList.isEmpty) {
      sb.writeln('• Nihil (0 jjg / 0 kg)');
    } else {
      for (int i = 0; i < r.panenPerBlokList.length; i++) {
        final p = r.panenPerBlokList[i];
        final padBlok = '${i + 1}. ${p.blok}'.padRight(12);
        sb.writeln(
            '  $padBlok= ${p.jjg} jjg (${fmtNum(p.kg)} kg) | Brdl ${fmtNum(p.brndlKg)} kg');
      }
    }
    sb.writeln(
        'Total Panen HI : *${r.panenHiJjg} jjg (${fmtNum(r.panenHiKg)} kg)*');
    sb.writeln('Brondolan      : *${fmtNum(r.brondolKg)} kg*');
    sb.writeln('------------------------------');

    sb.writeln('*2. KIRIM PKS HARI INI*');
    if (r.kirimList.isEmpty) {
      sb.writeln('• Nihil (0 jjg / 0 kg)');
    } else {
      for (int i = 0; i < r.kirimList.length; i++) {
        final k = r.kirimList[i];
        final padBlok = '${i + 1}. ${k.blok}'.padRight(12);
        sb.writeln(
            '  $padBlok= ${k.jjg} jjg (${fmtNum(k.kg)} kg) | Brdl ${fmtNum(k.brndlKg)} kg');
      }
    }
    sb.writeln(
        'Total Kirim HI : *${r.totalKirimJjg} jjg (${fmtNum(r.totalKirimKg)} kg)*');
    sb.writeln('Kirim Brdl HI  : *${fmtNum(r.totalKirimBrndlKg)} kg*');
    sb.writeln('------------------------------');

    sb.writeln('*3. RESTAN BLOK (TPH)*');
    if (r.blokRestanList.isEmpty) {
      sb.writeln('• Nihil (0 jjg / 0 kg)');
    } else {
      for (int i = 0; i < r.blokRestanList.length; i++) {
        final b = r.blokRestanList[i];
        final padBlok = '${i + 1}. ${b.blok}'.padRight(12);
        sb.writeln(
            '  $padBlok= ${b.jjg} jjg (${fmtNum(b.kg)} kg) | Brdl ${fmtNum(b.brndlKg)} kg');
      }
    }
    sb.writeln(
        'Total Restan Blok : *${r.totalBlokRestanJjg} jjg (${fmtNum(r.totalBlokRestanKg)} kg) | Brdl ${fmtNum(r.totalBlokRestanBrndlKg)} kg*');
    sb.writeln('------------------------------');

    sb.writeln('*4. RESTAN TERMINAL*');
    if (r.terminalRestanList.isEmpty) {
      sb.writeln('• Nihil (0 jjg / 0 kg)');
    } else {
      for (int i = 0; i < r.terminalRestanList.length; i++) {
        final t = r.terminalRestanList[i];
        final padBlok = '${i + 1}. ${t.blok}'.padRight(12);
        sb.writeln(
            '  $padBlok= ${t.jjg} jjg (${fmtNum(t.kg)} kg) | Brdl ${fmtNum(t.brndlKg)} kg');
      }
    }
    sb.writeln(
        'Total Terminal    : *${r.totalTerminalJjg} jjg (${fmtNum(r.totalTerminalKg)} kg) | Brdl ${fmtNum(r.totalTerminalBrndlKg)} kg*');
    sb.writeln('==============================');

    sb.writeln(
        'Restan Kemarin : ${r.restanKmrnJjg} jjg (${fmtNum(r.restanKmrnKg)} kg) | Brdl ${fmtNum(r.restanKmrnBrndlKg)} kg');
    sb.writeln(
        '*TOTAL RESTAN HI : ${r.restanHiJjg} jjg (${fmtNum(r.restanHiKg)} kg) | Brdl ${fmtNum(r.restanHiBrndlKg)} kg*');

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 4: TARGET DUAL (HA & TONASE PANEN)
  static String _formatPanenDual(
    RealisasiLaporan data, {
    List<WaMaterialItem> materialItems = const [],
  }) {
    final tgl = DateFormat('dd/MM/yyyy').format(data.tanggal);
    final sb = StringBuffer();
    sb.writeln('*REALISASI ${data.namaAktivitas.toUpperCase()}*');
    sb.writeln('Tgl : $tgl');
    sb.writeln('Unit: ${data.koperasi} | Mandor: ${data.mandor}');

    for (final s in data.items) {
      sb.writeln('');
      sb.writeln('*${s.subJudul.toUpperCase()} (${s.periodeLabel})*');
      sb.writeln('• Target Bln  : ${fmtNum(s.targetBulan)} ${s.satuan}');
      sb.writeln('• Target/Hari : ${fmtNum(s.targetPerHari)} ${s.satuan}');
      sb.writeln('• Target SHI  : ${fmtNum(s.targetShi)} ${s.satuan}');
      sb.writeln('• Actual HI   : ${fmtNum(s.actualHi)} ${s.satuan}');
      sb.writeln('• Actual SHI  : ${fmtNum(s.actualShi)} ${s.satuan}');
      sb.writeln('• Achievement : *${fmtNum(s.achievement, maxDec: 1)}%*');
      sb.writeln('• Sisa Target : ${fmtNum(s.sisaTarget)} ${s.satuan}');
      sb.writeln(
          '• Tgt Act/Hari: ${fmtNum(s.targetActualPerHari)} ${s.satuan}/HK (${fmtNum(s.sisaHari)} HK)');
      if (s.satuan.toLowerCase() == 'ton' && (s.bjr ?? 0) > 0) {
        sb.writeln(
            '• BJR: ${fmtNum(s.bjr!)} | Jjg HI: ${s.jjgHi ?? 0} | Jjg SHI: ${s.jjgShi ?? 0}');
      }
    }

    final matBlock = _buildMaterialBlock(data, materialItems);
    if (matBlock.isNotEmpty) sb.writeln(matBlock);

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 5: SINGLE TARGET (PUPUK / CHEMIS / MANUAL)
  static String _formatSingleTarget(
    RealisasiLaporan data, {
    List<WaMaterialItem> materialItems = const [],
  }) {
    final tgl = DateFormat('dd/MM/yyyy').format(data.tanggal);
    final sb = StringBuffer();
    sb.writeln('*REALISASI ${data.namaAktivitas.toUpperCase()}*');
    sb.writeln('Tgl : $tgl');
    sb.writeln('Unit: ${data.koperasi} | Mandor: ${data.mandor}');

    if (data.items.isNotEmpty) {
      final s = data.items.first;
      sb.writeln('');
      sb.writeln('• Periode     : ${s.periodeLabel} ${s.ketHari}'.trim());
      sb.writeln('• Target Bln  : ${fmtNum(s.targetBulan)} ${s.satuan}');
      sb.writeln('• Target/Hari : ${fmtNum(s.targetPerHari)} ${s.satuan}');
      sb.writeln('• Target SHI  : ${fmtNum(s.targetShi)} ${s.satuan}');
      sb.writeln('• Actual HI   : ${fmtNum(s.actualHi)} ${s.satuan}');
      sb.writeln('• Actual SHI  : ${fmtNum(s.actualShi)} ${s.satuan}');
      sb.writeln('• Achievement : *${fmtNum(s.achievement, maxDec: 1)}%*');
      sb.writeln('• Sisa Target : ${fmtNum(s.sisaTarget)} ${s.satuan}');
      sb.writeln(
          '• Tgt Act/Hari: ${fmtNum(s.targetActualPerHari)} ${s.satuan}/HK');
    }

    final matBlock = _buildMaterialBlock(data, materialItems);
    if (matBlock.isNotEmpty) sb.writeln(matBlock);

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }

  // FORMAT 6: MULTI SUB TARGET
  static String _formatMultiSubTarget(
    RealisasiLaporan data, {
    List<WaMaterialItem> materialItems = const [],
  }) {
    final tgl = DateFormat('dd/MM/yyyy').format(data.tanggal);
    final sb = StringBuffer();
    sb.writeln('*REALISASI ${data.namaAktivitas.toUpperCase()}*');
    sb.writeln('Tgl : $tgl');
    sb.writeln('Unit: ${data.koperasi} | Mandor: ${data.mandor}');

    for (final s in data.items) {
      sb.writeln('');
      sb.writeln('*${s.subJudul}*');
      sb.writeln('• Target Bln  : ${fmtNum(s.targetBulan)} ${s.satuan}');
      sb.writeln('• Target SHI  : ${fmtNum(s.targetShi)} ${s.satuan}');
      sb.writeln('• Actual HI   : ${fmtNum(s.actualHi)} ${s.satuan}');
      sb.writeln('• Actual SHI  : ${fmtNum(s.actualShi)} ${s.satuan}');
      sb.writeln('• Achievement : *${fmtNum(s.achievement, maxDec: 1)}%*');
      sb.writeln('• Sisa Target : ${fmtNum(s.sisaTarget)} ${s.satuan}');
    }

    final matBlock = _buildMaterialBlock(data, materialItems);
    if (matBlock.isNotEmpty) sb.writeln(matBlock);

    if (data.catatan.isNotEmpty) {
      sb.writeln('\nCatatan: ${data.catatan}');
    }
    return sb.toString().trim();
  }
}
