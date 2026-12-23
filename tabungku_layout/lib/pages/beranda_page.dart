import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/kegiatan_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/shell_controller.dart';
import '../models/kegiatan.dart';
import '../routes/app_routes.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/kegiatan_tile.dart';
import '../widgets/ringkasan_card.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key});

  Future<void> _pilihTanggal(
    BuildContext context,
    KegiatanController ctrl,
  ) async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: ctrl.selectedDate.value,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (dipilih != null) {
      await ctrl.gantiTanggal(dipilih);
    }
  }

  Future<void> _konfirmasiHapus(
    BuildContext context,
    KegiatanController ctrl,
    Kegiatan k,
  ) async {
    final setuju = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Hapus Data?'),
        content: Text('"${k.judul}" akan dihapus dari akun TabungKu Cloud.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju == true && k.id != null) {
      try {
        await ctrl.hapusKegiatan(k.id!);
      } catch (e) {
        if (context.mounted) tampilkanGalat(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<KegiatanController>();
    final settings = Get.find<SettingsController>();
    final auth = Get.find<AuthController>();
    final tema = Theme.of(context);

    return Obx(() {
      if (ctrl.isLoading.value && ctrl.daftarKegiatan.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }

      final err = ctrl.galat.value;
      if (err != null && ctrl.daftarKegiatan.isEmpty) {
        return GalatView(
          galat: err,
          onCobaLagi: () => ctrl.muatData(),
        );
      }

      final tanggal = ctrl.selectedDate.value;
      final namaPengguna = auth.currentUser.value?.nama ?? 'Pengguna';

      return RefreshIndicator(
        onRefresh: () => ctrl.muatData(tampilkanLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ctrl.isLoading.value)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: LinearProgressIndicator(minHeight: 3),
                      ),

                    // Baris sapaan pengguna & pemilih tanggal
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, $namaPengguna',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tema.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                tampilTanggal(tanggal),
                                style: tema.textTheme.bodySmall?.copyWith(
                                  color: tema.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _pilihTanggal(context, ctrl),
                          icon: const Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                          ),
                          label: const Text('Tanggal'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Kartu Utama Ringkasan Tabungan
                    RingkasanCard(
                      judul: 'Tabungan Kuliah & Harian',
                      subjudul: auth.currentUser.value?.email ??
                          'Rekening TabungKu Cloud',
                      ringkasan: ctrl.ringkasan.value,
                      target: settings.targetHarian.value,
                    ),
                    const SizedBox(height: 18),

                    // Tiga Tombol Aksi Cepat (Menabung, Tarik, Riwayat/Laporan)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _TombolAksiCepat(
                          ikon: Icons.add_circle_outline_rounded,
                          label: 'Menabung',
                          warnaLatar: const Color(0xFFE0F2FE),
                          warnaIkon: const Color(0xFF0284C7),
                          onTap: () => Get.toNamed(
                            Routes.formKegiatan,
                            arguments: Tipe.pemasukan,
                          ),
                        ),
                        _TombolAksiCepat(
                          ikon: Icons.remove_circle_outline_rounded,
                          label: 'Tarik / Keluar',
                          warnaLatar: const Color(0xFFFFE4E6),
                          warnaIkon: const Color(0xFFE11D48),
                          onTap: () => Get.toNamed(
                            Routes.formKegiatan,
                            arguments: Tipe.pengeluaran,
                          ),
                        ),
                        _TombolAksiCepat(
                          ikon: Icons.analytics_outlined,
                          label: 'Laporan',
                          warnaLatar: const Color(0xFFF1F5F9),
                          warnaIkon: const Color(0xFF475569),
                          onTap: () {
                            if (Get.isRegistered<ShellController>()) {
                              Get.find<ShellController>().pilihTab(1);
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Filter Tipe Transaksi/Kegiatan
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('Semua'),
                            selected: ctrl.filterTipe.value == null,
                            onSelected: (_) => ctrl.setFilterTipe(null),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Pemasukan'),
                            selected: ctrl.filterTipe.value == Tipe.pemasukan,
                            onSelected: (_) =>
                                ctrl.setFilterTipe(Tipe.pemasukan),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Pengeluaran'),
                            selected:
                                ctrl.filterTipe.value == Tipe.pengeluaran,
                            onSelected: (_) =>
                                ctrl.setFilterTipe(Tipe.pengeluaran),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Kegiatan'),
                            selected: ctrl.filterTipe.value == Tipe.tanpa,
                            onSelected: (_) => ctrl.setFilterTipe(Tipe.tanpa),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'Riwayat Transaksi & Kegiatan',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (err != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tema.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: tema.colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                err.pesan,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tema.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => ctrl.muatData(),
                              child: const Text('Ulangi'),
                            ),
                          ],
                        ),
                      ),

                    if (ctrl.daftarKegiatan.isEmpty)
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: tema.colorScheme.outlineVariant,
                          ),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(28),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 42,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Belum ada catatan pada tanggal ini.\nTekan tombol "Tambah Data" atau "Menabung" untuk mencatat.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      for (final k in ctrl.daftarKegiatan)
                        KegiatanTile(
                          kegiatan: k,
                          onToggle: () async {
                            try {
                              await ctrl.toggleSelesai(k);
                            } catch (e) {
                              if (context.mounted) tampilkanGalat(context, e);
                            }
                          },
                          onEdit: () => Get.toNamed(
                            Routes.formKegiatan,
                            arguments: k,
                          ),
                          onHapus: () => _konfirmasiHapus(context, ctrl, k),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _TombolAksiCepat extends StatelessWidget {
  final IconData ikon;
  final String label;
  final Color warnaLatar;
  final Color warnaIkon;
  final VoidCallback onTap;

  const _TombolAksiCepat({
    required this.ikon,
    required this.label,
    required this.warnaLatar,
    required this.warnaIkon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: warnaLatar,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, color: warnaIkon, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: warnaIkon,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
