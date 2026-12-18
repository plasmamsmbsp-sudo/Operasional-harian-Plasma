import 'package:flutter/material.dart';
import '../exporters/material_report_formatter.dart';

enum PosterStyleMode {
  executiveEmerald,
  cleanScorecard,
  highImpactBanner,
}

class MaterialPosterCard extends StatelessWidget {
  final MaterialReportSummary summary;
  final PosterStyleMode styleMode;
  final GlobalKey boundaryKey;
  final CustomPainter? backgroundPainter;
  final CustomPainter? logoPainter;

  const MaterialPosterCard({
    super.key,
    required this.summary,
    required this.styleMode,
    required this.boundaryKey,
    this.backgroundPainter,
    this.logoPainter,
  });

  bool get _isDarkTheme =>
      styleMode == PosterStyleMode.executiveEmerald ||
      styleMode == PosterStyleMode.highImpactBanner;

  @override
  Widget build(BuildContext context) {
    final bgColor = switch (styleMode) {
      PosterStyleMode.executiveEmerald => const Color(0xFF0B3D2E),
      PosterStyleMode.highImpactBanner => const Color(0xFF145A32),
      PosterStyleMode.cleanScorecard => const Color(0xFFF7F9F7),
    };

    final accentColor = _isDarkTheme
        ? const Color(0xFFF4C430) // Kuning emas identitas PT Kencana Agri
        : const Color(0xFF145A32);

    final primaryText = _isDarkTheme ? Colors.white : const Color(0xFF102A22);
    final mutedText = _isDarkTheme ? Colors.white70 : const Color(0xFF4A635A);
    final cardSurface = _isDarkTheme
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white;

    return RepaintBoundary(
      key: boundaryKey,
      child: Container(
        width: 540, // Lebar tetap agar hasil PNG tajam & tidak berubah antar-HP
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Layer 1: Background painter sawit (hanya tampil tipis agar angka tetap terbaca)
            if (backgroundPainter != null)
              Positioned.fill(
                child: Opacity(
                  opacity: _isDarkTheme ? 0.12 : 0.06,
                  child: CustomPaint(painter: backgroundPainter),
                ),
              ),

            // Layer 2: Konten utama poster
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(primaryText, mutedText, accentColor),
                  const SizedBox(height: 14),
                  _buildHeroKpi(cardSurface, primaryText, mutedText, accentColor),
                  const SizedBox(height: 12),
                  _buildDetailGrid(cardSurface, primaryText, mutedText, accentColor),
                  if (summary.catatan.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cardSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'Catatan: ${summary.catatan.trim()}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: primaryText,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _buildFooter(mutedText, accentColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color primaryText, Color mutedText, Color accentColor) {
    return Row(
      children: [
        if (logoPainter != null && styleMode != PosterStyleMode.cleanScorecard)
          Container(
            width: 44,
            height: 44,
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: CustomPaint(painter: logoPainter),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PT KENCANA AGRI • ${summary.afdeling.toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'LAPORAN ${summary.jenisKerja.toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: primaryText,
                ),
              ),
              Text(
                '${summary.tanggal}  •  Mandor: ${summary.kemandoran}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: mutedText),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroKpi(
    Color cardSurface,
    Color primaryText,
    Color mutedText,
    Color accentColor,
  ) {
    final pct = summary.persenShi.clamp(0, 999);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CAPAIAN SHI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: mutedText,
                ),
              ),
              Text(
                '${pct.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: accentColor,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${summary.realisasiShiHa.toStringAsFixed(2)} / ${summary.rencanaHa.toStringAsFixed(2)} Ha',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              Text(
                '${summary.jumlahBlok} Blok Aktif',
                style: TextStyle(fontSize: 12, color: mutedText),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailGrid(
    Color cardSurface,
    Color primaryText,
    Color mutedText,
    Color accentColor,
  ) {
    return Row(
      children: [
        Expanded(
          child: _metricBox(
            label: 'Realisasi HI',
            value: '${summary.realisasiHiHa.toStringAsFixed(2)} Ha',
            cardSurface: cardSurface,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _metricBox(
            label: 'Pakai Material',
            value: '${summary.pemakaianKg.toStringAsFixed(2)} Kg',
            cardSurface: cardSurface,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _metricBox(
            label: 'Sisa Material',
            value: '${summary.sisaKg.toStringAsFixed(2)} Kg',
            cardSurface: cardSurface,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _metricBox(
            label: 'Tenaga Kerja',
            value: '${summary.totalTk} Org',
            cardSurface: cardSurface,
            primaryText: accentColor,
            mutedText: mutedText,
          ),
        ),
      ],
    );
  }

  Widget _metricBox({
    required String label,
    required String value,
    required Color cardSurface,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: mutedText),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(Color mutedText, Color accentColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Ops Daily Report • Plasma Wanggarasi',
          style: TextStyle(fontSize: 10, color: mutedText),
        ),
        Text(
          'TERVERIFIKASI',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: accentColor,
          ),
        ),
      ],
    );
  }
}
