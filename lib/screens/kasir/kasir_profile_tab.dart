import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/app_data_store.dart';
import '../../widgets/bouncy_tap.dart';

class KasirProfileTab extends StatefulWidget {
  const KasirProfileTab({super.key});

  @override
  State<KasirProfileTab> createState() => _KasirProfileTabState();
}

class _KasirProfileTabState extends State<KasirProfileTab> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _gantiFoto() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      imageQuality: 75,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      await AppDataStore.saveCurrentUserPhoto(bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final namaKasir = AppDataStore.currentUser?['nama_user']?.toString() ?? AppDataStore.namaKasirAktif;
    final emailKasir = AppDataStore.currentUser?['email']?.toString() ?? 'kasir@motowash.com';
    final shiftKasir = AppDataStore.currentUser?['shift']?.toString() ?? AppDataStore.shiftKasir;
    final statusKasir = (AppDataStore.currentUser?['status'] ?? 'aktif').toString().toLowerCase() == 'aktif'
        ? 'Aktif (Meja Kasir 1)'
        : 'Nonaktif';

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
                    onTap: _gantiFoto,
                    child: ValueListenableBuilder<Uint8List?>(
                      valueListenable: AppDataStore.kasirPhoto,
                      builder: (context, bytes, _) {
                        return CircleAvatar(
                          radius: 34,
                          backgroundColor: const Color(0xFF14B8A6),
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
                        Text(namaKasir, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFF0D2847), borderRadius: BorderRadius.circular(8)),
                          child: Text(
                            'Kasir • $shiftKasir',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _gantiFoto,
                          child: const Text(
                            'Ketuk untuk ganti foto',
                            style: TextStyle(fontSize: 12, color: Color(0xFF0F766E), fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  _infoTile('Email Akun', emailKasir),
                  const Divider(),
                  _infoTile('Status Bertugas', statusKasir),
                ],
              ),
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

  Widget _infoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}