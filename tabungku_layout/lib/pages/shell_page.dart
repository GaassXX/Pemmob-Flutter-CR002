import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/kegiatan_controller.dart';
import '../controllers/laporan_controller.dart';
import '../controllers/shell_controller.dart';
import '../routes/app_routes.dart';
import 'beranda_page.dart';
import 'laporan_page.dart';
import 'pengaturan_page.dart';

/// Kerangka navigasi utama 3 tab berbasis GetX (`Obx` + `NavigationBar`).
class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  static const _judul = [
    'Ringkasan Tabungan',
    'Laporan Arus Kas',
    'Pengaturan',
  ];

  static const _halaman = [
    BerandaPage(),
    LaporanPage(),
    PengaturanPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    final auth = Get.find<AuthController>();
    final tema = Theme.of(context);

    return Obx(() {
      final index = shell.tabIndex.value;
      final user = auth.currentUser.value;

      return Scaffold(
        appBar: AppBar(
          title: Text(
            _judul[index],
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            if (index == 0 || index == 1)
              IconButton(
                tooltip: 'Segarkan data',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () {
                  if (index == 0 && Get.isRegistered<KegiatanController>()) {
                    Get.find<KegiatanController>().muatData();
                  } else if (index == 1 &&
                      Get.isRegistered<LaporanController>()) {
                    Get.find<LaporanController>().muatLaporan();
                  }
                },
              ),
            if (user != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Tooltip(
                  message: '${user.nama} (${user.email})',
                  child: GestureDetector(
                    onTap: () => shell.pilihTab(2),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: tema.colorScheme.primaryContainer,
                      child: Text(
                        user.inisial,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: IndexedStack(index: index, children: _halaman),
        floatingActionButton: index == 0
            ? FloatingActionButton.extended(
                key: const Key('fab_tambah_kegiatan'),
                onPressed: () => Get.toNamed(Routes.formKegiatan),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah Data'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: shell.pilihTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.savings_outlined),
              selectedIcon: Icon(Icons.savings_rounded),
              label: 'Ringkasan',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Pengaturan',
            ),
          ],
        ),
      );
    });
  }
}
