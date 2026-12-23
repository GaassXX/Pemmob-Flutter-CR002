import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../config/api_config.dart';
import '../controllers/settings_controller.dart';

/// Menampilkan dialog konfigurasi Base URL REST API.
Future<void> tampilkanDialogApiUrl(BuildContext context) async {
  final settings = Get.find<SettingsController>();
  final hasil = await showDialog<String>(
    context: context,
    builder: (_) => _DialogApiUrl(nilaiAwal: settings.apiUrl.value),
  );
  if (hasil != null) {
    await settings.simpanApiUrl(hasil);
  }
}

class _DialogApiUrl extends StatefulWidget {
  final String nilaiAwal;
  const _DialogApiUrl({required this.nilaiAwal});

  @override
  State<_DialogApiUrl> createState() => _DialogApiUrlState();
}

class _DialogApiUrlState extends State<_DialogApiUrl> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.nilaiAwal);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Konfigurasi Base URL API'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _ctrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Alamat Server FastAPI',
                hintText: 'http://10.0.2.2:8000',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final uri = Uri.tryParse((v ?? '').trim());
                if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
                  return 'Gunakan format http://alamat:port';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Emulator (10.0.2.2)'),
                  onPressed: () => _ctrl.text = 'http://10.0.2.2:8000',
                ),
                ActionChip(
                  label: const Text('Localhost (8000)'),
                  onPressed: () => _ctrl.text = 'http://localhost:8000',
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, apiUrlBawaan),
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _ctrl.text);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
