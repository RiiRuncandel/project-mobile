import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/transaction_model.dart';
import '../../services/app_data_store.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/bouncy_tap.dart';
import 'kasir_main_screen.dart';
import 'kasir_riwayat_tab.dart';

class KasirHomeTab extends StatelessWidget {
  final Function(int) onNavigateTab;

  const KasirHomeTab({super.key, required this.onNavigateTab});

  Future<void> _onRefreshHome() async {
    await AppDataStore.fetchServicesFromApi();
    await AppDataStore.fetchTransactionsFromApi();
  }

  @override
  Widget build(BuildContext context) {
    final namaKasir = AppDataStore.currentUser?['nama_user']?.toString() ?? AppDataStore.namaKasirAktif;
    final shiftKasir = AppDataStore.currentUser?['shift']?.toString() ?? AppDataStore.shiftKasir;

    return SafeArea(
      child: ValueListenableBuilder<List<TransactionModel>>(
        valueListenable: AppDataStore.transactions,
        builder: (context, list, _) {
          final countSelesai = list.where((e) => e.status == 'Selesai').length;
          final countMenunggu = list.where((e) => e.status == 'Menunggu').length;
          final countProses = list.where((e) => e.status == 'Proses').length;

          return RefreshIndicator(
            color: const Color(0xFF14B8A6),
            onRefresh: _onRefreshHome,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header dengan Badge Nama Kasir Aktif di Pojok Kanan Atas
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, Selamat Bekerja',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Kasir MotoWash',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      BouncyTap(
                        onTap: () => onNavigateTab(3),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    namaKasir,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF16A34A),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        shiftKasir,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF0F766E),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              ValueListenableBuilder<Uint8List?>(
                                valueListenable: AppDataStore.kasirPhoto,
                                builder: (context, bytes, _) {
                                  return CircleAvatar(
                                    radius: 18,
                                    backgroundColor: const Color(0xFF14B8A6),
                                    backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                                    child: bytes == null
                                        ? const Icon(Icons.person, size: 18, color: Colors.white)
                                        : null,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Kartu Hero Transaksi Baru
                  BouncyTap(
                    onTap: () => onNavigateTab(1),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF14B8A6).withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 42),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Input Cucian Masuk',
                                  style: TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_circle, color: Color(0xFF0F766E), size: 18),
                                      SizedBox(width: 6),
                                      Text(
                                        'Transaksi Baru',
                                        style: TextStyle(
                                          color: Color(0xFF0F766E),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'Status Transaksi Hari Ini',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _statusBox('Selesai', '$countSelesai', Icons.check_circle_rounded, const Color(0xFF16A34A), const Color(0xFFDCFCE7)),
                      const SizedBox(width: 10),
                      _statusBox('Menunggu', '$countMenunggu', Icons.schedule_rounded, const Color(0xFFD97706), const Color(0xFFFEF3C7)),
                      const SizedBox(width: 10),
                      _statusBox('Proses', '$countProses', Icons.autorenew_rounded, const Color(0xFF0284C7), const Color(0xFFE0F2FE)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Transaksi Terbaru',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      GestureDetector(
                        onTap: () => onNavigateTab(2),
                        child: const Text(
                          'Lihat Semua',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(list.length > 3 ? 3 : list.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildRecentTransactionCard(context, index, list[index]),
                    );
                  }),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: const Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Color(0xFF14B8A6),
                          child: Icon(Icons.access_time_filled_rounded, color: Colors.white, size: 18),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Informasi Jam Operasional',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F766E)),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Buka Setiap Hari: 08.00 - 20.00 WIB',
                                style: TextStyle(fontSize: 11, color: Color(0xFF047857)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statusBox(String label, String count, IconData icon, Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(height: 8),
            Text(count, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactionCard(BuildContext context, int index, TransactionModel item) {
    final isLocked = item.status == 'Selesai' || item.status == 'Dibatalkan';
    Color statusColor = const Color(0xFF15803D);
    Color statusBg = const Color(0xFFDCFCE7);
    if (item.status == 'Proses') {
      statusColor = const Color(0xFF0284C7);
      statusBg = const Color(0xFFE0F2FE);
    } else if (item.status == 'Menunggu') {
      statusColor = const Color(0xFFB45309);
      statusBg = const Color(0xFFFEF3C7);
    } else if (item.status == 'Dibatalkan') {
      statusColor = const Color(0xFFDC2626);
      statusBg = const Color(0xFFFEE2E2);
    }

    final badgeContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.status,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
          ),
          const SizedBox(width: 4),
          Icon(
            isLocked ? Icons.lock_outline_rounded : Icons.edit_rounded,
            size: 12,
            color: statusColor,
          ),
        ],
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailTransaksiPage(originalIndex: index)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0D2847),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.antrean,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${item.nama} (${item.nopol})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(
                    '${item.layanan} • ${formatRupiah(item.harga)}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            isLocked
                ? badgeContent
                : BouncyTap(
              onTap: () => showUbahStatusSheet(context, index, item),
              child: badgeContent,
            ),
          ],
        ),
      ),
    );
  }
}