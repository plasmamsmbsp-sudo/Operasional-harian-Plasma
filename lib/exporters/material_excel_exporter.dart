import 'dart:io';
import 'package:excel/excel.dart' as xls;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../screens/material_work_home_screen.dart';

class MaterialExcelExporter {
  MaterialExcelExporter._();

  static double _safeNum(double value) {
    if (value.isNaN || value.isInfinite) return 0.0;
    return value;
  }

  static String _sanitizeSegment(String raw) {
    return raw
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static String _formatMaterialsDetail(MaterialBlokItem item) {
    final entries = <String>[
      '${item.namaMaterial}: ${_safeNum(item.pakaiMaterialShiAman).toStringAsFixed(3)}/${_safeNum(item.kebutuhanEfektif).toStringAsFixed(3)} ${item.satuanMaterial}',
      ...item.materialTambahan.map(
        (m) =>
            '${m.nama}: ${_safeNum(m.pakaiShiAman).toStringAsFixed(3)}/${_safeNum(m.kebutuhanEfektif).toStringAsFixed(3)} ${m.satuan}',
      ),
    ];
    return entries.join(' | ');
  }

  static Future<File> exportWorkbook({
    required DateTime tanggal,
    required String afdeling,
    required String kemandoran,
    required List<String> jenisPekerjaan,
    required List<MaterialBlokItem> items,
    required List<MasterBlokKerja> masterBlokKerja,
    required Map<String, double> Function(String pekerjaan) ringkasanByPekerjaan,
  }) async {
    final excel = xls.Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    final sheetRekap = excel['Rekapitulasi'];
    final sheetRincian = excel['Rincian_Blok'];
    final sheetMaster = excel['Master_Blok_Kerja'];

    if (defaultSheet != null && defaultSheet != 'Rekapitulasi') {
      excel.delete(defaultSheet);
    }

    final tglLabel = DateFormat('dd-MM-yyyy').format(tanggal);
    final tglFile = DateFormat('yyyy-MM-dd').format(tanggal);

    final titleStyle = xls.CellStyle(
      bold: true,
      fontSize: 12,
      fontColorHex: xls.ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: xls.ExcelColor.fromHexString('#0F172A'),
      horizontalAlign: xls.HorizontalAlign.Left,
      verticalAlign: xls.VerticalAlign.Center,
    );

    final headerStyle = xls.CellStyle(
      bold: true,
      fontSize: 10,
      fontColorHex: xls.ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: xls.ExcelColor.fromHexString('#065F46'),
      horizontalAlign: xls.HorizontalAlign.Center,
      verticalAlign: xls.VerticalAlign.Center,
    );

    final zebraStyle = xls.CellStyle(
      backgroundColorHex: xls.ExcelColor.fromHexString('#F8FAFC'),
      verticalAlign: xls.VerticalAlign.Center,
    );

    final totalStyle = xls.CellStyle(
      bold: true,
      fontSize: 10,
      fontColorHex: xls.ExcelColor.fromHexString('#0F172A'),
      backgroundColorHex: xls.ExcelColor.fromHexString('#DCFCE7'),
      verticalAlign: xls.VerticalAlign.Center,
    );

    void styleRow(
      xls.Sheet sheet,
      int rowIndex,
      xls.CellStyle style,
      int colCount,
    ) {
      for (var c = 0; c < colCount; c++) {
        sheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: rowIndex))
            .cellStyle = style;
      }
    }

    // Sheet 1: Rekapitulasi per Jenis Kerja
    sheetRekap.appendRow([
      xls.TextCellValue('REKAPITULASI PEKERJAAN & MATERIAL — $afdeling'),
      xls.TextCellValue('Tanggal: $tglLabel'),
      xls.TextCellValue('Kemandoran: $kemandoran'),
    ]);
    styleRow(sheetRekap, 0, titleStyle, 14);

    final rekapHeaders = [
      'Jenis Pekerjaan',
      'Daftar Blok',
      'Jumlah Blok',
      'Luasan Rencana (Ha)',
      'Kebutuhan Material',
      'Realisasi HI',
      'Realisasi SHI',
      'Mat Pakai HI',
      'Mat Pakai SHI',
      'Sisa Luas (Ha)',
      'Sisa Material',
      'Total TK',
      '% Luasan',
      '% Material',
    ];
    sheetRekap.appendRow(
      rekapHeaders.map((h) => xls.TextCellValue(h)).toList(),
    );
    styleRow(sheetRekap, 1, headerStyle, rekapHeaders.length);

    int sumBlok = 0;
    int sumTk = 0;
    double sumLuas = 0;
    double sumKeb = 0;
    double sumHi = 0;
    double sumShi = 0;
    double sumMatHi = 0;
    double sumMatShi = 0;
    double sumSisaHa = 0;
    double sumSisaMat = 0;

    var rowIdx = 2;
    for (final pek in jenisPekerjaan) {
      final rows = items.where((e) => e.pekerjaan == pek).toList();
      final ring = ringkasanByPekerjaan(pek);
      final blokGabung = rows.map((e) => e.blok).toSet().join(', ');

      final jmlBlok = rows.length;
      final luasV = _safeNum(ring['luas'] ?? 0);
      final kebV = _safeNum(ring['kebutuhan'] ?? 0);
      final hiV = _safeNum(ring['hi'] ?? 0);
      final shiV = _safeNum(ring['shi'] ?? 0);
      final matHiV = _safeNum(ring['pakaiHi'] ?? 0);
      final matShiV = _safeNum(ring['pakaiShi'] ?? 0);
      final sisaHaV = _safeNum(ring['sisaHa'] ?? 0);
      final sisaMatV = _safeNum(ring['sisaMaterial'] ?? 0);
      final tkV = _safeNum(ring['totalTk'] ?? 0).round();
      final pctLuasV = _safeNum(ring['persenLuas'] ?? 0);
      final pctMatV = _safeNum(ring['persenMaterial'] ?? 0);

      sumBlok += jmlBlok;
      sumTk += tkV;
      sumLuas += luasV;
      sumKeb += kebV;
      sumHi += hiV;
      sumShi += shiV;
      sumMatHi += matHiV;
      sumMatShi += matShiV;
      sumSisaHa += sisaHaV;
      sumSisaMat += sisaMatV;

      sheetRekap.appendRow([
        xls.TextCellValue(pek),
        xls.TextCellValue(blokGabung),
        xls.IntCellValue(jmlBlok),
        xls.DoubleCellValue(luasV),
        xls.DoubleCellValue(kebV),
        xls.DoubleCellValue(hiV),
        xls.DoubleCellValue(shiV),
        xls.DoubleCellValue(matHiV),
        xls.DoubleCellValue(matShiV),
        xls.DoubleCellValue(sisaHaV),
        xls.DoubleCellValue(sisaMatV),
        xls.IntCellValue(tkV),
        xls.DoubleCellValue(pctLuasV),
        xls.DoubleCellValue(pctMatV),
      ]);
      if (rowIdx.isOdd) {
        styleRow(sheetRekap, rowIdx, zebraStyle, rekapHeaders.length);
      }
      rowIdx++;
    }

    final totalPctLuas =
        sumLuas > 0 ? ((sumShi / sumLuas) * 100.0).clamp(0.0, 100.0) : 0.0;
    final totalPctMat =
        sumKeb > 0 ? ((sumMatShi / sumKeb) * 100.0).clamp(0.0, 100.0) : 0.0;

    sheetRekap.appendRow([
      xls.TextCellValue('TOTAL KESELURUHAN'),
      xls.TextCellValue(''),
      xls.IntCellValue(sumBlok),
      xls.DoubleCellValue(_safeNum(sumLuas)),
      xls.DoubleCellValue(_safeNum(sumKeb)),
      xls.DoubleCellValue(_safeNum(sumHi)),
      xls.DoubleCellValue(_safeNum(sumShi)),
      xls.DoubleCellValue(_safeNum(sumMatHi)),
      xls.DoubleCellValue(_safeNum(sumMatShi)),
      xls.DoubleCellValue(_safeNum(sumSisaHa)),
      xls.DoubleCellValue(_safeNum(sumSisaMat)),
      xls.IntCellValue(sumTk),
      xls.DoubleCellValue(_safeNum(totalPctLuas)),
      xls.DoubleCellValue(_safeNum(totalPctMat)),
    ]);
    styleRow(sheetRekap, rowIdx, totalStyle, rekapHeaders.length);

    // Sheet 2: Rincian Blok
    final rincianHeaders = [
      'Tanggal',
      'Afdeling',
      'Kemandoran',
      'Jenis Pekerjaan',
      'Blok',
      'Opsi Blok',
      'Luas Rencana (Ha)',
      'Pokok',
      'Rencana',
      'Satuan',
      'Realisasi HI',
      'Realisasi SHI',
      'TK HI',
      'Output Ha/TK',
      'Output Kg/TK',
      'Sisa Luas (Ha)',
      '% Luasan',
      'Material Utama',
      'Dosis',
      'Kebutuhan Material',
      'Pakai HI',
      'Pakai SHI',
      'Sisa Material',
      '% Material',
      'Rincian Semua Material (Pakai SHI / Keb)',
    ];
    sheetRincian.appendRow(
      rincianHeaders.map((h) => xls.TextCellValue(h)).toList(),
    );
    styleRow(sheetRincian, 0, headerStyle, rincianHeaders.length);

    for (var i = 0; i < items.length; i++) {
      final r = items[i];
      final rowNum = i + 1;
      sheetRincian.appendRow([
        xls.TextCellValue(r.tanggal.isNotEmpty ? r.tanggal : tglLabel),
        xls.TextCellValue(r.afdeling),
        xls.TextCellValue(r.kemandoran),
        xls.TextCellValue(r.pekerjaan),
        xls.TextCellValue(r.blok),
        xls.TextCellValue(modeSatuanBlokLabel(r.modeSatuan)),
        xls.DoubleCellValue(_safeNum(r.luasRencana)),
        xls.IntCellValue(r.pokok),
        xls.DoubleCellValue(_safeNum(r.planBlok)),
        xls.TextCellValue(r.satuanPlan),
        xls.DoubleCellValue(_safeNum(r.realisasiHiAman)),
        xls.DoubleCellValue(_safeNum(r.realisasiShiAman)),
        xls.IntCellValue(r.jumlahTk),
        xls.DoubleCellValue(_safeNum(r.outputHaPerTk)),
        xls.DoubleCellValue(_safeNum(r.outputKgPerTk)),
        xls.DoubleCellValue(_safeNum(r.sisaHa)),
        xls.DoubleCellValue(_safeNum(r.persenLuasan)),
        xls.TextCellValue(r.namaMaterial),
        xls.DoubleCellValue(_safeNum(r.dosis)),
        xls.DoubleCellValue(_safeNum(r.kebutuhanEfektif)),
        xls.DoubleCellValue(_safeNum(r.pakaiMaterialHiAman)),
        xls.DoubleCellValue(_safeNum(r.pakaiMaterialShiAman)),
        xls.DoubleCellValue(_safeNum(r.sisaMaterial)),
        xls.DoubleCellValue(_safeNum(r.persenMaterial)),
        xls.TextCellValue(_formatMaterialsDetail(r)),
      ]);
      if (rowNum.isEven) {
        styleRow(sheetRincian, rowNum, zebraStyle, rincianHeaders.length);
      }
    }

    // Sheet 3: Master Blok Kerja
    final masterHeaders = [
      'Afdeling',
      'Kemandoran',
      'Jenis Pekerjaan',
      'Blok',
      'Opsi Blok',
      'Luas (Ha)',
      'Pokok',
      'Rencana',
      'Satuan',
      'Material & Dosis',
    ];
    sheetMaster.appendRow(
      masterHeaders.map((h) => xls.TextCellValue(h)).toList(),
    );
    styleRow(sheetMaster, 0, headerStyle, masterHeaders.length);

    for (var i = 0; i < masterBlokKerja.length; i++) {
      final m = masterBlokKerja[i];
      final rowNum = i + 1;
      final matStr = m.materialList
          .map(
            (x) =>
                '${x.nama}: ${_safeNum(x.dosis).toStringAsFixed(3)} ${x.satuan}/${x.basisDosis}',
          )
          .join(' | ');
      sheetMaster.appendRow([
        xls.TextCellValue(m.afdeling),
        xls.TextCellValue(m.kemandoran),
        xls.TextCellValue(m.pekerjaan),
        xls.TextCellValue(m.kodeBlok),
        xls.TextCellValue(modeSatuanBlokLabel(m.modeSatuan)),
        xls.DoubleCellValue(_safeNum(m.luasHa)),
        xls.IntCellValue(m.pokok),
        xls.DoubleCellValue(_safeNum(m.rencanaEfektif)),
        xls.TextCellValue(m.satuanRencana),
        xls.TextCellValue(matStr),
      ]);
      if (rowNum.isEven) {
        styleRow(sheetMaster, rowNum, zebraStyle, masterHeaders.length);
      }
    }

    final bytes = excel.encode();
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Gagal mengodekan workbook Excel.');
    }

    final dir = await getTemporaryDirectory();
    final unitSlug = _sanitizeSegment(afdeling);
    final fileName = 'Rekap_Ops_${unitSlug}_$tglFile.xlsx';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> exportAndShare({
    required DateTime tanggal,
    required String afdeling,
    required String kemandoran,
    required List<String> jenisPekerjaan,
    required List<MaterialBlokItem> items,
    required List<MasterBlokKerja> masterBlokKerja,
    required Map<String, double> Function(String pekerjaan) ringkasanByPekerjaan,
  }) async {
    final file = await exportWorkbook(
      tanggal: tanggal,
      afdeling: afdeling,
      kemandoran: kemandoran,
      jenisPekerjaan: jenisPekerjaan,
      items: items,
      masterBlokKerja: masterBlokKerja,
      ringkasanByPekerjaan: ringkasanByPekerjaan,
    );

    final tglLabel = DateFormat('dd-MM-yyyy').format(tanggal);
    await Share.shareXFiles(
      [
        XFile(
          file.path,
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
      ],
      text: 'Rekapan Excel Harian & Rekap Total Jenis Kerja ($afdeling - $tglLabel)',
    );
  }
}
