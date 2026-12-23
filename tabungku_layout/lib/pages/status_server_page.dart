import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/settings_controller.dart';
import '../services/health_service.dart';
import '../widgets/dialog_api_url.dart';

/// Halaman diagnostik koneksi ke endpoint `GET /health` backend TabungKu Cloud.
class StatusServerPage extends StatefulWidget {
  const StatusServerPage({super.key});

  @override
  State<StatusServerPage> createState() => _StatusServerPageState();
}

class _StatusServerPageState extends State<StatusServerPage> {
  late Future<StatusServer> _future;

  @override
  void initState() {
    super.initState();
    _future = cekServer();
  }

  void _periksaUlang() {
    setState(() {
      _future = cekServer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Status Server API')),
      body: FutureBuilder<StatusServer>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final s = snapshot.data;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _KartuStatus(
                    label: 'REST API (FastAPI)',
                    ok: s?.apiOk ?? false,
                    keterangan: s != null
                        ? 'Aktif • Latensi ${s.latensi.inMilliseconds} ms'
                        : '${snapshot.error}',
                  ),
                  const SizedBox(height: 8),
                  _KartuStatus(
                    label: 'Database Backend',
                    ok: s?.databaseOk ?? false,
                    keterangan: s == null
                        ? 'Tidak diketahui karena API tidak dapat dihubungi'
                        : s.databaseOk
                            ? 'Terhubung (${s.versiMysql ?? 'OK'})'
                            : s.detail ?? 'Database gagal dihubungi (503)',
                  ),
                  const SizedBox(height: 8),
                  Obx(
                    () => Card(
                      elevation: 0,
                      child: ListTile(
                        leading: const Icon(Icons.link_rounded),
                        title: const Text('Base URL Aktif'),
                        subtitle: Text(settings.apiUrl.value),
                        trailing: TextButton(
                          onPressed: () async {
                            await tampilkanDialogApiUrl(context);
                            _periksaUlang();
                          },
                          child: const Text('Ubah'),
                        ),
                      ),
                    ),
                  ),
                  if (s != null)
                    Card(
                      elevation: 0,
                      child: ListTile(
                        leading: const Icon(Icons.schedule_rounded),
                        title: const Text('Waktu Server'),
                        subtitle: Text(s.waktuServer),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _periksaUlang,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Periksa Ulang'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _KartuStatus extends StatelessWidget {
  final String label;
  final bool ok;
  final String keterangan;

  const _KartuStatus({
    required this.label,
    required this.ok,
    required this.keterangan,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        leading: Icon(
          ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
          color: ok ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
          size: 32,
        ),
        title: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(keterangan),
      ),
    );
  }
}
