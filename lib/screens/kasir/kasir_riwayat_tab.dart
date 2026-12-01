import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/transaction_model.dart';
import '../../services/api_service.dart';
import '../../services/app_data_store.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/bouncy_tap.dart';
import 'kasir_main_screen.dart';

class KasirRiwayatTab extends StatefulWidget {
  const KasirRiwayatTab({super.key});

  @override
  State<KasirRiwayatTab> createState() => _KasirRiwayatTabState();
}

class _KasirRiwayatTabState extends State<KasirRiwayatTab> {
  String _selectedFilter = 'Semua';
  String _searchQuery = '';
  bool _isRefreshing = false;

  Future<void> _refreshRiwayat() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await AppDataStore.fetchTransactionsFromApi();
    } catch (e) {
      debugPrint('Gagal sinkronisasi riwayat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menyinkronkan riwayat. Periksa koneksi internet.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['Semua', 'Menunggu', 'Proses', 'Selesai', 'Dibatalkan'];

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Riwayat Transaksi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: _isRefreshing ? null : _refreshRiwayat,
                  icon: const Icon(Icons.refresh_rounded, color: Color(0xFF0F766E)),
                  tooltip: 'Sinkronkan Riwayat',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Cari nama pelanggan, plat nomor, atau kasir...',
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final f = filters[idx];
                final isSelected = _selectedFilter == f;
                return BouncyTap(
                  onTap: () => setState(() => _selectedFilter = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF0D2847) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isSelected ? const Color(0xFF0D2847) : const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      f,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : const Color(0xFF475569),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isRefreshing)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: LinearProgressIndicator(color: Color(0xFF14B8A6), minHeight: 3),
            ),
          const SizedBox(height: 14),
          Expanded(
            child: ValueListenableBuilder<List<TransactionModel>>(
              valueListenable: AppDataStore.transactions,
              builder: (context, list, _) {
                final filtered = <MapEntry<int, TransactionModel>>[];
                for (int i = 0; i < list.length; i++) {
                  final item = list[i];
                  final matchStatus = _selectedFilter == 'Semua' || item.status == _selectedFilter;
                  final matchSearch = _searchQuery.isEmpty ||
                      item.nama.toLowerCase().contains(_searchQuery) ||
                      item.nopol.toLowerCase().contains(_searchQuery) ||
                      item.namaKasir.toLowerCase().contains(_searchQuery);
                  if (matchStatus && matchSearch) {
                    filtered.add(MapEntry(i, item));
                  }
                }

                return RefreshIndicator(
                  color: const Color(0xFF14B8A6),
                  onRefresh: _refreshRiwayat,
                  child: filtered.isEmpty
                      ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 120),
                      Center(
                        child: Text(
                          'Tidak ada transaksi ditemukan\n(Tarik ke bawah untuk memuat ulang)',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  )
                      : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      return _buildHistoryCard(context, filtered[idx].key, filtered[idx].value);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showLockedInfo(BuildContext context, TransactionModel item, bool isStatusFinal) {
    final msg = isStatusFinal
        ? 'Transaksi berstatus "${item.status}" sudah final dan tidak dapat diubah.'
        : 'Terkunci! Transaksi ini dibuat oleh ${item.namaKasir}.';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.orange.shade800),
      );
  }

  Widget _buildHistoryCard(BuildContext context, int originalIndex, TransactionModel item) {
    final isStatusFinal = item.status == 'Selesai' || item.status == 'Dibatalkan';
    final isOwnerOrCreator = AppDataStore.canEditTransaction(item);
    final isLocked = isStatusFinal || !isOwnerOrCreator;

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

    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(item.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
          const SizedBox(width: 4),
          Icon(
            isLocked ? Icons.lock_outline_rounded : Icons.swap_horiz_rounded,
            size: 14,
            color: statusColor,
          ),
        ],
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailTransaksiPage(
              originalIndex: originalIndex,
              transactionId: item.id,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${item.antrean} • ${item.nopol}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F766E)),
                ),
                isLocked
                    ? GestureDetector(
                  onTap: () => _showLockedInfo(context, item, isStatusFinal),
                  child: statusBadge,
                )
                    : BouncyTap(
                  onTap: () => showUbahStatusSheet(context, originalIndex, item),
                  child: statusBadge,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(item.nama, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${item.layanan} • ${formatRupiah(item.harga)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.badge_outlined, size: 13, color: Color(0xFF0F766E)),
                const SizedBox(width: 4),
                Text(
                  'Kasir: ${item.namaKasir}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                ),
              ],
            ),
            if (item.status == 'Dibatalkan' && item.alasanBatal.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Alasan: ${item.alasanBatal}',
                    style: const TextStyle(fontSize: 11, color: Colors.redAccent)),
              ),
            const Divider(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.visibility_outlined, size: 16, color: Color(0xFF0F766E)),
                    SizedBox(width: 6),
                    Text(
                      'LIHAT DETAIL & KIRIM WA',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F766E)),
                    ),
                  ],
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF94A3B8)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DetailTransaksiPage extends StatefulWidget {
  /// Index awal di list (dipertahankan agar kompatibel dengan pemanggil lama).
  final int originalIndex;

  /// ID transaksi. Jika tersedia, dipakai untuk mencari data sehingga tetap
  /// akurat meskipun urutan list berubah setelah refresh dari API.
  final String? transactionId;

  const DetailTransaksiPage({
    super.key,
    required this.originalIndex,
    this.transactionId,
  });

  @override
  State<DetailTransaksiPage> createState() => _DetailTransaksiPageState();
}

class _DetailTransaksiPageState extends State<DetailTransaksiPage> {
  bool _isLoadingDetail = false;
  List<Map<String, dynamic>> _detailItems = [];
  String? _apiMetodeBayar;
  int? _apiJumlahBayar;

  /// ID transaksi yang dikunci saat halaman dibuka.
  String? _transactionId;

  @override
  void initState() {
    super.initState();
    final list = AppDataStore.transactions.value;
    _transactionId = widget.transactionId;
    if ((_transactionId == null || _transactionId!.isEmpty) &&
        widget.originalIndex >= 0 &&
        widget.originalIndex < list.length) {
      _transactionId = list[widget.originalIndex].id;
    }
    _fetchRelationalDetail();
  }

  /// Mengembalikan index transaksi pada list saat ini, atau -1 jika tidak ada.
  int _resolveIndex(List<TransactionModel> list) {
    final id = _transactionId;
    if (id != null && id.isNotEmpty) {
      return list.indexWhere((t) => t.id == id);
    }
    if (widget.originalIndex >= 0 && widget.originalIndex < list.length) {
      return widget.originalIndex;
    }
    return -1;
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    final parsed = double.tryParse(value.toString());
    return parsed?.toInt();
  }

  Future<void> _fetchRelationalDetail() async {
    final trxId = _transactionId;
    if (trxId == null || trxId.isEmpty) return;

    if (mounted) setState(() => _isLoadingDetail = true);
    try {
      final details = await ApiService.getDetailTransaksiById(trxId);
      final payments = await ApiService.getPembayaranByTransaksiId(trxId);

      if (!mounted) return;
      setState(() {
        _detailItems = List<Map<String, dynamic>>.from(
          details.map((e) => Map<String, dynamic>.from(e as Map)),
        );
        if (payments.isNotEmpty) {
          final first = payments.first;
          _apiMetodeBayar = first['metode_pembayaran']?.toString();
          _apiJumlahBayar = _parseInt(first['jumlah_bayar']);
        }
        _isLoadingDetail = false;
      });
    } catch (e) {
      debugPrint('Gagal memuat detail transaksi: $e');
      if (!mounted) return;
      setState(() => _isLoadingDetail = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat rincian layanan & pembayaran dari server.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _onPullToRefresh() async {
    try {
      await AppDataStore.fetchTransactionsFromApi();
    } catch (e) {
      debugPrint('Gagal refresh transaksi: $e');
    }
    await _fetchRelationalDetail();
  }

  String _normalizePhone(String raw) {
    String phone = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.startsWith('620')) {
      phone = '62${phone.substring(3)}';
    } else if (phone.startsWith('0')) {
      phone = '62${phone.substring(1)}';
    } else if (phone.startsWith('8')) {
      phone = '62$phone';
    }
    return phone;
  }

  Future<void> _kirimWhatsApp(
      BuildContext context,
      TransactionModel item,
      String layananText,
      String metodeText, {
        bool notifSelesai = false,
      }) async {
    final messenger = ScaffoldMessenger.of(context);
    final cleanPhone = _normalizePhone(item.hp);

    if (cleanPhone.length < 9) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Nomor HP pelanggan tidak valid untuk WhatsApp'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final pesan = notifSelesai
        ? 'Halo Kak *${item.nama}* 👋\n\nMotor Anda dengan plat *${item.nopol}* (Antrean *${item.antrean}*) sudah *SELESAI DICUCI* dan bersih mengkilap! ✨\nSilakan dapat diambil di kasir *MotoWash* (Kasir: ${item.namaKasir}). Terima kasih!'
        : '*STRUK DIGITAL MOTOWASH POS* 🏍️💦\n'
        'No Antrean: *${item.antrean}*\n'
        'Kasir Bertugas: *${item.namaKasir}*\n'
        'Pelanggan: ${item.nama} (${item.nopol})\n'
        'Layanan: $layananText\n'
        'Total Bayar: *${formatRupiah(item.harga)}* ($metodeText)\n'
        'Status: *${item.status}*\n\n'
        'Terima kasih telah mencuci di MotoWash!';

    final uri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(pesan)}');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka aplikasi WhatsApp')),
        );
      }
    } catch (e) {
      debugPrint('Gagal membuka WhatsApp: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka aplikasi WhatsApp')),
      );
    }
  }

  Widget _strukRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              val,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotFound() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Transaksi tidak ditemukan.\nKemungkinan data sudah berubah, silakan kembali dan muat ulang riwayat.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Detail Transaksi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: ValueListenableBuilder<List<TransactionModel>>(
        valueListenable: AppDataStore.transactions,
        builder: (context, list, _) {
          final index = _resolveIndex(list);
          if (index < 0) return _buildNotFound();

          final currentItem = list[index];
          final isStatusFinal = currentItem.status == 'Selesai' || currentItem.status == 'Dibatalkan';
          final isOwnerOrCreator = AppDataStore.canEditTransaction(currentItem);
          final isLocked = isStatusFinal || !isOwnerOrCreator;

          final namaLayananList = _detailItems
              .map((d) => d['layanan'] is Map ? (d['layanan'] as Map)['nama_layanan']?.toString() : null)
              .whereType<String>()
              .toList();
          final layananTampil = namaLayananList.isNotEmpty ? namaLayananList.join(' + ') : currentItem.layanan;
          final metodeTampil = _apiMetodeBayar ?? currentItem.metode;
          final bayarTampil = _apiJumlahBayar ?? currentItem.uangBayar;
          final kembalianTampil =
          bayarTampil >= currentItem.harga ? (bayarTampil - currentItem.harga) : currentItem.kembalian;

          final detailStatusBadge = Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Status: ${currentItem.status}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F766E)),
                ),
                const SizedBox(width: 6),
                Icon(
                  isLocked ? Icons.lock_outline_rounded : Icons.edit_rounded,
                  size: 14,
                  color: const Color(0xFF0F766E),
                ),
              ],
            ),
          );

          return RefreshIndicator(
            color: const Color(0xFF14B8A6),
            onRefresh: _onPullToRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isLoadingDetail)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: LinearProgressIndicator(color: Color(0xFF14B8A6), minHeight: 3),
                    ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      children: [
                        const Icon(Icons.water_drop_outlined, color: Color(0xFF14B8A6), size: 36),
                        const Text('NOMOR ANTREAN', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        Text(
                          currentItem.antrean,
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF0D2847)),
                        ),
                        const SizedBox(height: 8),
                        isLocked
                            ? GestureDetector(
                          onTap: () {
                            final msg = isStatusFinal
                                ? 'Transaksi berstatus "${currentItem.status}" sudah final dan tidak dapat diubah.'
                                : 'Terkunci! Transaksi ini dibuat oleh ${currentItem.namaKasir}.';
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(msg), backgroundColor: Colors.orange.shade800),
                              );
                          },
                          child: detailStatusBadge,
                        )
                            : BouncyTap(
                          onTap: () => showUbahStatusSheet(context, index, currentItem),
                          child: detailStatusBadge,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Rincian Transaksi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 10),
                        _strukRow('Kasir Pembuat', currentItem.namaKasir),
                        _strukRow('Waktu Transaksi', currentItem.waktu),
                        _strukRow('Nama Pelanggan', currentItem.nama),
                        _strukRow('No HP', currentItem.hp),
                        _strukRow('No Polisi', currentItem.nopol),
                        _strukRow('Jenis Motor', currentItem.jenisMotor),
                        _strukRow('Paket Layanan', layananTampil),
                        if (currentItem.catatan.isNotEmpty && currentItem.catatan != '-')
                          _strukRow('Catatan', currentItem.catatan),
                        if (currentItem.status == 'Dibatalkan' && currentItem.alasanBatal.isNotEmpty)
                          _strukRow('Alasan Batal', currentItem.alasanBatal),
                        const Divider(height: 20),
                        _strukRow('Metode Bayar', metodeTampil),
                        _strukRow('Total Tagihan', formatRupiah(currentItem.harga)),
                        if (metodeTampil == 'Tunai') ...[
                          _strukRow('Uang Diterima', formatRupiah(bayarTampil)),
                          _strukRow('Kembalian', formatRupiah(kembalianTampil)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _kirimWhatsApp(context, currentItem, layananTampil, metodeTampil),
                      icon: const Icon(Icons.send_rounded),
                      label: const Text(
                        'Kirim Struk ke WhatsApp Pelanggan',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (currentItem.status == 'Selesai')
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => _kirimWhatsApp(
                          context,
                          currentItem,
                          layananTampil,
                          metodeTampil,
                          notifSelesai: true,
                        ),
                        icon: const Icon(Icons.notifications_active_outlined, color: Color(0xFF0F766E)),
                        label: const Text(
                          'Kirim Info "Motor Siap Diambil"',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F766E)),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF14B8A6), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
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
}