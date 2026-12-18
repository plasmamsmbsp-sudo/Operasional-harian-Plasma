import '../models/ops_models.dart';

class RestanSyncService {
  RestanSyncService._();

  static String _normBlok(String kode) => kode.trim().toUpperCase();

  static double _ratio(double part, double total) {
    if (total <= 0) return 0.0;
    final r = part / total;
    if (r < 0) return 0.0;
    if (r > 1) return 1.0;
    return r;
  }

  static RestanBlokEntry _cloneEntry(RestanBlokEntry e) => RestanBlokEntry(
        blok: e.blok.trim(),
        jjg: e.jjg,
        kg: e.kg,
        brndlKg: e.brndlKg,
      );

  static bool _isPanenRestanTemplate(JenisTemplate t) =>
      t == JenisTemplate.lhpPanen ||
      t == JenisTemplate.restanPanen ||
      t == JenisTemplate.lhpRestanGabungan;

  /// Membuat draft awal untuk laporan hari berikutnya:
  /// - Panen LHP, Kirim PKS, dan catatan dikosongkan.
  /// - Saldo restan (Jjg, Kg, Brndl Kg) & rincian Blok/Terminal terisi otomatis
  ///   dari sisa akhir hari sebelumnya.
  static RealisasiLaporan buildNextDayDraft({
    required RealisasiLaporan previousLaporan,
    required DateTime nextDate,
    required String newId,
    String updatedBy = 'User',
  }) {
    final prevRestan = previousLaporan.restanData;

    final nextBlokRestan = prevRestan != null
        ? prevRestan.blokRestanList.map(_cloneEntry).toList()
        : <RestanBlokEntry>[];
    final nextTermRestan = prevRestan != null
        ? prevRestan.terminalRestanList.map(_cloneEntry).toList()
        : <RestanBlokEntry>[];

    final kmrnJjg = prevRestan?.restanHiJjg ?? 0;
    final kmrnKg = prevRestan?.restanHiKg ?? 0.0;
    final kmrnBrd = prevRestan?.restanHiBrndlKg ?? 0.0;

    return RealisasiLaporan(
      id: newId,
      tanggal: DateTime(nextDate.year, nextDate.month, nextDate.day),
      koperasi: previousLaporan.koperasi,
      mandor: previousLaporan.mandor,
      kategoriId: previousLaporan.kategoriId,
      namaAktivitas: previousLaporan.namaAktivitas,
      jenisTemplate: previousLaporan.jenisTemplate,
      items: const [],
      blokLhpList: const [],
      restanData: RestanData(
        restanKmrnJjg: kmrnJjg,
        restanKmrnKg: kmrnKg,
        restanKmrnBrndlKg: kmrnBrd,
        panenHiJjg: 0,
        panenHiKg: 0.0,
        brondolKg: 0.0,
        panenPerBlokList: const [],
        kirimList: const [],
        blokRestanList: nextBlokRestan,
        terminalRestanList: nextTermRestan,
      ),
      catatan: '',
      isLockedByHost: false,
      updatedBy: updatedBy,
    );
  }

  /// Sinkronisasi penuh per blok (Jjg, Kg, Brndl Kg):
  /// - Jika ada LHP Panen (`blokLhpList`), tarik Jjg & Brndl per blok.
  /// - Jika LHP kosong (mode Restan Panen manual), hormati input `brondolKg`
  ///   dan `panenPerBlokList` yang diisi user di form.
  /// - Restan Terminal memotong Blok (TPH).
  /// - Kirim PKS memotong Terminal dulu, lalu sisa memotong Blok (TPH).
  static RestanData reconcile({
    required RestanData current,
    required List<BlokLhpItem> blokLhpList,
    required Map<String, double> bjrPerBlok,
    double defaultBjr = 9.0,
    RestanData? previousDay,
  }) {
    final prevBlokMap = <String, RestanBlokEntry>{};
    final prevTermMap = <String, RestanBlokEntry>{};

    if (previousDay != null) {
      for (final e in previousDay.blokRestanList) {
        final k = _normBlok(e.blok);
        if (k.isEmpty) continue;
        final cur = prevBlokMap[k];
        if (cur == null) {
          prevBlokMap[k] = _cloneEntry(e);
        } else {
          cur.jjg += e.jjg;
          cur.kg += e.kg;
          cur.brndlKg += e.brndlKg;
        }
      }
      for (final e in previousDay.terminalRestanList) {
        final k = _normBlok(e.blok);
        if (k.isEmpty) continue;
        final cur = prevTermMap[k];
        if (cur == null) {
          prevTermMap[k] = _cloneEntry(e);
        } else {
          cur.jjg += e.jjg;
          cur.kg += e.kg;
          cur.brndlKg += e.brndlKg;
        }
      }
    }

    // 1. Panen HI per blok: prioritas LHP, fallback ke input manual Restan Panen
    final panenMap = <String, RestanBlokEntry>{};
    final hasLhpInput = blokLhpList.any(
      (b) => b.kodeBlok.trim().isNotEmpty && (b.totalJjg > 0 || b.totalBrndl > 0),
    );

    if (hasLhpInput) {
      for (final b in blokLhpList) {
        final k = _normBlok(b.kodeBlok);
        if (k.isEmpty) continue;
        final bjr = bjrPerBlok[k] ?? defaultBjr;
        final jjg = b.totalJjg;
        final brd = b.totalBrndl;
        final kg = jjg * bjr;

        final existing = panenMap[k];
        if (existing == null) {
          panenMap[k] = RestanBlokEntry(
            blok: b.kodeBlok.trim(),
            jjg: jjg,
            kg: kg,
            brndlKg: brd,
          );
        } else {
          existing.jjg += jjg;
          existing.kg += kg;
          existing.brndlKg += brd;
        }
      }
    } else {
      for (final e in current.panenPerBlokList) {
        final k = _normBlok(e.blok);
        if (k.isEmpty) continue;
        final bjr = bjrPerBlok[k] ?? defaultBjr;
        final kg = e.kg > 0 ? e.kg : e.jjg * bjr;

        final existing = panenMap[k];
        if (existing == null) {
          panenMap[k] = RestanBlokEntry(
            blok: e.blok.trim(),
            jjg: e.jjg,
            kg: kg,
            brndlKg: e.brndlKg,
          );
        } else {
          existing.jjg += e.jjg;
          existing.kg += kg;
          existing.brndlKg += e.brndlKg;
        }
      }
    }

    // 2. Stok awal Blok (TPH) = restan kemarin blok + panen HI blok
    final blokStock = <String, RestanBlokEntry>{};
    final allKeys = <String>{
      ...prevBlokMap.keys,
      ...panenMap.keys,
      ...current.blokRestanList.map((e) => _normBlok(e.blok)),
      ...current.terminalRestanList.map((e) => _normBlok(e.blok)),
      ...current.kirimList.map((e) => _normBlok(e.blok)),
    }..removeWhere((k) => k.isEmpty);

    for (final k in allKeys) {
      final prevB = prevBlokMap[k];
      final pan = panenMap[k];
      final bjr = bjrPerBlok[k] ?? defaultBjr;
      final jjg = (prevB?.jjg ?? 0) + (pan?.jjg ?? 0);
      final brd = (prevB?.brndlKg ?? 0) + (pan?.brndlKg ?? 0);
      final kgRaw = (prevB?.kg ?? 0) + (pan?.kg ?? 0);

      blokStock[k] = RestanBlokEntry(
        blok: pan?.blok ?? prevB?.blok ?? k,
        jjg: jjg,
        kg: kgRaw > 0 ? kgRaw : jjg * bjr,
        brndlKg: brd,
      );
    }

    // Stok awal Terminal = restan kemarin terminal
    final termStock = <String, RestanBlokEntry>{
      for (final entry in prevTermMap.entries) entry.key: _cloneEntry(entry.value),
    };

    // 3. Restan Terminal (naik terminal -> potong Blok TPH)
    for (final t in current.terminalRestanList) {
      final k = _normBlok(t.blok);
      if (k.isEmpty) continue;
      final bjr = bjrPerBlok[k] ?? defaultBjr;
      final src = blokStock[k];

      final takeJjg = t.jjg < 0 ? 0 : t.jjg;
      final takeBrd = t.brndlKg > 0
          ? t.brndlKg
          : (src != null && src.jjg > 0
              ? src.brndlKg * _ratio(takeJjg.toDouble(), src.jjg.toDouble())
              : 0.0);
      final takeKg = t.kg > 0 ? t.kg : takeJjg * bjr;

      if (src != null) {
        final cutJjg = takeJjg < src.jjg ? takeJjg : src.jjg;
        final ratio = src.jjg > 0
            ? _ratio(cutJjg.toDouble(), src.jjg.toDouble())
            : 0.0;
        final cutBrd = takeBrd > 0
            ? (takeBrd < src.brndlKg ? takeBrd : src.brndlKg)
            : src.brndlKg * ratio;
        final cutKg = takeKg > 0
            ? (takeKg < src.kg ? takeKg : src.kg)
            : cutJjg * bjr;

        src.jjg -= cutJjg;
        src.brndlKg = (src.brndlKg - cutBrd).clamp(0.0, double.infinity);
        src.kg = (src.kg - cutKg).clamp(0.0, double.infinity);
      }

      final dst = termStock[k];
      if (dst == null) {
        termStock[k] = RestanBlokEntry(
          blok: t.blok.trim(),
          jjg: takeJjg,
          kg: takeKg,
          brndlKg: takeBrd,
        );
      } else {
        dst.jjg += takeJjg;
        dst.kg += takeKg;
        dst.brndlKg += takeBrd;
      }
    }

    // 4. Kirim PKS (potong Terminal dulu, sisa potong Blok TPH)
    final kirimNormalized = <RestanBlokEntry>[];
    for (final kr in current.kirimList) {
      final k = _normBlok(kr.blok);
      if (k.isEmpty) continue;
      final bjr = bjrPerBlok[k] ?? defaultBjr;

      int needJjg = kr.jjg < 0 ? 0 : kr.jjg;
      double needBrd = kr.brndlKg < 0 ? 0.0 : kr.brndlKg;
      double needKg = kr.kg > 0 ? kr.kg : needJjg * bjr;

      final term = termStock[k];
      if (term != null && (term.jjg > 0 || term.brndlKg > 0)) {
        final cutJjg = needJjg < term.jjg ? needJjg : term.jjg;
        final ratio = term.jjg > 0
            ? _ratio(cutJjg.toDouble(), term.jjg.toDouble())
            : 0.0;
        final cutBrd = needBrd > 0
            ? (needBrd < term.brndlKg ? needBrd : term.brndlKg)
            : term.brndlKg * ratio;
        final cutKg = needKg > 0
            ? (needKg < term.kg ? needKg : term.kg)
            : cutJjg * bjr;

        term.jjg -= cutJjg;
        term.brndlKg = (term.brndlKg - cutBrd).clamp(0.0, double.infinity);
        term.kg = (term.kg - cutKg).clamp(0.0, double.infinity);

        needJjg -= cutJjg;
        needBrd = (needBrd - cutBrd).clamp(0.0, double.infinity);
        needKg = (needKg - cutKg).clamp(0.0, double.infinity);
      }

      final blok = blokStock[k];
      if (blok != null && (needJjg > 0 || needBrd > 0)) {
        final cutJjg = needJjg < blok.jjg ? needJjg : blok.jjg;
        final ratio = blok.jjg > 0
            ? _ratio(cutJjg.toDouble(), blok.jjg.toDouble())
            : 0.0;
        final cutBrd = needBrd > 0
            ? (needBrd < blok.brndlKg ? needBrd : blok.brndlKg)
            : blok.brndlKg * ratio;
        final cutKg = needKg > 0
            ? (needKg < blok.kg ? needKg : blok.kg)
            : cutJjg * bjr;

        blok.jjg -= cutJjg;
        blok.brndlKg = (blok.brndlKg - cutBrd).clamp(0.0, double.infinity);
        blok.kg = (blok.kg - cutKg).clamp(0.0, double.infinity);
      }

      kirimNormalized.add(RestanBlokEntry(
        blok: kr.blok.trim(),
        jjg: kr.jjg,
        kg: kr.kg > 0 ? kr.kg : kr.jjg * bjr,
        brndlKg: kr.brndlKg,
      ));
    }

    final blokList = blokStock.values
        .where((e) =>
            e.jjg > 0 ||
            e.brndlKg > 0 ||
            panenMap.containsKey(_normBlok(e.blok)))
        .toList()
      ..sort((a, b) => a.blok.compareTo(b.blok));

    final termList = termStock.values
        .where((e) => e.jjg > 0 || e.brndlKg > 0)
        .toList()
      ..sort((a, b) => a.blok.compareTo(b.blok));

    final panenList = panenMap.values.toList()
      ..sort((a, b) => a.blok.compareTo(b.blok));

    final prevTotalJjg = prevBlokMap.values.fold<int>(0, (s, e) => s + e.jjg) +
        prevTermMap.values.fold<int>(0, (s, e) => s + e.jjg);
    final prevTotalKg = prevBlokMap.values.fold<double>(0, (s, e) => s + e.kg) +
        prevTermMap.values.fold<double>(0, (s, e) => s + e.kg);
    final prevTotalBrd =
        prevBlokMap.values.fold<double>(0, (s, e) => s + e.brndlKg) +
            prevTermMap.values.fold<double>(0, (s, e) => s + e.brndlKg);

    final panenJjgTotal = hasLhpInput
        ? panenList.fold<int>(0, (s, e) => s + e.jjg)
        : (current.panenHiJjg > 0
            ? current.panenHiJjg
            : panenList.fold<int>(0, (s, e) => s + e.jjg));
    final panenKgTotal = hasLhpInput
        ? panenList.fold<double>(0, (s, e) => s + e.kg)
        : (current.panenHiKg > 0
            ? current.panenHiKg
            : panenList.fold<double>(0, (s, e) => s + e.kg));
    final brdTotal = hasLhpInput
        ? panenList.fold<double>(0, (s, e) => s + e.brndlKg)
        : (current.brondolKg > 0
            ? current.brondolKg
            : panenList.fold<double>(0, (s, e) => s + e.brndlKg));

    return RestanData(
      restanKmrnJjg: previousDay != null ? prevTotalJjg : current.restanKmrnJjg,
      restanKmrnKg: previousDay != null ? prevTotalKg : current.restanKmrnKg,
      restanKmrnBrndlKg:
          previousDay != null ? prevTotalBrd : current.restanKmrnBrndlKg,
      panenHiJjg: panenJjgTotal,
      panenHiKg: panenKgTotal,
      brondolKg: brdTotal,
      panenPerBlokList: panenList,
      kirimList: kirimNormalized.isNotEmpty ? kirimNormalized : current.kirimList,
      blokRestanList: blokList,
      terminalRestanList: termList,
    );
  }

  static List<RealisasiLaporan> recalculateAfdelingChain(
    List<RealisasiLaporan> laporanList, {
    Map<String, double> bjrPerBlok = const {},
    double defaultBjr = 9.0,
  }) {
    final sortedAsc = List<RealisasiLaporan>.from(laporanList)
      ..sort((a, b) => a.tanggal.compareTo(b.tanggal));

    RestanData? prevRestan;

    for (final lap in sortedAsc) {
      if (!_isPanenRestanTemplate(lap.jenisTemplate)) continue;

      final current = lap.restanData ?? RestanData();
      final synced = reconcile(
        current: current,
        blokLhpList: lap.blokLhpList,
        bjrPerBlok: bjrPerBlok,
        defaultBjr: defaultBjr,
        previousDay: prevRestan,
      );

      lap.restanData = synced;
      prevRestan = synced;
    }

    return sortedAsc;
  }
}
