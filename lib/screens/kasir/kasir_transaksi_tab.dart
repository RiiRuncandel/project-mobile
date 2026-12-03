import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/service_model.dart';
import '../../models/transaction_model.dart';
import '../../services/api_service.dart';
import '../../services/app_data_store.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/bouncy_tap.dart';

/// Konstanta kategori layanan (hindari string literal berulang).
class _Kategori {
  static const motorKecil = 'Paket Layanan Motor Kecil';
  static const motorBesar = 'Paket Layanan Motor Besar';
  static const tambahan = 'Paket Layanan Tambahan';
}

/// Warna yang dipakai berulang.
class _C {
  static const teal = Color(0xFF14B8A6);
  static const tealDark = Color(0xFF0F766E);
  static const tealLight = Color(0xFFECFDF5);
  static const border = Color(0xFFE2E8F0);
  static const muted = Color(0xFF64748B);
}

/// Data pelanggan untuk auto-fill.
typedef _Cust = Map<String, String>;

/// Normalisasi plat nomor: huruf besar tanpa spasi (untuk pencocokan).
String _nopolKey(String raw) => raw.trim().toUpperCase().replaceAll(' ', '');

/// Normalisasi nomor HP: hanya digit, awalan 62 diubah menjadi 0.
String _hpKey(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('62')) return '0${digits.substring(2)}';
  return digits;
}

/// Hitung nomor antrean berikutnya untuk HARI INI (reset otomatis ke A-001 setiap hari).
String _buatKodeAntreanHariIni() {
  final now = DateTime.now();
  final todayIso =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  int maxNum = 0;
  for (final t in AppDataStore.transactions.value) {
    final isToday =
        t.waktu.startsWith('Hari Ini') || t.waktu.startsWith(todayIso);
    if (!isToday) continue;

    final digits = t.antrean.replaceAll(RegExp(r'[^0-9]'), '');
    final n = int.tryParse(digits) ?? 0;
    if (n > maxNum) maxNum = n;
  }
  return 'A-${(maxNum + 1).toString().padLeft(3, '0')}';
}

/// Formatter: paksa teks menjadi huruf besar (termasuk saat paste).
class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}

class KasirTransaksiTab extends StatefulWidget {
  final VoidCallback onSuccessOrder;

  const KasirTransaksiTab({super.key, required this.onSuccessOrder});

  @override
  State<KasirTransaksiTab> createState() => _KasirTransaksiTabState();
}

class _KasirTransaksiTabState extends State<KasirTransaksiTab> {
  final _namaCtrl = TextEditingController();
  final _hpCtrl = TextEditingController();
  final _nopolCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();

  Object? _selectedMainId;
  final Set<Object> _selectedAddonIds = {};
  bool _navigating = false;

  // Data pelanggan lama untuk Auto-Fill (Repeat Order)
  List<_Cust> _knownCustomers = [];
  List<_Cust> _matchedCustomers = [];
  bool _isRepeatOrderApplied = false;

  List<ServiceModel> get _activeServices =>
      AppDataStore.services.value.where((s) => s.aktif).toList();

  ServiceModel? get _mainService {
    if (_selectedMainId == null) return null;
    for (final s in _activeServices) {
      if (s.id == _selectedMainId) return s;
    }
    return null;
  }

  List<ServiceModel> get _addons => _activeServices
      .where((s) =>
  s.kategori == _Kategori.tambahan && _selectedAddonIds.contains(s.id))
      .toList();

  int get _totalHarga =>
      (_mainService?.harga ?? 0) + _addons.fold<int>(0, (a, s) => a + s.harga);

  @override
  void initState() {
    super.initState();
    _loadCustomerHistory();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hpCtrl.dispose();
    _nopolCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCustomerHistory() async {
    final Map<String, _Cust> uniqueMap = {};

    for (final trx in AppDataStore.transactions.value) {
      final key = _nopolKey(trx.nopol);
      if (key.isNotEmpty && key != '-') {
        uniqueMap[key] = {
          'id': '',
          'nama': trx.nama,
          'hp': trx.hp == '-' ? '' : trx.hp,
          'nopol': trx.nopol.trim().toUpperCase(),
          'catatan': trx.catatan == '-' ? '' : trx.catatan,
          'jenis_motor': trx.jenisMotor,
        };
      }
    }

    try {
      final apiCustomers = await ApiService.getCustomers();
      for (final c in apiCustomers) {
        final rawNopol =
            c['plat_nomor']?.toString().trim().toUpperCase() ?? '';
        final key = _nopolKey(rawNopol);
        if (key.isNotEmpty && key != '-') {
          final hp = c['no_hp']?.toString() ?? '';
          final catatan = c['catatan']?.toString() ?? '';
          uniqueMap[key] = {
            'id': c['id']?.toString() ?? '',
            'nama': c['nama_customer']?.toString() ?? '',
            'hp': hp == '-' ? '' : hp,
            'nopol': rawNopol,
            'catatan': catatan == '-' ? '' : catatan,
            'jenis_motor': uniqueMap[key]?['jenis_motor'] ?? '',
          };
        }
      }
    } catch (e) {
      // Gagal ambil dari server: tetap pakai riwayat lokal.
      debugPrint('Gagal memuat pelanggan dari server: $e');
    }

    if (!mounted) return;
    setState(() => _knownCustomers = uniqueMap.values.toList());
  }

  int? _findExistingCustomerId(String nopol) {
    final key = _nopolKey(nopol);
    for (final c in _knownCustomers) {
      if (_nopolKey(c['nopol'] ?? '') == key) {
        final id = int.tryParse(c['id'] ?? '');
        if (id != null) return id;
      }
    }
    return null;
  }

  void _onSearchCustomerChanged() {
    final nopolQuery = _nopolKey(_nopolCtrl.text);
    final hpQuery = _hpKey(_hpCtrl.text);

    if (nopolQuery.length < 3 && hpQuery.length < 4) {
      if (_matchedCustomers.isNotEmpty) {
        setState(() => _matchedCustomers = []);
      }
      return;
    }

    final matches = _knownCustomers
        .where((cust) {
      final custNopol = _nopolKey(cust['nopol'] ?? '');
      final custHp = _hpKey(cust['hp'] ?? '');

      final matchNopol =
          nopolQuery.length >= 3 && custNopol.contains(nopolQuery);
      final matchHp = hpQuery.length >= 4 && custHp.contains(hpQuery);
      return matchNopol || matchHp;
    })
        .take(3)
        .toList();

    setState(() => _matchedCustomers = matches);
  }

  void _onCustomerFieldEdited({bool search = false}) {
    if (_isRepeatOrderApplied) {
      setState(() => _isRepeatOrderApplied = false);
    }
    if (search) _onSearchCustomerChanged();
  }

  void _applyCustomerAutoFill(_Cust cust) {
    setState(() {
      _namaCtrl.text = cust['nama'] ?? '';
      _hpCtrl.text = cust['hp'] ?? '';
      _nopolCtrl.text = cust['nopol'] ?? '';
      if ((cust['catatan'] ?? '').isNotEmpty) {
        _catatanCtrl.text = cust['catatan']!;
      }
      _matchedCustomers = [];
      _isRepeatOrderApplied = true;
    });
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Data pelanggan lama "${cust['nama']}" (${cust['nopol']}) berhasil diisi otomatis!'),
        backgroundColor: _C.tealDark,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  void _lanjutKePembayaran() {
    if (_navigating) return;

    if (_namaCtrl.text.trim().isEmpty || _nopolCtrl.text.trim().isEmpty) {
      _showError('Nama Pelanggan dan No Polisi wajib diisi!');
      return;
    }

    final hpDigits = _hpKey(_hpCtrl.text);
    if (hpDigits.isNotEmpty && (hpDigits.length < 9 || hpDigits.length > 14)) {
      _showError('Nomor HP tidak valid (9-14 digit).');
      return;
    }

    final mainService = _mainService;
    if (mainService == null) {
      _showError('Pilih salah satu paket cuci utama terlebih dahulu!');
      return;
    }

    FocusScope.of(context).unfocus();

    final jenisMotor = mainService.kategori == _Kategori.motorBesar
        ? 'Motor Besar'
        : 'Motor Kecil';
    final selectedServices = <ServiceModel>[mainService, ..._addons];
    final gabungLayanan = selectedServices.map((e) => e.nama).join(' + ');
    final totalHarga = selectedServices.fold<int>(0, (sum, s) => sum + s.harga);
    final nopol = _nopolCtrl.text.trim().toUpperCase();

    _navigating = true;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _HalamanPembayaranPage(
          nama: _namaCtrl.text.trim(),
          hp: hpDigits.isEmpty ? '-' : _hpCtrl.text.trim(),
          nopol: nopol,
          jenisMotor: jenisMotor,
          layanan: gabungLayanan,
          selectedServices: selectedServices,
          totalHarga: totalHarga,
          catatan:
          _catatanCtrl.text.trim().isEmpty ? '-' : _catatanCtrl.text.trim(),
          existingCustomerId: _findExistingCustomerId(nopol),
          onConfirmed: () {
            if (!mounted) return;
            _namaCtrl.clear();
            _hpCtrl.clear();
            _nopolCtrl.clear();
            _catatanCtrl.clear();
            setState(() {
              _selectedMainId = null;
              _selectedAddonIds.clear();
              _matchedCustomers = [];
              _isRepeatOrderApplied = false;
            });
            _loadCustomerHistory();
            widget.onSuccessOrder();
          },
        ),
      ),
    ).whenComplete(() => _navigating = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ValueListenableBuilder<List<ServiceModel>>(
        valueListenable: AppDataStore.services,
        builder: (context, allServices, _) {
          final activeServices = allServices.where((s) => s.aktif).toList()
            ..sort((a, b) => a.harga.compareTo(b.harga));
          List<ServiceModel> byKategori(String k) =>
              activeServices.where((s) => s.kategori == k).toList();

          final motorKecil = byKategori(_Kategori.motorKecil);
          final motorBesar = byKategori(_Kategori.motorBesar);
          final tambahan = byKategori(_Kategori.tambahan);

          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 18),
                _inputField(
                  'No Polisi',
                  'Contoh: B 1234 SXR',
                  _nopolCtrl,
                  isUpperCase: true,
                  onChanged: (_) => _onCustomerFieldEdited(search: true),
                ),
                _inputField(
                  'No HP (WhatsApp)',
                  'Contoh: 089533672037',
                  _hpCtrl,
                  isPhone: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))
                  ],
                  onChanged: (_) => _onCustomerFieldEdited(search: true),
                ),
                if (_matchedCustomers.isNotEmpty) _buildMatchedCustomers(),
                _inputField(
                  'Nama Pelanggan',
                  'Contoh: Eko Dwisaputra',
                  _namaCtrl,
                  onChanged: (_) => _onCustomerFieldEdited(),
                ),
                const SizedBox(height: 10),
                _sectionTitle('Pilih Paket Layanan Motor Kecil'),
                ...motorKecil.map((s) => _serviceTile(s)),
                const SizedBox(height: 14),
                _sectionTitle('Pilih Paket Layanan Motor Besar'),
                ...motorBesar.map((s) => _serviceTile(s)),
                const SizedBox(height: 14),
                _sectionTitle('Pilih Tambahan Layanan (Opsional)'),
                ...tambahan.map((s) => _serviceTile(s, isAddon: true)),
                const SizedBox(height: 10),
                _inputField('Catatan (Opsional)',
                    'Contoh: Hati-hati bagian spion', _catatanCtrl),
                const SizedBox(height: 16),
                BouncyTap(
                  onTap: _lanjutKePembayaran,
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: _C.teal,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: _C.teal.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: ${formatRupiah(_totalHarga)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                        const Row(
                          children: [
                            Text('Lanjut Bayar',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded,
                                color: Colors.white, size: 18),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
  );

  Widget _buildHeader() {
    return Row(
      children: [
        const CircleAvatar(
          backgroundColor: Color(0xFFCCFBF1),
          child: Icon(Icons.two_wheeler_rounded, color: _C.tealDark),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TRANSAKSI BARU',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text('Ketik No Polisi / HP untuk auto-fill pelanggan lama',
                  style: TextStyle(fontSize: 11, color: _C.muted)),
            ],
          ),
        ),
        if (_isRepeatOrderApplied)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF16A34A)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.history_rounded,
                    size: 14, color: Color(0xFF15803D)),
                SizedBox(width: 4),
                Text('Repeat Order',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF15803D))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMatchedCustomers() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.teal, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: _C.tealDark),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Pelanggan Lama Ditemukan (Ketuk untuk Auto-Fill):',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _C.tealDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._matchedCustomers.map((cust) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                onTap: () => _applyCustomerAutoFill(cust),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(0xFFCCFBF1),
                        child: Icon(Icons.person_rounded,
                            size: 16, color: _C.tealDark),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${cust['nama']} • ${cust['nopol']}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            Text(
                              (cust['hp'] ?? '').isEmpty
                                  ? 'No HP tidak tercatat'
                                  : cust['hp']!,
                              style: const TextStyle(
                                  fontSize: 11, color: _C.muted),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Gunakan',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _C.teal),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _inputField(
      String label,
      String hint,
      TextEditingController ctrl, {
        bool isPhone = false,
        bool isUpperCase = false,
        List<TextInputFormatter>? inputFormatters,
        ValueChanged<String>? onChanged,
      }) {
    final formatters = <TextInputFormatter>[
      ...?inputFormatters,
      if (isUpperCase) _UpperCaseFormatter(),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          TextField(
            controller: ctrl,
            keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
            textCapitalization: isPhone
                ? TextCapitalization.none
                : (isUpperCase
                ? TextCapitalization.characters
                : TextCapitalization.words),
            inputFormatters: formatters.isEmpty ? null : formatters,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle:
              const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _C.teal, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tile layanan: radio untuk paket utama, checkbox untuk tambahan.
  Widget _serviceTile(ServiceModel service, {bool isAddon = false}) {
    final isSelected = isAddon
        ? _selectedAddonIds.contains(service.id)
        : _selectedMainId == service.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BouncyTap(
        onTap: () => setState(() {
          if (isAddon) {
            if (!_selectedAddonIds.remove(service.id)) {
              _selectedAddonIds.add(service.id);
            }
          } else {
            _selectedMainId = service.id;
          }
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? _C.tealLight : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? _C.teal : _C.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isAddon ? Icons.add_task_rounded : Icons.two_wheeler_rounded,
                color: _C.tealDark,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.nama,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(formatRupiah(service.harga),
                        style:
                        const TextStyle(fontSize: 12, color: _C.tealDark)),
                  ],
                ),
              ),
              Icon(
                isAddon
                    ? (isSelected
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded)
                    : (isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                color: isSelected ? _C.teal : Colors.grey,
                size: isAddon ? 24 : 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// HALAMAN PEMBAYARAN (TUNAI & QRIS NON-TUNAI LANGSUNG)
// ============================================================================

class _HalamanPembayaranPage extends StatefulWidget {
  final String nama;
  final String hp;
  final String nopol;
  final String jenisMotor;
  final String layanan;
  final List<ServiceModel> selectedServices;
  final int totalHarga;
  final String catatan;
  final int? existingCustomerId;
  final VoidCallback onConfirmed;

  const _HalamanPembayaranPage({
    required this.nama,
    required this.hp,
    required this.nopol,
    required this.jenisMotor,
    required this.layanan,
    required this.selectedServices,
    required this.totalHarga,
    required this.catatan,
    required this.existingCustomerId,
    required this.onConfirmed,
  });

  @override
  State<_HalamanPembayaranPage> createState() => _HalamanPembayaranPageState();
}

class _HalamanPembayaranPageState extends State<_HalamanPembayaranPage> {
  String _metode = 'Tunai';
  bool _isSubmitting = false;
  late final TextEditingController _uangDiterimaCtrl;

  late final String _kodeTrx;
  late final String _antreanCode;

  int? _customerId;
  String? _transaksiId;
  int _detailDone = 0;
  bool _pembayaranDone = false;
  bool _localSynced = false;
  String? _nowStr;

  @override
  void initState() {
    super.initState();
    _uangDiterimaCtrl =
        TextEditingController(text: widget.totalHarga.toString());
    _customerId = widget.existingCustomerId;

    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final ms = now.millisecond.toString().padLeft(3, '0');
    _kodeTrx = 'TRX-${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}$ms';

    _antreanCode = _buatKodeAntreanHariIni();
  }

  @override
  void dispose() {
    _uangDiterimaCtrl.dispose();
    super.dispose();
  }

  int get _uangDiterima =>
      int.tryParse(_uangDiterimaCtrl.text.replaceAll('.', '')) ?? 0;
  int get _kembalian => _uangDiterima - widget.totalHarga;

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _prosesPembayaran() async {
    if (_isSubmitting) return;

    if (_metode == 'Tunai' && _uangDiterima < widget.totalHarga) {
      _showError('Nominal uang tunai kurang dari total pembayaran!');
      return;
    }

    await _simpanTransaksiKeServer();
  }

  int _parseId(dynamic raw, String label) {
    final id = int.tryParse(raw?.toString() ?? '');
    if (id == null) {
      throw Exception('ID $label tidak valid dari server (diterima: "$raw").');
    }
    return id;
  }

  Future<void> _simpanTransaksiKeServer() async {
    // Jangan diam-diam mencatat sebagai user lain jika sesi kasir hilang.
    final userId =
    int.tryParse(AppDataStore.currentUser?['id']?.toString() ?? '');
    if (userId == null) {
      _showError('Sesi kasir tidak ditemukan. Silakan login ulang.');
      return;
    }

    setState(() => _isSubmitting = true);

    _nowStr ??= DateTime.now()
        .toIso8601String()
        .substring(0, 19)
        .replaceFirst('T', ' ');
    final nowStr = _nowStr!;
    final kasirNama = AppDataStore.currentUser?['nama_user']?.toString() ??
        AppDataStore.namaKasirAktif;
    final jumlahBayar = _metode == 'Tunai' ? _uangDiterima : widget.totalHarga;
    final kembalianFinal = _metode == 'Tunai' ? _kembalian : 0;

    try {
      // 1. Customer
      if (_customerId == null) {
        final custRes = await ApiService.createCustomer({
          'nama_customer': widget.nama,
          'no_hp': widget.hp,
          'plat_nomor': widget.nopol,
          'catatan': widget.catatan,
        });
        _customerId = _parseId(custRes['id'], 'customer');
      }

      // 2. Transaksi
      if (_transaksiId == null) {
        final trxRes = await ApiService.createTransaksi({
          'kode_transaksi': _kodeTrx,
          'nomor_antrean': _antreanCode,
          'customer_id': _customerId,
          'user_id': userId,
          'plat_nomor': widget.nopol,
          'total_harga': widget.totalHarga,
          'status': 'Menunggu',
          'tanggal': nowStr,
        });
        final id = trxRes['id']?.toString();
        if (id == null || id.isEmpty) {
          throw Exception('ID transaksi tidak dikembalikan server.');
        }
        _transaksiId = id;
      }

      // 3. Detail transaksi
      while (_detailDone < widget.selectedServices.length) {
        final srv = widget.selectedServices[_detailDone];
        final layananId = _parseId(srv.id, 'layanan "${srv.nama}"');
        await ApiService.createDetailTransaksi(_transaksiId!, layananId);
        _detailDone++;
      }

      // 4. Pembayaran
      if (!_pembayaranDone) {
        await ApiService.createPembayaran(_transaksiId!, {
          'metode_pembayaran': _metode,
          'jumlah_bayar': jumlahBayar,
          'status_pembayaran': 'Lunas',
          'tanggal_pembayaran': nowStr,
        });
        _pembayaranDone = true;
      }

      // 5. Sinkron ke state lokal
      if (!_localSynced) {
        AppDataStore.tambahTransaksi(
          TransactionModel(
            id: _transaksiId!,
            userId: userId.toString(),
            namaKasir: kasirNama,
            antrean: _antreanCode,
            nama: widget.nama,
            hp: widget.hp,
            nopol: widget.nopol,
            jenisMotor: widget.jenisMotor,
            layanan: widget.layanan,
            harga: widget.totalHarga,
            uangBayar: jumlahBayar,
            kembalian: kembalianFinal,
            metode: _metode,
            status: 'Menunggu',
            waktu: 'Hari Ini - Baru Saja',
            catatan: widget.catatan,
          ),
        );
        _localSynced = true;
      }

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      await _showSuccessPaymentDialog(
        kasirNama: kasirNama,
        antreanCode: _antreanCode,
        kodeTrx: _kodeTrx,
        jumlahBayar: jumlahBayar,
        kembalian: kembalianFinal,
      );

      if (!mounted) return;
      Navigator.pop(context);
      widget.onConfirmed();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError('Gagal menyimpan transaksi ke server: $e');
    }
  }

  /// Dipanggil saat user menekan back ketika transaksi sudah sebagian tersimpan.
  Future<void> _konfirmasiKeluar() async {
    if (_isSubmitting) return;
    final keluar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari pembayaran?'),
        content: const Text(
            'Transaksi sudah tercatat di server, tetapi pembayarannya belum '
                'tersimpan. Jika keluar, data ini perlu dirapikan manual.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tetap di sini'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (keluar == true && mounted) Navigator.pop(context);
  }

  Future<void> _showSuccessPaymentDialog({
    required String kasirNama,
    required String antreanCode,
    required String kodeTrx,
    required int jumlahBayar,
    required int kembalian,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF16A34A),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pembayaran Berhasil!',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Text('Kode: $kodeTrx',
                    style: const TextStyle(fontSize: 12, color: _C.muted)),
                const SizedBox(height: 16),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: _C.tealLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _C.teal),
                  ),
                  child: Column(
                    children: [
                      const Text('NOMOR ANTREAN',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _C.tealDark)),
                      Text(
                        antreanCode,
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: _C.tealDark),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _detailRow('Kasir Bertugas', kasirNama),
                      const SizedBox(height: 6),
                      _detailRow(
                          'Pelanggan', '${widget.nama} (${widget.nopol})'),
                      const SizedBox(height: 6),
                      _detailRow('Metode Bayar', _metode),
                      const SizedBox(height: 6),
                      _detailRow(
                          'Total Tagihan', formatRupiah(widget.totalHarga)),
                      const SizedBox(height: 6),
                      _detailRow('Dibayar', formatRupiah(jumlahBayar)),
                      if (_metode == 'Tunai') ...[
                        const Divider(height: 16),
                        _detailRow('Kembalian', formatRupiah(kembalian),
                            isHighlight: true),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Selesai & Kembali ke Kasir',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: _C.muted)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isHighlight ? 14 : 12,
              fontWeight: FontWeight.bold,
              color: isHighlight
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  bool get _methodLocked => _isSubmitting || _transaksiId != null;

  Widget _metodeTile({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _metode == value;
    return BouncyTap(
      onTap: () {
        if (_methodLocked) return;
        setState(() => _metode = value);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? _C.tealLight : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _C.teal : _C.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: _C.tealDark, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 11, color: _C.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quickAmounts = <int>{
      widget.totalHarga,
      for (final a in [20000, 50000, 100000])
        if (a > widget.totalHarga) a,
    }.toList();

    final blockPop =
        _isSubmitting || (_transaksiId != null && !_pembayaranDone);

    return PopScope(
      canPop: !blockPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _konfirmasiKeluar();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7FA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('PEMBAYARAN',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Tagihan',
                            style: TextStyle(fontSize: 12, color: _C.muted)),
                        const SizedBox(height: 4),
                        Text(
                          formatRupiah(widget.totalHarga),
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                    const Icon(Icons.water_drop_outlined,
                        color: _C.teal, size: 36),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _metodeTile(
                value: 'Tunai',
                icon: Icons.payments_outlined,
                title: 'Cash / Tunai',
                subtitle: 'Hitung kembalian otomatis di meja kasir',
              ),
              const SizedBox(height: 12),
              _metodeTile(
                value: 'QRIS',
                icon: Icons.qr_code_2_rounded,
                title: 'QRIS / Transfer Non-Tunai',
                subtitle: 'Konfirmasi pembayaran non-tunai di kasir',
              ),
              const SizedBox(height: 18),
              if (_metode == 'Tunai')
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Uang Diterima dari Pelanggan',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _uangDiterimaCtrl,
                        enabled: !_isSubmitting,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixText: 'Rp ',
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: quickAmounts.map((amt) {
                          final label = amt == widget.totalHarga
                              ? 'Uang Pas'
                              : formatRupiah(amt);
                          return ActionChip(
                            label: Text(label,
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w600)),
                            backgroundColor: _C.tealLight,
                            onPressed: _isSubmitting
                                ? null
                                : () => setState(() =>
                            _uangDiterimaCtrl.text = amt.toString()),
                          );
                        }).toList(),
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Kembalian:',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(
                            _kembalian < 0
                                ? 'Uang Kurang!'
                                : formatRupiah(_kembalian),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: _kembalian < 0
                                  ? Colors.redAccent
                                  : const Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (_metode == 'QRIS')
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/image/qris.jpeg',
                          width: 220,
                          height: 290,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Nominal Transfer: ${formatRupiah(widget.totalHarga)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tunjukkan QR ke pelanggan, lalu tekan Konfirmasi Pembayaran setelah dana masuk.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 28),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _prosesPembayaran,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                      : Text(
                    _transaksiId != null
                        ? 'Simpan Ulang Transaksi'
                        : 'Konfirmasi Pembayaran',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}