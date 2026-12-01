import 'package:dio/dio.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;

class ApiService {
  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: 'https://apilearn.kaylabs.id/api/v1/p-fhvenvak/',
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'X-API-KEY': 'apl_6L9QOS8esIKSOOG4CSuMOSzPXOFj6z81',
      },
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  // ================= 1. LOGIN (Query Filter) =================
  static Future<JsonMap?> login(String email, String password) async {
    final res = await dio.get(
      'user',
      queryParameters: {
        'email': email.trim(),
        'password': password,
      },
    );
    final List data = res.data['data'] ?? [];
    if (data.isEmpty) return null;
    return JsonMap.from(data.first);
  }

  // ================= 2. USER / KASIR =================
  static Future<JsonList> getUsers({String? role}) async {
    final res = await dio.get(
      'user',
      queryParameters: role != null ? {'role': role} : null,
    );
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }

  static Future<JsonMap> createUser(JsonMap payload) async {
    final res = await dio.post('user', data: payload);
    return JsonMap.from(res.data['data']);
  }

  static Future<void> patchUser(String id, JsonMap partialData) async {
    await dio.patch('user/$id', data: partialData);
  }

  static Future<void> deleteUser(String id) async {
    await dio.delete('user/$id');
  }

  // ================= 3. KATEGORI & LAYANAN (_expand) =================
  static Future<JsonList> getKategori() async {
    final res = await dio.get('kategori');
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }

  static Future<JsonList> getLayananWithKategori() async {
    final res = await dio.get(
      'layanan',
      queryParameters: {'_expand': 'kategori'},
    );
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }

  static Future<JsonMap> createLayanan(JsonMap payload) async {
    final res = await dio.post('layanan', data: payload);
    return JsonMap.from(res.data['data']);
  }

  static Future<void> patchLayanan(String id, JsonMap partialData) async {
    await dio.patch('layanan/$id', data: partialData);
  }

  static Future<void> deleteLayanan(String id) async {
    await dio.delete('layanan/$id');
  }

  // ================= 4. CUSTOMER & TRANSAKSI =================
  static Future<JsonList> getCustomers() async {
    final res = await dio.get(
      'customer',
      queryParameters: {
        'sortBy': 'id',
        'order': 'desc',
      },
    );
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }

  static Future<JsonMap> createCustomer(JsonMap payload) async {
    final res = await dio.post('customer', data: payload);
    return JsonMap.from(res.data['data']);
  }

  static Future<JsonList> getTransaksiLengkap() async {
    final res = await dio.get(
      'transaksi',
      queryParameters: {
        '_expand': 'customer,user',
        'sortBy': 'id',
        'order': 'desc',
      },
    );
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }

  static Future<JsonMap> createTransaksi(JsonMap payload) async {
    final res = await dio.post('transaksi', data: payload);
    return JsonMap.from(res.data['data']);
  }

  static Future<void> patchTransaksi(String id, JsonMap partialData) async {
    await dio.patch('transaksi/$id', data: partialData);
  }

  static Future<void> createDetailTransaksi(String transaksiId, int layananId) async {
    await dio.post(
      'transaksi/$transaksiId/detail-transaksi',
      data: {'layanan_id': layananId},
    );
  }

  static Future<JsonList> getDetailTransaksiById(String transaksiId) async {
    final res = await dio.get(
      'transaksi/$transaksiId/detail-transaksi',
      queryParameters: {'_expand': 'layanan'},
    );
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }

  static Future<void> createPembayaran(String transaksiId, JsonMap payload) async {
    await dio.post('transaksi/$transaksiId/pembayaran', data: payload);
  }

  static Future<JsonList> getPembayaranByTransaksiId(String transaksiId) async {
    final res = await dio.get('transaksi/$transaksiId/pembayaran');
    final List data = res.data['data'] ?? [];
    return data.map((e) => JsonMap.from(e)).toList();
  }
}