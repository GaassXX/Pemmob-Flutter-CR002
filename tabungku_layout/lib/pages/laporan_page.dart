import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/laporan_controller.dart';
import '../controllers/settings_controller.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';
import '../widgets/ringkasan_card.dart';

class LaporanPage extends StatelessWidget {
  const LaporanPage({super.key});

  Future<void> _pilihTanggal(
    BuildContext context,
    LaporanController ctrl,
  ) async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: ctrl.tanggal.value,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (dipilih != null) {
      await ctrl.gantiTanggal(dipilih);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<LaporanController>();
    final settings = Get.find<SettingsController>();
    final tema = Theme.of(context);

    return Obx(() {
      if (ctrl.isLoading.value && ctrl.tujuhHari.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }

      final err = ctrl.galat.value;
      if (err != null && ctrl.tujuhHari.isEmpty) {
        return GalatView(
          galat: err,
          onCobaLagi: () => ctrl.muatLaporan(),
        );
      }

      final total7 = ctrl.tujuhHari.fold<int>(
        0,
        (sum, item) => sum + item.value.tabungan,
      );

      return RefreshIndicator(
        onRefresh: () => ctrl.muatLaporan(tampilkanLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () => ctrl.geserHari(-1),
                        ),
                        TextButton.icon(
                          onPressed: () => _pilihTanggal(context, ctrl),
                          icon: const Icon(Icons.calendar_month_rounded),
                          label: Text(tampilTanggal(ctrl.tanggal.value)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () => ctrl.geserHari(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    RingkasanCard(
                      judul: 'Ringkasan Harian',
                      subjudul: tampilTanggal(ctrl.tanggal.value),
                      ringkasan: ctrl.ringkasanHarian.value,
                      target: settings.targetHarian.value,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Pengeluaran per Kategori',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (ctrl.perKategori.isEmpty)
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: tema.colorScheme.outlineVariant,
                          ),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Tidak ada pengeluaran pada tanggal ini.',
                          ),
                        ),
                      )
                    else
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: tema.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              for (final e in ctrl.perKategori.entries)
                                _BarisKategori(
                                  nama: e.key,
                                  total: e.value,
                                  semua:
                                      ctrl.ringkasanHarian.value.pengeluaran,
                                ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Arus Kas 7 Hari Terakhir',
                          style: tema.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          rupiah(total7),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: total7 >= 0
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final item in ctrl.tujuhHari)
                      Card(
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: tema.colorScheme.outlineVariant,
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          title: Text(
                            tampilTanggal(item.key),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${item.value.jumlahKegiatan} catatan • '
                            'Masuk ${rupiah(item.value.pemasukan)} • '
                            'Keluar ${rupiah(item.value.pengeluaran)}',
                          ),
                          trailing: Text(
                            rupiah(item.value.tabungan),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: item.value.tabungan >= 0
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        ),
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

class _BarisKategori extends StatelessWidget {
  final String nama;
  final int total;
  final int semua;

  const _BarisKategori({
    required this.nama,
    required this.total,
    required this.semua,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(nama, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text(
                rupiah(total),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: semua == 0 ? 0.0 : (total / semua).clamp(0.0, 1.0),
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}
