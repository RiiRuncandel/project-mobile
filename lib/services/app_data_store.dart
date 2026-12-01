import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/service_model.dart';
import '../models/transaction_model.dart';
import 'api_service.dart';

typedef ExpenseItem = Map<String, dynamic>;
typedef KasirAccountItem = Map<String, dynamic>;

class AppDataStore {
  static const String _sessionKey = 'motowash_user_session';

  // Foto Profil terpisah per Role & per Akun User
  static final ValueNotifier<Uint8List?> ownerPhoto = ValueNotifier<Uint8List?>(null);
  static final ValueNotifier<Uint8List?> kasirPhoto = ValueNotifier<Uint8List?>(null);

  static String namaKasirAktif = 'Kasir MotoWash';
  static String shiftKasir = 'Shift Pagi';

  static JsonMap? currentUser;

  /// Key unik foto profil per user (berdasarkan ID user atau Email)
  static String _photoKeyForUser(JsonMap user) {
    final id = user['id']?.toString().trim() ?? '';
    final email = user['email']?.toString().trim().toLowerCase() ?? '';
    final identifier = id.isNotEmpty ? id : email;
    return 'motowash_photo_$identifier';
  }

  /// Simpan foto profil milik akun yang sedang login (Owner maupun masing-masing Kasir)
  static Future<void> saveCurrentUserPhoto(Uint8List bytes) async {
    final user = currentUser;
    if (user == null) return;

    final role = (user['role'] ?? 'kasir').toString().toLowerCase();
    if (role == 'owner') {
      ownerPhoto.value = bytes;
    } else {
      kasirPhoto.value = bytes;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_photoKeyForUser(user), base64Encode(bytes));
  }

  /// Muat foto profil milik akun yang sedang login dari penyimpanan lokal
  static Future<void> restoreCurrentUserPhoto() async {
    final user = currentUser;
    if (user == null) {
      ownerPhoto.value = null;
      kasirPhoto.value = null;
      return;
    }

    final role = (user['role'] ?? 'kasir').toString().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final b64 = prefs.getString(_photoKeyForUser(user));

    Uint8List? decoded;
    if (b64 != null && b64.isNotEmpty) {
      try {
        decoded = base64Decode(b64);
      } catch (_) {}
    }

    if (role == 'owner') {
      ownerPhoto.value = decoded;
    } else {
      kasirPhoto.value = decoded;
    }
  }

  /// Cek apakah user yang login berhak mengubah status transaksi (Owner atau pembuat transaksi)
  static bool canEditTransaction(TransactionModel trx) {
    final user = currentUser;
    if (user == null) return false;
    final role = (user['role'] ?? 'kasir').toString().toLowerCase();
    if (role == 'owner') return true;

    final currentId = user['id']?.toString().trim() ?? '';
    if (trx.userId.isNotEmpty && currentId.isNotEmpty) {
      return trx.userId == currentId;
    }
    final currentName = user['nama_user']?.toString().trim().toLowerCase() ?? '';
    return trx.namaKasir.trim().toLowerCase() == currentName;
  }

  /// Simpan data user yang login ke penyimpanan lokal HP/Browser (SharedPreferences)
  static Future<void> saveUserSession(JsonMap user) async {
    currentUser = user;
    final role = (user['role'] ?? 'kasir').toString().toLowerCase();
    if (role == 'kasir') {
      namaKasirAktif = user['nama_user']?.toString() ?? 'Kasir';
      shiftKasir = user['shift']?.toString() ?? 'Shift Pagi';
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(user));
    await restoreCurrentUserPhoto();
  }

  /// Pulihkan sesi user saat aplikasi dibuka kembali
  static Future<JsonMap?> restoreUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final user = JsonMap.from(jsonDecode(raw));
      currentUser = user;
      final role = (user['role'] ?? 'kasir').toString().toLowerCase();
      if (role == 'kasir') {
        namaKasirAktif = user['nama_user']?.toString() ?? 'Kasir';
        shiftKasir = user['shift']?.toString() ?? 'Shift Pagi';
      }
      await restoreCurrentUserPhoto();
      return user;
    } catch (_) {
      return null;
    }
  }

  /// Hapus sesi aktif saat Logout (foto profil masing-masing akun tetap tersimpan di prefs)
  static Future<void> clearUserSession() async {
    currentUser = null;
    ownerPhoto.value = null;
    kasirPhoto.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  static Future<void> fetchServicesFromApi() async {
    try {
      final list = await ApiService.getLayananWithKategori();
      services.value = list.map((item) {
        final kategoriObj = item['kategori'];
        final namaKategori = kategoriObj is Map
            ? (kategoriObj['nama_kategori']?.toString() ?? 'Paket Layanan Motor Kecil')
            : 'Paket Layanan Motor Kecil';
        return ServiceModel(
          id: item['id'].toString(),
          nama: item['nama_layanan']?.toString() ?? '',
          kategori: namaKategori,
          harga: int.tryParse(item['harga'].toString()) ?? 0,
          aktif: item['status']?.toString().toLowerCase() == 'aktif',
        );
      }).toList()
        ..sort((a, b) => a.harga.compareTo(b.harga));
    } catch (e) {
      debugPrint('Gagal sinkronisasi layanan: $e');
    }
  }

  static Future<void> fetchTransactionsFromApi() async {
    try {
      final list = await ApiService.getTransaksiLengkap();
      transactions.value = list.map((item) {
        final custObj = item['customer'];
        final userObj = item['user'];

        final namaCust = custObj is Map
            ? (custObj['nama_customer']?.toString() ?? 'Pelanggan')
            : 'Pelanggan';
        final noHp = custObj is Map ? (custObj['no_hp']?.toString() ?? '-') : '-';
        final catatan = custObj is Map ? (custObj['catatan']?.toString() ?? '-') : '-';

        final uId = item['user_id']?.toString() ?? (userObj is Map ? userObj['id']?.toString() ?? '' : '');
        final kasirName = userObj is Map
            ? (userObj['nama_user']?.toString() ?? 'Kasir MotoWash')
            : 'Kasir MotoWash';

        final harga = int.tryParse(item['total_harga'].toString()) ?? 0;

        return TransactionModel(
          id: item['id'].toString(),
          userId: uId,
          namaKasir: kasirName,
          antrean: item['nomor_antrean']?.toString() ?? 'A-001',
          nama: namaCust,
          hp: noHp,
          nopol: item['plat_nomor']?.toString() ?? '-',
          jenisMotor: harga >= 25000 ? 'Motor Besar' : 'Motor Kecil',
          layanan: item['kode_transaksi']?.toString() ?? 'Paket Cuci Motor',
          harga: harga,
          uangBayar: harga,
          kembalian: 0,
          metode: 'Tunai',
          status: item['status']?.toString() ?? 'Menunggu',
          waktu: item['tanggal']?.toString() ?? 'Hari Ini',
          catatan: catatan,
        );
      }).toList();
    } catch (e) {
      debugPrint('Gagal sinkronisasi transaksi dari API: $e');
    }
  }

  // Master Layanan (Kosong di awal, diisi penuh dari database / API)
  static final ValueNotifier<List<ServiceModel>> services =
  ValueNotifier<List<ServiceModel>>([]);

  // Daftar Transaksi (Kosong di awal, diisi penuh dari database / API)
  static final ValueNotifier<List<TransactionModel>> transactions =
  ValueNotifier<List<TransactionModel>>([]);

  // Daftar Pengeluaran Operasional Harian (Owner)
  static final ValueNotifier<List<ExpenseItem>> expenses =
  ValueNotifier<List<ExpenseItem>>([]);

  // Daftar Akun Kasir (Owner)
  static final ValueNotifier<List<KasirAccountItem>> kasirAccounts =
  ValueNotifier<List<KasirAccountItem>>([
    {'nama': 'Salsabila Putri', 'email': 'kasir@motowash.com', 'shift': 'Shift Pagi', 'aktif': true},
    {'nama': 'Rizky Pratama', 'email': 'rizky@motowash.com', 'shift': 'Shift Siang', 'aktif': true},
  ]);

  static void ubahStatusTransaksi(int index, String statusBaru, {String alasanBatal = ''}) {
    final current = List<TransactionModel>.from(transactions.value);
    current[index] = current[index].copyWith(status: statusBaru, alasanBatal: alasanBatal);
    transactions.value = current;
  }

  static void tambahTransaksi(TransactionModel trx) {
    final current = List<TransactionModel>.from(transactions.value);
    current.insert(0, trx);
    transactions.value = current;
  }
}