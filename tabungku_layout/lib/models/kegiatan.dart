enum Tipe { tanpa, pemasukan, pengeluaran }

const kategoriPengeluaran = [
  'Makan',
  'Transport',
  'Belajar',
  'Hiburan',
  'Lainnya',
];

class Kegiatan {
  final int? id;
  final String judul;
  final String tanggal; // format yyyy-MM-dd
  final bool selesai;
  final Tipe tipe;
  final int nominal;
  final String kategori;

  const Kegiatan({
    this.id,
    required this.judul,
    required this.tanggal,
    this.selesai = false,
    this.tipe = Tipe.tanpa,
    this.nominal = 0,
    this.kategori = '-',
  });

  Kegiatan salin({
    int? id,
    String? judul,
    String? tanggal,
    bool? selesai,
    Tipe? tipe,
    int? nominal,
    String? kategori,
  }) {
    return Kegiatan(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      tanggal: tanggal ?? this.tanggal,
      selesai: selesai ?? this.selesai,
      tipe: tipe ?? this.tipe,
      nominal: nominal ?? this.nominal,
      kategori: kategori ?? this.kategori,
    );
  }

  /// JSON untuk dikirim ke endpoint POST/PUT `/kegiatan`.
  Map<String, Object?> toJson() => {
        'judul': judul,
        'tanggal': tanggal,
        'selesai': selesai,
        'tipe': tipe.name,
        'nominal': nominal,
        'kategori': kategori,
      };

  factory Kegiatan.fromJson(Map<String, dynamic> j) => Kegiatan(
        id: j['id'] as int,
        judul: j['judul'] as String,
        tanggal: j['tanggal'] as String,
        selesai: j['selesai'] as bool,
        tipe: Tipe.values.byName(j['tipe'] as String),
        nominal: j['nominal'] as int,
        kategori: (j['kategori'] as String?) ?? '-',
      );
}

/// Ringkasan keuangan dan kegiatan untuk satu hari.
class Ringkasan {
  final int jumlahKegiatan;
  final int selesai;
  final int pemasukan;
  final int pengeluaran;

  const Ringkasan({
    required this.jumlahKegiatan,
    required this.selesai,
    required this.pemasukan,
    required this.pengeluaran,
  });

  static const kosong = Ringkasan(
    jumlahKegiatan: 0,
    selesai: 0,
    pemasukan: 0,
    pengeluaran: 0,
  );

  int get tabungan => pemasukan - pengeluaran;

  factory Ringkasan.fromJson(Map<String, dynamic> j) => Ringkasan(
        jumlahKegiatan: j['jumlah_kegiatan'] as int,
        selesai: j['selesai'] as int,
        pemasukan: j['pemasukan'] as int,
        pengeluaran: j['pengeluaran'] as int,
      );
}

/// Hasil GET `/laporan/harian`.
class LaporanHarian {
  final Ringkasan ringkasan;
  final Map<String, int> perKategori;

  const LaporanHarian(this.ringkasan, this.perKategori);

  factory LaporanHarian.fromJson(Map<String, dynamic> j) =>
      LaporanHarian(Ringkasan.fromJson(j), {
        for (final e in (j['per_kategori'] as List<dynamic>? ?? const []))
          (e as Map<String, dynamic>)['kategori'] as String: e['total'] as int,
      });
}
