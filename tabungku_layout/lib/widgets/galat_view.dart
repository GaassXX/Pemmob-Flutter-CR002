import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/api_exception.dart';

/// Menampilkan notifikasi galat singkat menggunakan GetX Snackbar
/// (disertai fallback ScaffoldMessenger agar tetap aman pada lingkungan widget test).
void tampilkanGalat(BuildContext context, Object error) {
  final err = ApiException.dariError(error);
  if (Get.overlayContext != null) {
    Get.snackbar(
      err.isTanpaKoneksi ? 'Koneksi Terputus' : 'Terjadi Kendala',
      err.pesan,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF991B1B),
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      duration: const Duration(seconds: 4),
      icon: Icon(
        err.isTanpaKoneksi ? Icons.cloud_off_rounded : Icons.error_outline,
        color: Colors.white,
      ),
    );
    return;
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err.pesan),
        backgroundColor: const Color(0xFF991B1B),
      ),
    );
  }
}

/// Komponen tampilan kondisi galat penuh (tanpa koneksi, server 5xx, dll.)
/// lengkap dengan tombol "Coba Lagi" dan pintasan "Cek Server".
class GalatView extends StatelessWidget {
  final Object galat;
  final VoidCallback onCobaLagi;

  const GalatView({
    super.key,
    required this.galat,
    required this.onCobaLagi,
  });

  @override
  Widget build(BuildContext context) {
    final err = ApiException.dariError(galat);
    final tema = Theme.of(context);

    final IconData ikon;
    final String judul;
    if (err.isTanpaKoneksi) {
      ikon = Icons.cloud_off_rounded;
      judul = 'Tidak Dapat Terhubung ke Server';
    } else if (err.isServerGagal) {
      ikon = Icons.dns_rounded;
      judul = 'Gangguan Layanan Server';
    } else {
      ikon = Icons.error_outline_rounded;
      judul = 'Gagal Memuat Data';
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: tema.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: tema.colorScheme.errorContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      ikon,
                      size: 40,
                      color: tema.colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    judul,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (err.kode != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tema.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'HTTP ${err.kode}',
                        style: tema.textTheme.labelSmall,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    err.pesan,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: onCobaLagi,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Get.toNamed(Routes.statusServer),
                        icon: const Icon(Icons.settings_ethernet_rounded),
                        label: const Text('Cek Server'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
