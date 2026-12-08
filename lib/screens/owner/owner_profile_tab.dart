import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/api_service.dart';
import '../../services/app_data_store.dart';
import '../../widgets/bouncy_tap.dart';

class OwnerProfileTab extends StatefulWidget {
  const OwnerProfileTab({super.key});

  @override
  State<OwnerProfileTab> createState() => _OwnerProfileTabState();
}

class _OwnerProfileTabState extends State<OwnerProfileTab> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pilihFoto(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 400,
      imageQuality: 75,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      await AppDataStore.saveCurrentUserPhoto(bytes);
    }
  }

  void _showSumberFotoSheet() {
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
          children: [
            const Text('Ganti Foto Profil Owner', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: BouncyTap(
                    onTap: () {
                      Navigator.pop(context);
                      _pilihFoto(ImageSource.gallery);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(14)),
                      child: const Column(
                        children: [
                          Icon(Icons.photo_library_rounded, color: Color(0xFF0F766E)),
                          SizedBox(height: 6),
                          Text('Galeri', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F766E))),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: BouncyTap(
                    onTap: () {
                      Navigator.pop(context);
                      _pilihFoto(ImageSource.camera);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(14)),
                      child: const Column(
                        children: [
                          Icon(Icons.camera_alt_rounded, color: Color(0xFF0284C7)),
                          SizedBox(height: 6),
                          Text('Kamera', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0284C7))),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final namaOwner = AppDataStore.currentUser?['nama_user']?.toString() ?? 'Owner MotoWash';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  BouncyTap(
                    onTap: _showSumberFotoSheet,
                    child: ValueListenableBuilder<Uint8List?>(
                      valueListenable: AppDataStore.ownerPhoto,
                      builder: (context, bytes, _) {
                        return CircleAvatar(
                          radius: 34,
                          backgroundColor: const Color(0xFF0D2847),
                          backgroundImage: bytes != null ? MemoryImage(bytes) : null,
                          child: bytes == null ? const Icon(Icons.person, size: 36, color: Colors.white) : null,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(namaOwner, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFF14B8A6), borderRadius: BorderRadius.circular(8)),
                          child: const Text('Owner', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _showSumberFotoSheet,
                          child: const Text('Ubah foto profil', style: TextStyle(fontSize: 12, color: Color(0xFF0F766E), fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _profileOption(
              icon: Icons.people_alt_outlined,
              title: 'Kelola Akun Kasir',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _KelolaKasirPage())),
            ),
            const SizedBox(height: 12),
            _profileOption(
              icon: Icons.badge_outlined,
              title: 'Informasi Pribadi',
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const _InformasiPribadiPage()));
                if (mounted) setState(() {});
              },
            ),
            const SizedBox(height: 12),
            _profileOption(
              icon: Icons.lock_outline_rounded,
              title: 'Ubah Password',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _UbahPasswordPage())),
            ),
            const SizedBox(height: 32),

            BouncyTap(
              onTap: () async {
                await AppDataStore.clearUserSession();
                if (!context.mounted) return;
                Navigator.pushReplacementNamed(context, '/login');
              },
              child: Container(
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                ),
                child: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileOption({required IconData icon, required String title, required VoidCallback onTap}) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF0F766E)),
            const SizedBox(width: 14),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

class _KelolaKasirPage extends StatefulWidget {
  const _KelolaKasirPage();

  @override
  State<_KelolaKasirPage> createState() => _KelolaKasirPageState();
}

class _KelolaKasirPageState extends State<_KelolaKasirPage> {
  bool _isLoading = true;
  JsonList _kasirList = [];

  @override
  void initState() {
    super.initState();
    _loadKasir();
  }

  Future<void> _loadKasir() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService.getUsers(role: 'kasir');
      if (!mounted) return;
      setState(() {
        _kasirList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat akun kasir: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _formKasirDialog({JsonMap? existingKasir}) {
    final isEdit = existingKasir != null;
    final namaCtrl = TextEditingController(text: existingKasir?['nama_user']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existingKasir?['email']?.toString() ?? '');
    final passCtrl = TextEditingController(text: isEdit ? '' : 'motowash26k');
    String selectedShift = existingKasir?['shift']?.toString() ?? 'Shift Pagi';
    if (!['Shift Pagi', 'Shift Siang', 'Full Shift'].contains(selectedShift)) {
      selectedShift = 'Shift Pagi';
    }
    bool isAktif = (existingKasir?['status'] ?? 'aktif').toString().toLowerCase() == 'aktif';
    bool obscurePass = true;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: !isSaving,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            isEdit ? 'Edit Akun Kasir' : 'Tambah Akun Kasir',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: namaCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap Kasir',
                    prefixIcon: Icon(Icons.person_outline, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Login',
                    prefixIcon: Icon(Icons.email_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: obscurePass,
                  decoration: InputDecoration(
                    labelText: isEdit ? 'Password Baru (Opsional)' : 'Password Login',
                    hintText: isEdit ? 'Kosongkan jika tidak diubah' : 'Minimal 6 karakter',
                    prefixIcon: const Icon(Icons.lock_outline, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(obscurePass ? Icons.visibility_off : Icons.visibility, size: 18),
                      onPressed: () => setStateDialog(() => obscurePass = !obscurePass),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedShift,
                  decoration: const InputDecoration(
                    labelText: 'Shift Kerja',
                    prefixIcon: Icon(Icons.schedule_rounded, size: 20),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Shift Pagi', child: Text('Shift Pagi')),
                    DropdownMenuItem(value: 'Shift Siang', child: Text('Shift Siang')),
                    DropdownMenuItem(value: 'Full Shift', child: Text('Full Shift')),
                  ],
                  onChanged: (val) {
                    if (val != null) setStateDialog(() => selectedShift = val);
                  },
                ),
                if (isEdit) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Status Akun Aktif', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(isAktif ? 'Kasir dapat login ke sistem' : 'Akses login diblokir', style: const TextStyle(fontSize: 11)),
                    value: isAktif,
                    activeThumbColor: const Color(0xFF14B8A6),
                    onChanged: (val) => setStateDialog(() => isAktif = val),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                final nama = namaCtrl.text.trim();
                final email = emailCtrl.text.trim().toLowerCase();
                final pass = passCtrl.text.trim();

                if (nama.isEmpty || email.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nama dan Email wajib diisi!'), backgroundColor: Colors.redAccent),
                  );
                  return;
                }
                if (!isEdit && pass.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password minimal 6 karakter!'), backgroundColor: Colors.redAccent),
                  );
                  return;
                }
                if (isEdit && pass.isNotEmpty && pass.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password baru minimal 6 karakter!'), backgroundColor: Colors.redAccent),
                  );
                  return;
                }

                setStateDialog(() => isSaving = true);
                try {
                  if (isEdit) {
                    final id = existingKasir['id'].toString();
                    final payload = <String, dynamic>{
                      'nama_user': nama,
                      'email': email,
                      'shift': selectedShift,
                      'status': isAktif ? 'aktif' : 'nonaktif',
                    };
                    if (pass.isNotEmpty) {
                      payload['password'] = pass;
                    }
                    await ApiService.patchUser(id, payload);
                  } else {
                    await ApiService.createUser({
                      'nama_user': nama,
                      'email': email,
                      'password': pass,
                      'role': 'kasir',
                      'shift': selectedShift,
                      'status': 'aktif',
                    });
                  }

                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  await _loadKasir();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEdit
                          ? 'Data kasir "$nama" berhasil diperbarui!'
                          : 'Akun kasir "$nama" berhasil ditambahkan!'),
                      backgroundColor: const Color(0xFF14B8A6),
                    ),
                  );
                } catch (e) {
                  setStateDialog(() => isSaving = false);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.redAccent),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF14B8A6),
                foregroundColor: Colors.white,
              ),
              child: Text(isSaving ? 'Menyimpan...' : (isEdit ? 'Simpan Perubahan' : 'Simpan')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _konfirmasiHapusKasir(JsonMap kasir) async {
    final nama = kasir['nama_user']?.toString() ?? 'Kasir';
    final id = kasir['id'].toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Hapus Akun Kasir?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Yakin ingin menghapus akun "$nama" (${kasir['email']}) secara permanen dari APILearn?\n\nAkun ini tidak akan bisa login lagi.',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await ApiService.deleteUser(id);
      await _loadKasir();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Akun kasir "$nama" telah dihapus.'),
          backgroundColor: const Color(0xFF0F766E),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus akun kasir: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _toggleStatus(int idx, bool aktifBaru) async {
    final kasir = _kasirList[idx];
    final id = kasir['id'].toString();
    final statusStr = aktifBaru ? 'aktif' : 'nonaktif';

    setState(() {
      _kasirList[idx]['status'] = statusStr;
    });

    try {
      await ApiService.patchUser(id, {'status': statusStr});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal update status: $e'), backgroundColor: Colors.redAccent),
      );
      _loadKasir();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Kelola Akun Kasir', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadKasir),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formKasirDialog(),
        backgroundColor: const Color(0xFF14B8A6),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Tambah Kasir'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF14B8A6)))
          : _kasirList.isEmpty
          ? const Center(
        child: Text(
          'Belum ada akun kasir di database.\nKlik "Tambah Kasir" untuk membuat akun baru.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF64748B)),
        ),
      )
          : RefreshIndicator(
        color: const Color(0xFF14B8A6),
        onRefresh: _loadKasir,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
          itemCount: _kasirList.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, idx) {
            final k = _kasirList[idx];
            final isAktif = (k['status'] ?? 'aktif').toString().toLowerCase() == 'aktif';
            final shiftLabel = k['shift']?.toString() ?? 'Shift Pagi';

            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF0D2847),
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          k['nama_user']?.toString() ?? '-',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${k['email']}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isAktif ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isAktif ? 'Aktif' : 'Nonaktif',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isAktif ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '• $shiftLabel',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF0F766E)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isAktif,
                    activeThumbColor: const Color(0xFF14B8A6),
                    onChanged: (val) => _toggleStatus(idx, val),
                  ),
                  IconButton(
                    onPressed: () => _formKasirDialog(existingKasir: k),
                    icon: const Icon(Icons.edit_rounded, size: 20, color: Color(0xFF0284C7)),
                    tooltip: 'Edit Akun Kasir',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  ),
                  IconButton(
                    onPressed: () => _konfirmasiHapusKasir(k),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
                    tooltip: 'Hapus Akun Kasir',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InformasiPribadiPage extends StatefulWidget {
  const _InformasiPribadiPage();

  @override
  State<_InformasiPribadiPage> createState() => _InformasiPribadiPageState();
}

class _InformasiPribadiPageState extends State<_InformasiPribadiPage> {
  late final TextEditingController _namaCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _hpCtrl;
  late final TextEditingController _alamatCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = AppDataStore.currentUser;
    _namaCtrl = TextEditingController(text: user?['nama_user']?.toString() ?? '');
    _emailCtrl = TextEditingController(text: user?['email']?.toString() ?? '');
    _hpCtrl = TextEditingController(
      text: (user?['no_hp']?.toString().isNotEmpty ?? false)
          ? user!['no_hp'].toString()
          : '0812-3456-7890',
    );
    _alamatCtrl = TextEditingController(
      text: (user?['alamat']?.toString().isNotEmpty ?? false)
          ? user!['alamat'].toString()
          : 'Jl. Raya Dukuhturi, Tegal',
    );
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _emailCtrl.dispose();
    _hpCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanProfil() async {
    final user = AppDataStore.currentUser;
    final userId = user?['id']?.toString();
    final namaBaru = _namaCtrl.text.trim();
    final emailBaru = _emailCtrl.text.trim().toLowerCase();
    final hpBaru = _hpCtrl.text.trim();
    final alamatBaru = _alamatCtrl.text.trim();

    setState(() => _isSaving = true);
    try {
      // 1. Kirim ke APILearn jika user memiliki ID database
      if (userId != null && userId.isNotEmpty) {
        await ApiService.patchUser(userId, {
          'nama_user': namaBaru,
          'email': emailBaru,
          'no_hp': hpBaru,
          'alamat': alamatBaru,
        });
      }

      // 2. Perbarui memori & SharedPreferences agar tetap tersimpan saat dibuka ulang
      if (user != null) {
        user['nama_user'] = namaBaru;
        user['email'] = emailBaru;
        user['no_hp'] = hpBaru;
        user['alamat'] = alamatBaru;
        await AppDataStore.saveUserSession(user);
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perubahan profil berhasil disimpan!'),
          backgroundColor: Color(0xFF14B8A6),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan profil: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Informasi Pribadi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field('Nama Lengkap', _namaCtrl),
            _field('No HP', _hpCtrl),
            _field('Email', _emailCtrl),
            _field('Alamat', _alamatCtrl),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _simpanProfil,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14B8A6),
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _UbahPasswordPage extends StatefulWidget {
  const _UbahPasswordPage();

  @override
  State<_UbahPasswordPage> createState() => _UbahPasswordPageState();
}

class _UbahPasswordPageState extends State<_UbahPasswordPage> {
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _obscure3 = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanPassword() async {
    final currentPass = AppDataStore.currentUser?['password']?.toString() ?? '';
    final userId = AppDataStore.currentUser?['id']?.toString();

    if (_oldCtrl.text != currentPass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password lama tidak sesuai!'), backgroundColor: Colors.redAccent),
      );
      return;
    }
    if (_newCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password baru minimal 6 karakter!'), backgroundColor: Colors.redAccent),
      );
      return;
    }
    if (_newCtrl.text != _confirmCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Konfirmasi password baru tidak cocok!'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (userId != null && AppDataStore.currentUser != null) {
        await ApiService.patchUser(userId, {'password': _newCtrl.text});
        AppDataStore.currentUser!['password'] = _newCtrl.text;
        await AppDataStore.saveUserSession(AppDataStore.currentUser!);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diperbarui ke APILearn!'), backgroundColor: Color(0xFF14B8A6)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah password: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECFDF5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Ubah Password', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _passField('Password Lama', _oldCtrl, _obscure1, () => setState(() => _obscure1 = !_obscure1)),
            _passField('Password Baru (Min. 6 karakter)', _newCtrl, _obscure2, () => setState(() => _obscure2 = !_obscure2)),
            _passField('Konfirmasi Password Baru', _confirmCtrl, _obscure3, () => setState(() => _obscure3 = !_obscure3)),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _simpanPassword,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF14B8A6), foregroundColor: Colors.white),
                child: Text(_isSaving ? 'Menyimpan...' : 'Simpan Password', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passField(String label, TextEditingController ctrl, bool obscure, VoidCallback toggle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            obscureText: obscure,
            decoration: InputDecoration(
              hintText: '••••••••',
              filled: true,
              fillColor: Colors.white,
              suffixIcon: IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, size: 18),
                onPressed: toggle,
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
    );
  }
}