import 'dart:async';
import 'package:flutter/material.dart';
import '../services/app_data_store.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  // 0: WELCOME TO, 1: Logo muncul (kecil/transisi), 2: Logo penuh + MOTOWASH POS
  int _stage = 0;

  @override
  void initState() {
    super.initState();

    // Tahap 1 -> Tahap 2 (setelah 1.2 detik)
    Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _stage = 1);
    });

    // Tahap 2 -> Tahap 3 (setelah 2 detik)
    Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      setState(() => _stage = 2);
    });

    // Cek sesi tersimpan & arahkan ke Dashboard atau Login (setelah 3.5 detik)
    Timer(const Duration(milliseconds: 3500), () async {
      final savedUser = await AppDataStore.restoreUserSession();
      if (!mounted) return;

      if (savedUser != null) {
        await AppDataStore.fetchServicesFromApi();
        await AppDataStore.fetchTransactionsFromApi();
        if (!mounted) return;

        final role = (savedUser['role'] ?? 'kasir').toString().toLowerCase();
        if (role == 'owner') {
          Navigator.pushReplacementNamed(context, '/owner-dashboard');
        } else {
          Navigator.pushReplacementNamed(context, '/kasir-dashboard');
        }
      } else {
        Navigator.pushReplacementNamed(context, '/login');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D2847),
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: _stage == 0
                    ? const Text(
                  'WELCOME TO',
                  key: ValueKey('welcome'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                )
                    : AnimatedScale(
                  key: const ValueKey('logo'),
                  scale: _stage == 1 ? 0.75 : 1.0,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        size: 56,
                        color: Color(0xFF14B8A6),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'MotoWash',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Bersihnya Bikin Semangat',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_stage >= 1)
              const Positioned(
                bottom: 36,
                left: 0,
                right: 0,
                child: Text(
                  'MOTOWASH POS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}