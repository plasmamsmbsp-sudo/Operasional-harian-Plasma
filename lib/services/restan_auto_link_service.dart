import '../models/ops_models.dart';
import 'restan_sync_service.dart';

class RestanAutoLinkService {
  RestanAutoLinkService._();

  static String normalizeUnit(String raw) {
    return raw
        .toUpperCase()
        .replaceAll('KOPERASI', '')
        .replaceAll('KOP.', '')
        .replaceAll('KOP', '')
        .replaceAll(RegExp(r'[^A-Z0-9]'), '')
        .trim();
  }

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static bool _isLhpTemplate(JenisTemplate t) =>
      t == JenisTemplate.lhpPanen || t == JenisTemplate.lhpRestanGabungan;

  static bool _isRestanTemplate(JenisTemplate t) =>
      t == JenisTemplate.restanPanen || t == JenisTemplate.lhpRestanGabungan;

  /// Mengumpulkan semua blok LHP pada tanggal & unit yang sama.
  static List<BlokLhpItem> collectSameDayLhpBlocks({
    required List<RealisasiLaporan> allLaporan,
    required DateTime tanggal,
    required String koperasi,
    String? excludeLaporanId,
  }) {
    final targetDay = _dayKey(tanggal);
    final targetUnit = normalizeUnit(koperasi);

    final merged = <String, BlokLhpItem>{};

    for (final lap in allLaporan) {
      if (excludeLaporanId != null && lap.id == excludeLaporanId) continue;
      if (!_isLhpTemplate(lap.jenisTemplate)) continue;
      if (_dayKey(lap.tanggal) != targetDay) continue;
      if (normalizeUnit(lap.koperasi) != targetUnit) continue;

      for (final b in lap.blokLhpList) {
        final key = b.kodeBlok.trim().toUpperCase();
        if (key.isEmpty) continue;

        final existing = merged[key];
        if (existing == null) {
          merged[key] = BlokLhpItem(
            kodeBlok: b.kodeBlok.trim(),
            isScoutHarvesting: b.isScoutHarvesting,
            pemanenList: b.pemanenList
                .map((p) => PemanenLhpItem(
                      nama: p.nama,
                      jjg: p.jjg,
                      ha: p.ha,
                      brndl: p.brndl,
                    ))
                .toList(),
          );
        } else {
          existing.isScoutHarvesting =
              existing.isScoutHarvesting || b.isScoutHarvesting;
          existing.pemanenList.addAll(
            b.pemanenList.map((p) => PemanenLhpItem(
                  nama: p.nama,
                  jjg: p.jjg,
                  ha: p.ha,
                  brndl: p.brndl,
                )),
          );
        }
      }
    }

    final result = merged.values.toList()
      ..sort((a, b) => a.kodeBlok.compareTo(b.kodeBlok));
    return result;
  }

  /// Mencari laporan Restan/LHP terdekat sebelum `tanggal` pada unit yang sama.
  static RealisasiLaporan? findPreviousRestanLaporan({
    required List<RealisasiLaporan> allLaporan,
    required DateTime tanggal,
    required String koperasi,
    String? excludeLaporanId,
  }) {
    final targetDate = DateTime(tanggal.year, tanggal.month, tanggal.day);
    final targetUnit = normalizeUnit(koperasi);

    final candidates = allLaporan.where((lap) {
      if (excludeLaporanId != null && lap.id == excludeLaporanId) continue;
      if (!_isRestanTemplate(lap.jenisTemplate) &&
          !_isLhpTemplate(lap.jenisTemplate)) {
        return false;
      }
      if (normalizeUnit(lap.koperasi) != targetUnit) return false;
      final lapDate =
          DateTime(lap.tanggal.year, lap.tanggal.month, lap.tanggal.day);
      return lapDate.isBefore(targetDate);
    }).toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

    return candidates.isNotEmpty ? candidates.first : null;
  }

  /// Menghitung & menyinkronkan RestanData otomatis dari LHP hari ini + H-1.
  static RestanData syncRestanWithSameDayLhp({
    required List<RealisasiLaporan> allLaporan,
    required DateTime tanggal,
    required String koperasi,
    required RestanData currentRestan,
    required Map<String, double> bjrPerBlok,
    double defaultBjr = 9.0,
    String? excludeLaporanId,
  }) {
    final lhpBlocks = collectSameDayLhpBlocks(
      allLaporan: allLaporan,
      tanggal: tanggal,
      koperasi: koperasi,
      excludeLaporanId: excludeLaporanId,
    );

    final prevLaporan = findPreviousRestanLaporan(
      allLaporan: allLaporan,
      tanggal: tanggal,
      koperasi: koperasi,
      excludeLaporanId: excludeLaporanId,
    );

    return RestanSyncService.reconcile(
      current: currentRestan,
      blokLhpList: lhpBlocks,
      bjrPerBlok: bjrPerBlok,
      defaultBjr: defaultBjr,
      previousDay: prevLaporan?.restanData,
    );
  }
}
