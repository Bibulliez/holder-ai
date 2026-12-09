// Holder AI — wadah semua akun AI Bibul di satu APK.
//
// Satu APK, banyak akun (Muse, ChatGPT, Claude, DeepSeek, bebas).
// Tiap akun jalan di layanannya sendiri lewat WebView; Bibul login sekali
// per akun, sesi tersimpan. Tanpa login otomatis, tanpa scraping, tanpa
// simpan password.
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await HolderStore.load();
  runApp(HolderApp(store: store));
}

class HolderApp extends StatelessWidget {
  const HolderApp({super.key, required this.store});

  final HolderStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Holder AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C4CF1),
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: HomeScreen(store: store),
    );
  }
}
