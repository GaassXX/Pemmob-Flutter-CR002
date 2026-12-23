import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/kegiatan_controller.dart';
import '../models/kegiatan.dart';
import '../utils/format.dart';
import '../widgets/galat_view.dart';

/// Halaman tambah / ubah kegiatan & transaksi melalui REST API (`POST`/`PUT /kegiatan`).
/// Mendukung `Get.arguments` berupa [Kegiatan] (mode edit) atau [Tipe] (preset aksi cepat).
class FormKegiatanPage extends StatefulWidget {
  final Kegiatan? kegiatanAwal;
  const FormKegiatanPage({super.key, this.kegiatanAwal});

  @override
  State<FormKegiatanPage> createState() => _FormKegiatanPageState();
}

class _FormKegiatanPageState extends State<FormKegiatanPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulCtrl;
  late final TextEditingController _nominalCtrl;

  Kegiatan? _diedit;
  late DateTime _tanggal;
  late Tipe _tipe;
  late String _kategori;

  @override
  void initState() {
    super.initState();
    final arg = widget.kegiatanAwal ?? Get.arguments;
    if (arg is Kegiatan) {
      _diedit = arg;
    }

    final k = _diedit;
    final ctrl = Get.find<KegiatanController>();

    _judulCtrl = TextEditingController(text: k?.judul ?? '');
    _nominalCtrl = TextEditingController(
      text: (k != null && k.nominal > 0) ? '${k.nominal}' : '',
    );
    _tanggal =
        k != null ? DateTime.parse(k.tanggal) : ctrl.selectedDate.value;

    if (k != null) {
      _tipe = k.tipe;
    } else if (arg is Tipe) {
      _tipe = arg;
    } else {
      _tipe = Tipe.pemasukan;
    }

    _kategori = (k != null && kategoriPengeluaran.contains(k.kategori))
        ? k.kategori
        : kategoriPengeluaran.first;
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _nominalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (dipilih != null && mounted) {
      setState(() => _tanggal = dipilih);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final ctrl = Get.find<KegiatanController>();
    final adaUang = _tipe != Tipe.tanpa;
    final data = Kegiatan(
      id: _diedit?.id,
      judul: _judulCtrl.text.trim(),
      tanggal: fmtTanggal(_tanggal),
      selesai: _diedit?.selesai ?? false,
      tipe: _tipe,
      nominal: adaUang ? int.parse(_nominalCtrl.text.trim()) : 0,
      kategori: _tipe == Tipe.pengeluaran ? _kategori : '-',
    );

    try {
      await ctrl.simpanKegiatan(data, isBaru: _diedit == null);
      if (mounted) {
        Get.back(result: true);
      }
    } catch (e) {
      // Form tetap terbuka agar isian pengguna tidak hilang saat jaringan gagal.
      if (mounted) {
        tampilkanGalat(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<KegiatanController>();
    final isBaru = _diedit == null;
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isBaru ? 'Tambah Catatan Baru' : 'Ubah Catatan'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: tema.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Jenis Catatan',
                        style: tema.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<Tipe>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: Tipe.pemasukan,
                            icon: Icon(Icons.arrow_downward_rounded, size: 16),
                            label: Text('Pemasukan'),
                          ),
                          ButtonSegment(
                            value: Tipe.pengeluaran,
                            icon: Icon(Icons.arrow_upward_rounded, size: 16),
                            label: Text('Pengeluaran'),
                          ),
                          ButtonSegment(
                            value: Tipe.tanpa,
                            icon: Icon(Icons.event_note_rounded, size: 16),
                            label: Text('Kegiatan'),
                          ),
                        ],
                        selected: {_tipe},
                        onSelectionChanged: (s) =>
                            setState(() => _tipe = s.first),
                      ),
                      const SizedBox(height: 18),
                      TextFormField(
                        key: const Key('input_judul_kegiatan'),
                        controller: _judulCtrl,
                        decoration: InputDecoration(
                          labelText: _tipe == Tipe.pemasukan
                              ? 'Judul Pemasukan / Tabungan'
                              : _tipe == Tipe.pengeluaran
                                  ? 'Judul Pengeluaran'
                                  : 'Nama Kegiatan',
                          hintText: _tipe == Tipe.pemasukan
                              ? 'Contoh: Menabung Uang Saku'
                              : 'Contoh: Beli Buku Kuliah',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Judul wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            side: BorderSide(color: tema.colorScheme.outline),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          leading: const Icon(Icons.calendar_month_rounded),
                          title: Text(tampilTanggal(_tanggal)),
                          trailing: const Icon(Icons.edit_calendar_rounded),
                          onTap: _pilihTanggal,
                        ),
                      ),
                      if (_tipe != Tipe.tanpa) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const Key('input_nominal_kegiatan'),
                          controller: _nominalCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Nominal (Rupiah)',
                            prefixText: 'Rp ',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final n = int.tryParse((v ?? '').trim());
                            if (n == null || n <= 0) {
                              return 'Nominal harus berupa angka lebih dari 0';
                            }
                            return null;
                          },
                        ),
                      ],
                      if (_tipe == Tipe.pengeluaran) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Kategori Pengeluaran',
                          style: tema.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final c in kategoriPengeluaran)
                              ChoiceChip(
                                label: Text(c),
                                selected: _kategori == c,
                                onSelected: (_) =>
                                    setState(() => _kategori = c),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      Obx(() {
                        final menyimpan = ctrl.isSubmitting.value;
                        return FilledButton.icon(
                          key: const Key('tombol_simpan_kegiatan'),
                          onPressed: menyimpan ? null : _simpan,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: menyimpan
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline_rounded),
                          label: Text(
                            menyimpan ? 'Menyimpan ke Cloud...' : 'Simpan Data',
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
