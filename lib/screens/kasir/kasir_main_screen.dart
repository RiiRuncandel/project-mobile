import 'package:flutter/material.dart';
import '../../models/transaction_model.dart';
import '../../services/api_service.dart';
import '../../services/app_data_store.dart';
import '../../widgets/bouncy_tap.dart';
import 'kasir_home_tab.dart';
import 'kasir_transaksi_tab.dart';
import 'kasir_riwayat_tab.dart';
import 'kasir_profile_tab.dart';

class KasirMainScreen extends StatefulWidget {
  const KasirMainScreen({super.key});

  @override
  State<KasirMainScreen> createState() => _KasirMainScreenState();
}

class _KasirMainScreenState extends State<KasirMainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    AppDataStore.fetchTransactionsFromApi();
  }

  void _onTabChanged(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      KasirHomeTab(onNavigateTab: _onTabChanged),
      KasirTransaksiTab(onSuccessOrder: () => _onTabChanged(2)),
      const KasirRiwayatTab(),
      const KasirProfileTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.02, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_currentIndex),
          child: pages[_currentIndex],
        ),
      ),
      bottomNavigationBar: _buildAnimatedBottomNav(),
    );
  }

  Widget _buildAnimatedBottomNav() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Beranda'},
      {'icon': Icons.add_shopping_cart_rounded, 'label': 'Transaksi Baru'},
      {'icon': Icons.history_rounded, 'label': 'Riwayat'},
      {'icon': Icons.person_rounded, 'label': 'Profile'},
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D2847).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(items.length, (index) {
            final isSelected = _currentIndex == index;
            return GestureDetector(
              onTap: () => _onTabChanged(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutQuint,
                padding: EdgeInsets.symmetric(
                  horizontal: isSelected ? 14 : 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF14B8A6).withValues(alpha: 0.14)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.15 : 1.0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        items[index]['icon'] as IconData,
                        size: 23,
                        color: isSelected
                            ? const Color(0xFF0F766E)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      child: isSelected
                          ? Padding(
                        padding: const EdgeInsets.only(left: 7),
                        child: Text(
                          items[index]['label'] as String,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

Future<void> _syncStatusToApi(TransactionModel item, String statusBaru) async {
  if (item.id != null && item.id!.isNotEmpty) {
    try {
      await ApiService.patchTransaksi(item.id!, {'status': statusBaru});
    } catch (e) {
      debugPrint('Gagal sinkronisasi PATCH /transaksi/${item.id}: $e');
    }
  }
}

void showUbahStatusSheet(BuildContext context, int index, TransactionModel item) {
  // Kunci permanen jika transaksi sudah Selesai atau Dibatalkan
  if (item.status == 'Selesai' || item.status == 'Dibatalkan') {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Transaksi ${item.antrean} sudah ${item.status} dan terkunci permanen!'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(milliseconds: 1500),
        ),
      );
    return;
  }

  final statuses = [
    {
      'label': 'Menunggu',
      'desc': 'Motor dalam antrean cuci',
      'color': const Color(0xFFD97706),
      'bg': const Color(0xFFFEF3C7),
      'icon': Icons.schedule_rounded,
    },
    {
      'label': 'Proses',
      'desc': 'Motor sedang dicuci / dikeringkan',
      'color': const Color(0xFF0284C7),
      'bg': const Color(0xFFE0F2FE),
      'icon': Icons.autorenew_rounded,
    },
    {
      'label': 'Selesai',
      'desc': 'Motor bersih & siap diserahkan (Kunci Permanen)',
      'color': const Color(0xFF15803D),
      'bg': const Color(0xFFDCFCE7),
      'icon': Icons.check_circle_rounded,
    },
    {
      'label': 'Dibatalkan',
      'desc': 'Pesanan dibatalkan / void transaksi',
      'color': const Color(0xFFDC2626),
      'bg': const Color(0xFFFEE2E2),
      'icon': Icons.cancel_rounded,
    },
  ];

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Ubah Status Pesanan (${item.antrean})',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          Text(
            '${item.nama} • ${item.nopol}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          ...statuses.map((s) {
            final label = s['label'] as String;
            final isCurrent = item.status == label;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BouncyTap(
                onTap: () async {
                  Navigator.pop(context);
                  if (label == 'Dibatalkan') {
                    _showAlasanBatalDialog(context, index, item);
                  } else {
                    AppDataStore.ubahStatusTransaksi(index, label);
                    await _syncStatusToApi(item, label);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Status ${item.antrean} diubah menjadi $label'),
                        backgroundColor: const Color(0xFF14B8A6),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCurrent ? (s['bg'] as Color).withValues(alpha: 0.6) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isCurrent ? (s['color'] as Color) : const Color(0xFFE2E8F0),
                      width: isCurrent ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(s['icon'] as IconData, color: s['color'] as Color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(fontWeight: FontWeight.bold, color: s['color'] as Color),
                            ),
                            Text(
                              s['desc'] as String,
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      if (isCurrent) Icon(Icons.radio_button_checked, color: s['color'] as Color, size: 20),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    ),
  );
}

void _showAlasanBatalDialog(BuildContext context, int index, TransactionModel item) {
  final alasanCtrl = TextEditingController();
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Batalkan Pesanan ${item.antrean}?'),
      content: TextField(
        controller: alasanCtrl,
        decoration: const InputDecoration(
          labelText: 'Alasan Pembatalan',
          hintText: 'Misal: Pelanggan batal / Salah input paket',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ElevatedButton(
          onPressed: () async {
            final alasan = alasanCtrl.text.trim().isEmpty ? 'Dibatalkan kasir' : alasanCtrl.text.trim();
            AppDataStore.ubahStatusTransaksi(index, 'Dibatalkan', alasanBatal: alasan);
            await _syncStatusToApi(item, 'Dibatalkan');
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Transaksi ${item.antrean} dibatalkan'),
                backgroundColor: Colors.redAccent,
              ),
            );
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
          child: const Text('Konfirmasi Batal'),
        ),
      ],
    ),
  );
}