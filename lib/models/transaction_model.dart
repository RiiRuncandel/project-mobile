class TransactionModel {
  final String? id;
  final String userId;
  final String namaKasir;
  final String antrean;
  final String nama;
  final String hp;
  final String nopol;
  final String jenisMotor;
  final String layanan;
  final int harga;
  final int uangBayar;
  final int kembalian;
  final String metode;
  final String status; // 'Menunggu', 'Proses', 'Selesai', 'Dibatalkan'
  final String waktu;
  final String catatan;
  final String alasanBatal;

  TransactionModel({
    this.id,
    this.userId = '',
    this.namaKasir = 'Kasir MotoWash',
    required this.antrean,
    required this.nama,
    required this.hp,
    required this.nopol,
    required this.jenisMotor,
    required this.layanan,
    required this.harga,
    required this.uangBayar,
    required this.kembalian,
    required this.metode,
    required this.status,
    required this.waktu,
    this.catatan = '-',
    this.alasanBatal = '',
  });

  TransactionModel copyWith({
    String? id,
    String? userId,
    String? namaKasir,
    String? status,
    String? alasanBatal,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      namaKasir: namaKasir ?? this.namaKasir,
      antrean: antrean,
      nama: nama,
      hp: hp,
      nopol: nopol,
      jenisMotor: jenisMotor,
      layanan: layanan,
      harga: harga,
      uangBayar: uangBayar,
      kembalian: kembalian,
      metode: metode,
      status: status ?? this.status,
      waktu: waktu,
      catatan: catatan,
      alasanBatal: alasanBatal ?? this.alasanBatal,
    );
  }
}