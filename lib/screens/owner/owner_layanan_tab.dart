import 'package:flutter/material.dart';
import '../../models/service_model.dart';
import '../../services/api_service.dart';
import '../../services/app_data_store.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/bouncy_tap.dart';

class OwnerLayananTab extends StatefulWidget {
  const OwnerLayananTab({super.key});

  @override
  State<OwnerLayananTab> createState() => _OwnerLayananTabState();
}

class _OwnerLayananTabState extends State<OwnerLayananTab> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshLayanan();
  }

  Future<void> _refreshLayanan() async {
    setState(() => _isLoading = true);
    await AppDataStore.fetchServicesFromApi();
    if (mounted) setState(() => _isLoading = false);
  }

  int _kategoriToId(String namaKategori) {
    if (namaKategori.toLowerCase().contains('besar')) return 2;
    if (namaKategori.toLowerCase().contains('tambahan')) return 3;
    return 1;
  }

  Future<void> _openFormLayanan({ServiceModel? existing}) async {
    final result = await Navigator.push<ServiceModel>(
      context,
      MaterialPageRoute(builder: (_) => _FormLayananPage(existingData: existing)),
    );

    if (result == null) return;

    setState(() => _isLoading = true);
    try {
      final payload = <String, dynamic>{
        'nama_layanan': result.nama,
        'harga': result.harga,
        'status': result.aktif ? 'aktif' : 'nonaktif',
        'kategori_id': _kategoriToId(result.kategori),
      };

      if (existing != null) {
        await ApiService.patchLayanan(existing.id, payload);
      } else {
        await ApiService.createLayanan(payload);
      }

      await AppDataStore.fetchServicesFromApi();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(existing != null ? 'Layanan berhasil diperbarui di APILearn' : 'Layanan baru ditambahkan ke APILearn'),
          backgroundColor: const Color(0xFF14B8A6),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan layanan: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _hapusLayanan(ServiceModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Layanan?'),
        content: Text('Yakin ingin menghapus "${item.nama}" dari database APILearn?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await ApiService.deleteLayanan(item.id);
      await AppDataStore.fetchServicesFromApi();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Layanan berhasil dihapus'), backgroundColor: Color(0xFF14B8A6)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus layanan: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(backgroundColor: Color(0xFF14B8A6), child: Icon(Icons.two_wheeler, color: Colors.white)),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kelola Layanan Cuci Motor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('Perubahan otomatis tersinkron ke menu Kasir', style: TextStyle(fontSize: 11, color: Color(0xFF475569))),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _isLoading ? null : _refreshLayanan,
                  icon: const Icon(Icons.refresh_rounded, color: Color(0xFF0F766E)),
                  tooltip: 'Sinkronkan Ulang',
                ),
              ],
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: LinearProgressIndicator(color: Color(0xFF14B8A6), minHeight: 3),
            ),
          Expanded(
            child: ValueListenableBuilder<List<ServiceModel>>(
              valueListenable: AppDataStore.services,
              builder: (context, list, _) {
                return RefreshIndicator(
                  color: const Color(0xFF14B8A6),
                  onRefresh: _refreshLayanan,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = list[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.two_wheeler, color: Color(0xFF0F766E), size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text(item.kategori, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                  const SizedBox(height: 4),
                                  Text(
                                    formatRupiah(item.harga),
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF0F766E)),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: () => _openFormLayanan(existing: item),
                                      child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.edit_rounded, size: 18)),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () => _hapusLayanan(item),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(Icons.delete_rounded, size: 18, color: Colors.redAccent),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: item.aktif ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.aktif ? 'Aktif' : 'Non Aktif',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: item.aktif ? const Color(0xFF15803D) : const Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: BouncyTap(
              onTap: () => _openFormLayanan(),
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFF14B8A6), borderRadius: BorderRadius.circular(14)),
                child: const Text('+ Tambah Layanan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormLayananPage extends StatefulWidget {
  final ServiceModel? existingData;

  const _FormLayananPage({this.existingData});

  @override
  State<_FormLayananPage> createState() => _FormLayananPageState();
}

class _FormLayananPageState extends State<_FormLayananPage> {
  final _namaCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  String _selectedKategori = 'Paket Layanan Motor Kecil';
  bool _isAktif = true;

  final List<String> _kategoriOptions = [
    'Paket Layanan Motor Kecil',
    'Paket Layanan Motor Besar',
    'Paket Layanan Tambahan',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      _namaCtrl.text = widget.existingData!.nama;
      _hargaCtrl.text = widget.existingData!.harga.toString();
      if (_kategoriOptions.contains(widget.existingData!.kategori)) {
        _selectedKategori = widget.existingData!.kategori;
      }
      _isAktif = widget.existingData!.aktif;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingData != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(isEdit ? 'Edit Layanan' : 'Tambah Layanan', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nama Layanan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _namaCtrl,
              decoration: InputDecoration(
                hintText: 'Contoh: Cuci Salju Premium',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Harga (Angka saja)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _hargaCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: 'Rp ',
                hintText: '25000',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Kategori Layanan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedKategori,
                  isExpanded: true,
                  items: _kategoriOptions
                      .map((k) => DropdownMenuItem(value: k, child: Text(k, style: const TextStyle(fontSize: 14))))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedKategori = val!),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Status Layanan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _isAktif = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _isAktif ? const Color(0xFFDCFCE7) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _isAktif ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0)),
                      ),
                      child: Text('Aktif', style: TextStyle(fontWeight: FontWeight.bold, color: _isAktif ? const Color(0xFF15803D) : Colors.grey)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _isAktif = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: !_isAktif ? const Color(0xFFFEF3C7) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: !_isAktif ? const Color(0xFFD97706) : const Color(0xFFE2E8F0)),
                      ),
                      child: Text('Non Aktif', style: TextStyle(fontWeight: FontWeight.bold, color: !_isAktif ? const Color(0xFFB45309) : Colors.grey)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  final hargaInt = int.tryParse(_hargaCtrl.text.replaceAll('.', '')) ?? 0;
                  if (_namaCtrl.text.trim().isEmpty || hargaInt <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Nama layanan dan harga valid wajib diisi!'), backgroundColor: Colors.redAccent),
                    );
                    return;
                  }
                  Navigator.pop(
                    context,
                    ServiceModel(
                      id: widget.existingData?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                      nama: _namaCtrl.text.trim(),
                      kategori: _selectedKategori,
                      harga: hargaInt,
                      aktif: _isAktif,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14B8A6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Layanan', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}