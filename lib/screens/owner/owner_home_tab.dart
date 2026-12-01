import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/service_model.dart';
import '../../models/transaction_model.dart';
import '../../services/app_data_store.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/bouncy_tap.dart';

class OwnerHomeTab extends StatelessWidget {
  final Function(int) onNavigateTab;

  const OwnerHomeTab({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<List<TransactionModel>>(
        valueListenable: AppDataStore.transactions,
        builder: (context, trxList, _) {
          final validTrx = trxList.where((t) => t.status != 'Dibatalkan').toList();
          final totalPendapatan = validTrx.fold<int>(0, (sum, item) => sum + item.harga);
          final countSelesai = trxList.where((t) => t.status == 'Selesai').length;
          final countProses = trxList.where((t) => t.status == 'Proses').length;
          final countMenunggu = trxList.where((t) => t.status == 'Menunggu').length;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('Selamat Datang,', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                        SizedBox(height: 2),
                        Text('Owner MotoWash', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                      ],
                    ),
                    BouncyTap(
                      onTap: () => onNavigateTab(3),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF14B8A6), width: 2),
                        ),
                        child: ValueListenableBuilder<Uint8List?>(
                          valueListenable: AppDataStore.ownerPhoto,
                          builder: (context, bytes, _) {
                            return CircleAvatar(
                              radius: 22,
                              backgroundColor: const Color(0xFF0D2847),
                              backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                              child: bytes == null ? const Icon(Icons.person, color: Colors.white) : null,
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0D2847), Color(0xFF163E6C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Pendapatan Hari Ini', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 8),
                      Text(
                        formatRupiah(totalPendapatan),
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text('Otomatis diperbarui dari transaksi kasir', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 45,
                        width: double.infinity,
                        child: CustomPaint(painter: _MiniWaveChartPainter()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _buildStatBox(
                        icon: Icons.receipt_long_rounded,
                        iconBg: const Color(0xFFE0F2FE),
                        iconColor: const Color(0xFF0284C7),
                        title: 'Total Transaksi',
                        value: '${validTrx.length}',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ValueListenableBuilder<List<ServiceModel>>(
                        valueListenable: AppDataStore.services,
                        builder: (context, srvList, _) {
                          final activeCount = srvList.where((s) => s.aktif).length;
                          return _buildStatBox(
                            icon: Icons.two_wheeler_rounded,
                            iconBg: const Color(0xFFCCFBF1),
                            iconColor: const Color(0xFF0D9488),
                            title: 'Layanan Aktif',
                            value: '$activeCount',
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                const Text('Aktivitas Hari Ini', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildActivityItem('Selesai', '$countSelesai', Icons.check_circle, const Color(0xFF16A34A)),
                      Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                      _buildActivityItem('Proses', '$countProses', Icons.autorenew, const Color(0xFF0284C7)),
                      Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                      _buildActivityItem('Menunggu', '$countMenunggu', Icons.schedule, const Color(0xFFD97706)),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                const Text('Menu Owner', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                _buildMenuCard(
                  title: 'Laporan Keuangan & Pengeluaran',
                  subtitle: 'Catat pengeluaran operasional & lihat laba bersih',
                  icon: Icons.analytics_rounded,
                  onTap: () => onNavigateTab(1),
                ),
                const SizedBox(height: 10),
                _buildMenuCard(
                  title: 'Kelola Paket Layanan',
                  subtitle: 'Atur paket harga & status layanan cuci',
                  icon: Icons.tune_rounded,
                  onTap: () => onNavigateTab(2),
                ),
                const SizedBox(height: 10),
                _buildMenuCard(
                  title: 'Kelola Akun Kasir',
                  subtitle: 'Tambah atau atur shift petugas kasir',
                  icon: Icons.people_alt_rounded,
                  onTap: () => onNavigateTab(3),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatBox({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildActivityItem(String label, String count, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ],
        ),
        const SizedBox(height: 6),
        Text(count, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF14B8A6).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFF0F766E), size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

class _MiniWaveChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2DD4BF)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height * 0.75);
    path.quadraticBezierTo(size.width * 0.2, size.height * 0.3, size.width * 0.38, size.height * 0.6);
    path.quadraticBezierTo(size.width * 0.58, size.height * 0.9, size.width * 0.75, size.height * 0.35);
    path.quadraticBezierTo(size.width * 0.88, size.height * 0.1, size.width, size.height * 0.2);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}