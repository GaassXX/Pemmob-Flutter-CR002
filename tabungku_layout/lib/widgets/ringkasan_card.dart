import 'package:flutter/material.dart';

import '../models/kegiatan.dart';
import '../utils/format.dart';

/// Kartu utama ringkasan tabungan & kegiatan bernuansa Modern Navy Fintech
/// yang responsif di berbagai ukuran layar (Sub-CPMK-1.1).
class RingkasanCard extends StatelessWidget {
  final String judul;
  final String subjudul;
  final Ringkasan ringkasan;
  final int? target;

  const RingkasanCard({
    super.key,
    required this.judul,
    this.subjudul = 'Rekening TabungKu Cloud',
    required this.ringkasan,
    this.target,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final isDark = tema.brightness == Brightness.dark;
    final warnaKartu = isDark
        ? tema.colorScheme.primaryContainer
        : tema.colorScheme.primary;
    final warnaTeks = isDark
        ? tema.colorScheme.onPrimaryContainer
        : tema.colorScheme.onPrimary;
    final warnaSubTeks = warnaTeks.withOpacity(0.78);

    final r = ringkasan;
    final t = target;
    final rasio = (t != null && t > 0)
        ? (r.tabungan / t).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final persen = (t != null && t > 0)
        ? ((r.tabungan / t) * 100).clamp(0.0, 999.0)
        : 0.0;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: warnaKartu,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: warnaTeks.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.savings_rounded, color: warnaTeks, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: warnaTeks,
                        ),
                      ),
                      Text(
                        subjudul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: warnaSubTeks),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: warnaTeks.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.checklist_rounded, size: 15, color: warnaTeks),
                      const SizedBox(width: 4),
                      Text(
                        '${r.selesai}/${r.jumlahKegiatan}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: warnaTeks,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selisih Tabungan',
                        style: TextStyle(fontSize: 12, color: warnaSubTeks),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          rupiah(r.tabungan),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: warnaTeks,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (t != null && t > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    height: 38,
                    width: 1,
                    color: warnaTeks.withOpacity(0.24),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Target Harian',
                          style: TextStyle(fontSize: 12, color: warnaSubTeks),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            rupiah(t),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: warnaTeks,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: warnaTeks.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MiniArusKas(
                      ikon: Icons.arrow_downward_rounded,
                      label: 'Pemasukan',
                      nilai: rupiah(r.pemasukan),
                      warnaIkon: const Color(0xFF4ADE80),
                      warnaTeks: warnaTeks,
                    ),
                  ),
                  Container(
                    height: 28,
                    width: 1,
                    color: warnaTeks.withOpacity(0.2),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniArusKas(
                      ikon: Icons.arrow_upward_rounded,
                      label: 'Pengeluaran',
                      nilai: rupiah(r.pengeluaran),
                      warnaIkon: const Color(0xFFFDA4AF),
                      warnaTeks: warnaTeks,
                    ),
                  ),
                ],
              ),
            ),
            if (t != null && t > 0) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _pesanTarget(r.tabungan, t),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: warnaSubTeks),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${persen.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: warnaTeks,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: rasio,
                  minHeight: 7,
                  backgroundColor: warnaTeks.withOpacity(0.22),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _pesanTarget(int tabungan, int target) {
  if (tabungan >= target) {
    return 'Target harian tercapai!';
  }
  if (tabungan < 0) {
    return 'Pengeluaran melebihi pemasukan';
  }
  return 'Kurang ${rupiah(target - tabungan)} menuju target';
}

class _MiniArusKas extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  final Color warnaIkon;
  final Color warnaTeks;

  const _MiniArusKas({
    required this.ikon,
    required this.label,
    required this.nilai,
    required this.warnaIkon,
    required this.warnaTeks,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(ikon, color: warnaIkon, size: 18),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: warnaTeks.withOpacity(0.78),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  nilai,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: warnaTeks,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
