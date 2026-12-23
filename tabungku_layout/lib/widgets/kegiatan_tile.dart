import 'package:flutter/material.dart';

import '../models/kegiatan.dart';
import '../utils/format.dart';

/// Komponen item daftar kegiatan & transaksi dengan indikator warna masuk/keluar,
/// centang status selesai, edit, dan tombol hapus.
class KegiatanTile extends StatelessWidget {
  final Kegiatan kegiatan;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onHapus;

  const KegiatanTile({
    super.key,
    required this.kegiatan,
    required this.onToggle,
    required this.onEdit,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final k = kegiatan;

    final Color warnaAksen;
    final Color warnaLatarIkon;
    final IconData ikonTipe;
    if (k.tipe == Tipe.pemasukan) {
      warnaAksen = const Color(0xFF16A34A);
      warnaLatarIkon = const Color(0xFFDCFCE7);
      ikonTipe = Icons.arrow_downward_rounded;
    } else if (k.tipe == Tipe.pengeluaran) {
      warnaAksen = const Color(0xFFDC2626);
      warnaLatarIkon = const Color(0xFFFFE4E6);
      ikonTipe = Icons.arrow_upward_rounded;
    } else {
      warnaAksen = const Color(0xFF0284C7);
      warnaLatarIkon = const Color(0xFFE0F2FE);
      ikonTipe = Icons.event_note_rounded;
    }

    final subjudulBagian = <String>[
      if (k.tipe == Tipe.pengeluaran && k.kategori != '-') k.kategori,
      if (k.tipe == Tipe.pemasukan) 'Pemasukan',
      if (k.tipe == Tipe.tanpa) 'Kegiatan Harian',
      k.tanggal,
    ];

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tema.colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Checkbox(
                value: k.selesai,
                onChanged: (_) => onToggle(),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: warnaLatarIkon,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(ikonTipe, color: warnaAksen, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      k.judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            k.selesai ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subjudulBagian.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.bodySmall?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (k.tipe != Tipe.tanpa) ...[
                const SizedBox(width: 8),
                Text(
                  '${k.tipe == Tipe.pemasukan ? '+ ' : '- '}${rupiah(k.nominal)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: warnaAksen,
                  ),
                ),
              ],
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: onHapus,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
