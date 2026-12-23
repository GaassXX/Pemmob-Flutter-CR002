import 'package:get/get.dart';

import '../data/kegiatan_repository.dart';
import '../models/kegiatan.dart';
import '../services/api_exception.dart';
import '../utils/format.dart';

/// Controller GetX untuk memuat laporan harian & agregasi 7 hari terakhir dari API.
class LaporanController extends GetxController {
  final KegiatanRepository _repo;

  LaporanController({required KegiatanRepository repository})
      : _repo = repository;

  final Rx<DateTime> tanggal = DateTime.now().obs;
  final Rx<Ringkasan> ringkasanHarian = Ringkasan.kosong.obs;
  final RxMap<String, int> perKategori = <String, int>{}.obs;
  final RxList<MapEntry<DateTime, Ringkasan>> tujuhHari =
      <MapEntry<DateTime, Ringkasan>>[].obs;

  final RxBool isLoading = false.obs;
  final Rxn<ApiException> galat = Rxn<ApiException>();

  @override
  void onInit() {
    super.onInit();
    muatLaporan();
  }

  Future<void> muatLaporan({bool tampilkanLoading = true}) async {
    if (tampilkanLoading) {
      isLoading.value = true;
    }
    galat.value = null;

    final basis = tanggal.value;
    final awal = DateTime(basis.year, basis.month, basis.day - 6);

    try {
      final hasil = await Future.wait([
        _repo.laporanHarian(fmtTanggal(basis)),
        _repo.rentang(awal, basis),
      ]);
      final harian = hasil[0] as LaporanHarian;
      final rentang = hasil[1] as List<MapEntry<DateTime, Ringkasan>>;

      ringkasanHarian.value = harian.ringkasan;
      perKategori.assignAll(harian.perKategori);
      tujuhHari.assignAll(rentang.reversed.toList());
    } catch (e) {
      final err = ApiException.dariError(e);
      if (!err.isTokenKedaluwarsa) {
        galat.value = err;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> gantiTanggal(DateTime baru) async {
    tanggal.value = baru;
    await muatLaporan();
  }

  Future<void> geserHari(int selisihHari) async {
    final d = tanggal.value;
    await gantiTanggal(DateTime(d.year, d.month, d.day + selisihHari));
  }
}
