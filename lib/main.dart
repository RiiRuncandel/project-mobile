import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/owner/owner_main_screen.dart';
import 'screens/kasir/kasir_main_screen.dart';

void main() {
  runApp(const MotoWashApp());
}

class MotoWashApp extends StatelessWidget {
  const MotoWashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MotoWash POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14B8A6),
          primary: const Color(0xFF14B8A6),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FA),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/owner-dashboard': (context) => const OwnerMainScreen(),
        '/kasir-dashboard': (context) => const KasirMainScreen(),
      },
    );
  }
}