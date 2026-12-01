class ServiceModel {
  final String id;
  final String nama;
  final String kategori;
  final int harga;
  final bool aktif;

  ServiceModel({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.harga,
    required this.aktif,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'].toString(),
      nama: json['nama'] ?? '',
      kategori: json['kategori'] ?? 'Paket Layanan Motor Kecil',
      harga: int.tryParse(json['harga'].toString()) ?? 0,
      aktif: json['aktif'] == true || json['aktif'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'kategori': kategori,
    'harga': harga,
    'aktif': aktif,
  };
}