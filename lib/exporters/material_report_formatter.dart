class MaterialReportSummary {
  final String tanggal;
  final String afdeling;
  final String jenisKerja;
  final String kemandoran;
  final int jumlahBlok;
  final double rencanaHa;
  final double realisasiHiHa;
  final double realisasiShiHa;
  final double pemakaianKg;
  final double sisaKg;
  final int totalTk;
  final String catatan;

  const MaterialReportSummary({
    required this.tanggal,
    required this.afdeling,
    required this.jenisKerja,
    required this.kemandoran,
    required this.jumlahBlok,
    required this.rencanaHa,
    required this.realisasiHiHa,
    required this.realisasiShiHa,
    required this.pemakaianKg,
    required this.sisaKg,
    required this.totalTk,
    this.catatan = '',
  });

  double get persenShi =>
      rencanaHa <= 0 ? 0 : (realisasiShiHa / rencanaHa) * 100;
}

String _formatExactNum(double value, {int maxDecimals = 6}) {
  if (value.isNaN || value.isInfinite) return '0';
  final fixed = value.toStringAsFixed(maxDecimals);
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return trimmed.isEmpty ? '0' : trimmed;
}

String _formatMaterialQty(MaterialReportSummary s, double value) {
  final combined = '${s.jenisKerja} ${s.catatan}'.toLowerCase();
  final isMetsulfuron = combined.contains('metsulf') ||
      combined.contains('metil') ||
      combined.contains('ally');
  if (isMetsulfuron) {
    return _formatExactNum(value, maxDecimals: 6);
  }
  return _formatExactNum(value, maxDecimals: 4);
}

String buildWhatsAppReport(MaterialReportSummary s) {
  final pakaiStr = _formatMaterialQty(s, s.pemakaianKg);
  final sisaStr = _formatMaterialQty(s, s.sisaKg);

  final buf = StringBuffer()
    ..writeln('*REALISASI KERJA & MATERIAL*')
    ..writeln('Tanggal : ${s.tanggal}')
    ..writeln('Afdeling: ${s.afdeling}')
    ..writeln('Pekerja : ${s.jenisKerja}')
    ..writeln('Mandor  : ${s.kemandoran}')
    ..writeln('------------------------')
    ..writeln('Blok    : ${s.jumlahBlok} blok')
    ..writeln('Rencana : ${_formatExactNum(s.rencanaHa, maxDecimals: 4)} Ha')
    ..writeln('Real HI : ${_formatExactNum(s.realisasiHiHa, maxDecimals: 4)} Ha')
    ..writeln('Real SHI: ${_formatExactNum(s.realisasiShiHa, maxDecimals: 4)} Ha (${_formatExactNum(s.persenShi, maxDecimals: 2)}%)')
    ..writeln('Material: $pakaiStr Kg (Sisa $sisaStr Kg)')
    ..writeln('TK      : ${s.totalTk} org');

  if (s.catatan.trim().isNotEmpty) {
    buf
      ..writeln('------------------------')
      ..writeln('Catatan : ${s.catatan.trim()}');
  }
  return buf.toString().trimRight();
}
