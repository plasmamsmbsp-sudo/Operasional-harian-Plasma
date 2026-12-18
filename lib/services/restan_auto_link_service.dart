import '../models/ops_models.dart';
import 'restan_sync_service.dart';

class RestanAutoLinkResult {
  final RestanData restan;
  final List<BlokLhpItem> sameDayLhpBlocks;
  final List<RestanBlokEntry> unshippedLhpBacklog;
  final RealisasiLaporan? previousLaporan;

  const RestanAutoLinkResult({
    required this.restan,
    required this.sameDayLhpBlocks,
    required this.unshippedLhpBacklog,
    required this.previousLaporan,
  });
}

class RestanAutoLinkService {
  RestanAutoLinkService._();

  static String normalizeUnit(String raw) {
    var s = raw.toUpperCase().trim();
    s = s.replaceAll(RegExp(r'\b(KOPERASI|KOP\.?|PLASMA|PT\.?|STN)\b'), ' ');
    s = s.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return s;
  }

  static String _normBlok(String kode) => kode.trim().toUpperCase();

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _isLhpTemplate(JenisTemplate t) =>
      t == JenisTemplate.lhpPanen || t == JenisTemplate.lhpRestanGabungan;

  static bool _isRestanTemplate(JenisTemplate t) =>
      t == JenisTemplate.restanPanen || t == JenisTemplate.lhpRestanGabungan;

  static RestanBlokEntry _cloneEntry(RestanBlokEntry e) => RestanBlokEntry(
        blok: e.blok.trim(),
        jjg: e.jjg,
        kg: e.kg,
        brndlKg: e.brndlKg,
      );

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
      if (excludeLaporanId != null &&
          excludeLaporanId.isNotEmpty &&
          lap.id == excludeLaporanId) {
        continue;
      }
      if (!_isLhpTemplate(lap.jenisTemplate)) continue;
      if (_dayKey(lap.tanggal) != targetDay) continue;
      if (targetUnit.isNotEmpty &&
          normalizeUnit(lap.koperasi) != targetUnit) {
        continue;
      }

      for (final b in lap.blokLhpList) {
        final key = _normBlok(b.kodeBlok);
        if (key.isEmpty) continue;

        final existing = merged[key];
        final clonedPemanen = b.pemanenList
            .map((p) => PemanenLhpItem(
                  nama: p.nama,
                  jjg: p.jjg,
                  ha: p.ha,
                  brndl: p.brndl,
                ))
            .toList();

        if (existing == null) {
          merged[key] = BlokLhpItem(
            kodeBlok: b.kodeBlok.trim(),
            isScoutHarvesting: b.isScoutHarvesting,
            pemanenList: clonedPemanen,
          );
        } else {
          existing.isScoutHarvesting =
              existing.isScoutHarvesting || b.isScoutHarvesting;
          existing.pemanenList.addAll(clonedPemanen);
        }
      }
    }

    final list = merged.values.toList()
      ..sort((a, b) => a.kodeBlok.compareTo(b.kodeBlok));
    return list;
  }

  /// Menarik seluruh LHP Panen dari hari-hari sebelumnya (tanpa batas hari)
  /// pada unit yang sama, lalu menguranginya dengan pengiriman PKS yang sudah
  /// pernah tercatat agar data panen tidak hilang sebelum dikirim ke PKS.
  static List<RestanBlokEntry> collectUnshippedLhpBacklog({
    required List<RealisasiLaporan> allLaporan,
    required DateTime beforeDate,
    required String koperasi,
    required Map<String, double> bjrPerBlok,
    double defaultBjr = 9.0,
    String? excludeLaporanId,
  }) {
    final limitDate = _dateOnly(beforeDate);
    final targetUnit = normalizeUnit(koperasi);

    final filtered = allLaporan.where((lap) {
      if (excludeLaporanId != null &&
          excludeLaporanId.isNotEmpty &&
          lap.id == excludeLaporanId) {
        continue;
      }
      if (targetUnit.isNotEmpty &&
          normalizeUnit(lap.koperasi) != targetUnit) {
        return false;
      }
      return _dateOnly(lap.tanggal).isBefore(limitDate);
    }).toList()
      ..sort((a, b) => _dateOnly(a.tanggal).compareTo(_dateOnly(b.tanggal)));

    final pool = <String, RestanBlokEntry>{};

    for (final lap in filtered) {
      // 1. Tambah hasil LHP Panen pada hari tersebut
      if (_isLhpTemplate(lap.jenisTemplate)) {
        for (final b in lap.blokLhpList) {
          final k = _normBlok(b.kodeBlok);
          if (k.isEmpty) continue;
          final bjr = bjrPerBlok[k] ?? defaultBjr;
          final jjg = b.totalJjg;
          final brd = b.totalBrndl;
          final kg = jjg * bjr;

          final cur = pool[k];
          if (cur == null) {
            pool[k] = RestanBlokEntry(
              blok: b.kodeBlok.trim(),
              jjg: jjg,
              kg: kg,
              brndlKg: brd,
            );
          } else {
            cur.jjg += jjg;
            cur.kg += kg;
            cur.brndlKg += brd;
          }
        }
      }

      // 2. Potong pool dengan pengiriman PKS yang tercatat di laporan tersebut
      final kirimList = lap.restanData?.kirimList ?? const <RestanBlokEntry>[];
      for (final kr in kirimList) {
        final k = _normBlok(kr.blok);
        if (k.isEmpty) continue;
        final cur = pool[k];
        if (cur == null) continue;

        final bjr = bjrPerBlok[k] ?? defaultBjr;
        final cutJjg = kr.jjg < cur.jjg ? kr.jjg : cur.jjg;
        final ratio = cur.jjg > 0 ? (cutJjg / cur.jjg).clamp(0.0, 1.0) : 0.0;
        final cutBrd = kr.brndlKg > 0
            ? (kr.brndlKg < cur.brndlKg ? kr.brndlKg : cur.brndlKg)
            : cur.brndlKg * ratio;
        final cutKg = kr.kg > 0
            ? (kr.kg < cur.kg ? kr.kg : cur.kg)
            : cutJjg * bjr;

        cur.jjg = (cur.jjg - cutJjg).clamp(0, 1 << 30);
        cur.brndlKg = (cur.brndlKg - cutBrd).clamp(0.0, double.infinity);
        cur.kg = (cur.kg - cutKg).clamp(0.0, double.infinity);
      }
    }

    final result = pool.values
        .where((e) => e.jjg > 0 || e.brndlKg > 0)
        .map(_cloneEntry)
        .toList()
      ..sort((a, b) => a.blok.compareTo(b.blok));
    return result;
  }

  static RealisasiLaporan? findPreviousRestanLaporan({
    required List<RealisasiLaporan> allLaporan,
    required DateTime tanggal,
    required String koperasi,
    String? excludeLaporanId,
  }) {
    final targetDate = _dateOnly(tanggal);
    final targetUnit = normalizeUnit(koperasi);

    final candidates = allLaporan.where((lap) {
      if (excludeLaporanId != null &&
          excludeLaporanId.isNotEmpty &&
          lap.id == excludeLaporanId) {
        return false;
      }
      if (!_isRestanTemplate(lap.jenisTemplate) &&
          !_isLhpTemplate(lap.jenisTemplate)) {
        return false;
      }
      if (targetUnit.isNotEmpty &&
          normalizeUnit(lap.koperasi) != targetUnit) {
        return false;
      }
      return _dateOnly(lap.tanggal).isBefore(targetDate);
    }).toList()
      ..sort((a, b) {
        final cmpDate = _dateOnly(b.tanggal).compareTo(_dateOnly(a.tanggal));
        if (cmpDate != 0) return cmpDate;
        final aIsRestan = _isRestanTemplate(a.jenisTemplate) ? 1 : 0;
        final bIsRestan = _isRestanTemplate(b.jenisTemplate) ? 1 : 0;
        return bIsRestan.compareTo(aIsRestan);
      });

    return candidates.isNotEmpty ? candidates.first : null;
  }

  static RestanData _buildEffectivePreviousDay({
    required RealisasiLaporan? prevLaporan,
    required List<RestanBlokEntry> backlogLhp,
    required Map<String, double> bjrPerBlok,
    double defaultBjr = 9.0,
  }) {
    final prevRestan = prevLaporan?.restanData;
    final blokMap = <String, RestanBlokEntry>{};
    final termMap = <String, RestanBlokEntry>{};

    if (prevRestan != null) {
      for (final e in prevRestan.blokRestanList) {
        final k = _normBlok(e.blok);
        if (k.isEmpty) continue;
        final cur = blokMap[k];
        if (cur == null) {
          blokMap[k] = _cloneEntry(e);
        } else {
          cur.jjg += e.jjg;
          cur.kg += e.kg;
          cur.brndlKg += e.brndlKg;
        }
      }
      for (final e in prevRestan.terminalRestanList) {
        final k = _normBlok(e.blok);
        if (k.isEmpty) continue;
        final cur = termMap[k];
        if (cur == null) {
          termMap[k] = _cloneEntry(e);
        } else {
          cur.jjg += e.jjg;
          cur.kg += e.kg;
          cur.brndlKg += e.brndlKg;
        }
      }
    }

    // Gabungkan sisa LHP hari-hari sebelumnya yang belum ada di blokRestanList
    // maupun terminalRestanList agar tidak pernah terhapus sebelum dikirim ke PKS.
    for (final b in backlogLhp) {
      final k = _normBlok(b.blok);
      if (k.isEmpty) continue;
      final inBlok = blokMap[k];
      final inTerm = termMap[k];
      final existingJjg = (inBlok?.jjg ?? 0) + (inTerm?.jjg ?? 0);
      final existingBrd = (inBlok?.brndlKg ?? 0) + (inTerm?.brndlKg ?? 0);

      final missingJjg = (b.jjg - existingJjg).clamp(0, 1 << 30);
      final missingBrd = (b.brndlKg - existingBrd).clamp(0.0, double.infinity);

      if (missingJjg > 0 || missingBrd > 0) {
        final bjr = bjrPerBlok[k] ?? defaultBjr;
        final missingKg = missingJjg * bjr;
        if (inBlok == null) {
          blokMap[k] = RestanBlokEntry(
            blok: b.blok.trim(),
            jjg: missingJjg,
            kg: missingKg,
            brndlKg: missingBrd,
          );
        } else {
          inBlok.jjg += missingJjg;
          inBlok.kg += missingKg;
          inBlok.brndlKg += missingBrd;
        }
      }
    }

    final blokList = blokMap.values.toList()
      ..sort((a, b) => a.blok.compareTo(b.blok));
    final termList = termMap.values.toList()
      ..sort((a, b) => a.blok.compareTo(b.blok));

    final totalJjg = blokList.fold<int>(0, (s, e) => s + e.jjg) +
        termList.fold<int>(0, (s, e) => s + e.jjg);
    final totalKg = blokList.fold<double>(0, (s, e) => s + e.kg) +
        termList.fold<double>(0, (s, e) => s + e.kg);
    final totalBrd = blokList.fold<double>(0, (s, e) => s + e.brndlKg) +
        termList.fold<double>(0, (s, e) => s + e.brndlKg);

    return RestanData(
      restanKmrnJjg: totalJjg,
      restanKmrnKg: totalKg,
      restanKmrnBrndlKg: totalBrd,
      blokRestanList: blokList,
      terminalRestanList: termList,
    );
  }

  static RestanAutoLinkResult syncRestanWithSameDayLhp({
    required List<RealisasiLaporan> allLaporan,
    required DateTime tanggal,
    required String koperasi,
    required RestanData currentRestan,
    required Map<String, double> bjrPerBlok,
    List<BlokLhpItem> fallbackLhpBlocks = const [],
    double defaultBjr = 9.0,
    String? excludeLaporanId,
  }) {
    final fromStorage = collectSameDayLhpBlocks(
      allLaporan: allLaporan,
      tanggal: tanggal,
      koperasi: koperasi,
      excludeLaporanId: excludeLaporanId,
    );

    final lhpBlocks =
        fromStorage.isNotEmpty ? fromStorage : fallbackLhpBlocks;

    final backlogLhp = collectUnshippedLhpBacklog(
      allLaporan: allLaporan,
      beforeDate: tanggal,
      koperasi: koperasi,
      bjrPerBlok: bjrPerBlok,
      defaultBjr: defaultBjr,
      excludeLaporanId: excludeLaporanId,
    );

    final prevLaporan = findPreviousRestanLaporan(
      allLaporan: allLaporan,
      tanggal: tanggal,
      koperasi: koperasi,
      excludeLaporanId: excludeLaporanId,
    );

    final effectivePrev = _buildEffectivePreviousDay(
      prevLaporan: prevLaporan,
      backlogLhp: backlogLhp,
      bjrPerBlok: bjrPerBlok,
      defaultBjr: defaultBjr,
    );

    final synced = RestanSyncService.reconcile(
      current: currentRestan,
      blokLhpList: lhpBlocks,
      bjrPerBlok: bjrPerBlok,
      defaultBjr: defaultBjr,
      previousDay: effectivePrev,
    );

    return RestanAutoLinkResult(
      restan: synced,
      sameDayLhpBlocks: lhpBlocks,
      unshippedLhpBacklog: backlogLhp,
      previousLaporan: prevLaporan,
    );
  }
}
