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

String buildWhatsAppReport(MaterialReportSummary s) {
  final buf = StringBuffer()
    ..writeln('*REALISASI KERJA & MATERIAL*')
    ..writeln('Tanggal : ${s.tanggal}')
    ..writeln('Afdeling: ${s.afdeling}')
    ..writeln('Pekerja : ${s.jenisKerja}')
    ..writeln('Mandor  : ${s.kemandoran}')
    ..writeln('------------------------')
    ..writeln('Blok    : ${s.jumlahBlok} blok')
    ..writeln('Rencana : ${s.rencanaHa.toStringAsFixed(2)} Ha')
    ..writeln('Real HI : ${s.realisasiHiHa.toStringAsFixed(2)} Ha')
    ..writeln('Real SHI: ${s.realisasiShiHa.toStringAsFixed(2)} Ha (${s.persenShi.toStringAsFixed(1)}%)')
    ..writeln('Material: ${s.pemakaianKg.toStringAsFixed(2)} Kg (Sisa ${s.sisaKg.toStringAsFixed(2)} Kg)')
    ..writeln('TK      : ${s.totalTk} org');

  if (s.catatan.trim().isNotEmpty) {
    buf
      ..writeln('------------------------')
      ..writeln('Catatan : ${s.catatan.trim()}');
  }
  return buf.toString().trimRight();
}
