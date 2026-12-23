import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/kegiatan_controller.dart';
import '../controllers/settings_controller.dart';
import '../routes/app_routes.dart';
import '../utils/format.dart';
import '../widgets/dialog_api_url.dart';
import '../widgets/galat_view.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  Future<void> _konfirmasiKeluar(AuthController auth) async {
    final ya = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Token JWT tersimpan akan dihapus dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya == true) {
      await auth.logout();
    }
  }

  Future<void> _ujiTokenKedaluwarsa(
    BuildContext context,
    AuthController auth,
  ) async {
    await auth.simulasikanTokenKedaluwarsa();
    if (Get.isRegistered<KegiatanController>()) {
      await Get.find<KegiatanController>().muatData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final auth = Get.find<AuthController>();
    final tema = Theme.of(context);

    return Obx(() {
      final user = auth.currentUser.value;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Kartu Akun Pengguna
                  if (user != null)
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: tema.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor:
                                  tema.colorScheme.primaryContainer,
                              child: Text(
                                user.inisial,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: tema.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.nama,
                                    style:
                                        tema.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    user.email,
                                    style: tema.textTheme.bodySmall?.copyWith(
                                      color:
                                          tema.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              key: const Key('tombol_keluar'),
                              onPressed: () => _konfirmasiKeluar(auth),
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: const Text('Keluar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Target Tabungan Harian
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: tema.colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target Tabungan Harian',
                            style: tema.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rupiah(settings.targetHarian.value),
                            style: tema.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: tema.colorScheme.primary,
                            ),
                          ),
                          Slider(
                            value: settings.targetHarian.value
                                .clamp(0, 200000)
                                .toDouble(),
                            min: 0,
                            max: 200000,
                            divisions: 40,
                            label: rupiah(settings.targetHarian.value),
                            onChanged: (v) =>
                                settings.targetHarian.value = v.round(),
                            onChangeEnd: (v) async {
                              try {
                                await auth.ubahTargetHarian(v.round());
                              } catch (e) {
                                if (context.mounted) {
                                  tampilkanGalat(context, e);
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pengaturan Tema & Warna
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: tema.colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Mode Gelap'),
                            subtitle: const Text(
                              'Sesuaikan tampilan antarmuka terang/gelap',
                            ),
                            value: settings.themeMode.value == ThemeMode.dark,
                            onChanged: settings.simpanGelap,
                          ),
                          const Divider(height: 20),
                          Text(
                            'Palet Warna Tema',
                            style: tema.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            children: [
                              for (var i = 0;
                                  i < SettingsController.pilihanWarna.length;
                                  i++)
                                GestureDetector(
                                  onTap: () => settings.simpanWarna(i),
                                  child: CircleAvatar(
                                    backgroundColor:
                                        SettingsController.pilihanWarna[i],
                                    child: settings.seedColor.value ==
                                            SettingsController.pilihanWarna[i]
                                        ? const Icon(
                                            Icons.check_rounded,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Koneksi API & Simulasi Skenario Galat
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: tema.colorScheme.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.link_rounded),
                          title: const Text('Base URL REST API'),
                          subtitle: Text(settings.apiUrl.value),
                          trailing: const Icon(Icons.edit_rounded),
                          onTap: () => tampilkanDialogApiUrl(context),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.dns_outlined),
                          title: const Text('Status Server & Database'),
                          subtitle: const Text(
                            'Periksa koneksi ke endpoint GET /health',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Get.toNamed(Routes.statusServer),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          key: const Key('uji_token_kedaluwarsa'),
                          leading: const Icon(
                            Icons.lock_clock_outlined,
                            color: Color(0xFFB45309),
                          ),
                          title: const Text(
                            'Simulasi Token Kedaluwarsa (HTTP 401)',
                          ),
                          subtitle: const Text(
                            'Menguji penanganan auto-logout saat JWT ditolak server',
                          ),
                          trailing: const Icon(Icons.play_arrow_rounded),
                          onTap: () => _ujiTokenKedaluwarsa(context, auth),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}
