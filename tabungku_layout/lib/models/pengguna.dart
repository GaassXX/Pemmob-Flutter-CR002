class Pengguna {
  final int id;
  final String nama;
  final String email;
  final int targetHarian;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    this.targetHarian = 20000,
  });

  /// Menghasilkan maksimal 2 huruf inisial nama untuk ditampilkan di AppBar/Profil.
  String get inisial {
    final bagian = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (bagian.isEmpty) return 'U';
    if (bagian.length == 1) {
      return bagian.first.substring(0, 1).toUpperCase();
    }
    return '${bagian[0][0]}${bagian[1][0]}'.toUpperCase();
  }

  Pengguna copyWith({
    int? id,
    String? nama,
    String? email,
    int? targetHarian,
  }) {
    return Pengguna(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      targetHarian: targetHarian ?? this.targetHarian,
    );
  }

  factory Pengguna.fromJson(Map<String, dynamic> j) => Pengguna(
        id: j['id'] as int,
        nama: j['nama'] as String,
        email: j['email'] as String,
        targetHarian: (j['target_harian'] as int?) ?? 20000,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'email': email,
        'target_harian': targetHarian,
      };
}
