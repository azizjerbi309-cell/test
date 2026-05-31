import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agri TN Smart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2D5016),
          primary: const Color(0xFF2D5016),
          secondary: const Color(0xFFC8A96E),
          surface: const Color(0xFFF5F0E8),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F0E8),
        textTheme: GoogleFonts.poppinsTextTheme(),
        useMaterial3: true,
      ),
      // ── Détection automatique de la plateforme ─────────────────────
      // PC Windows → Login admin directement
      // Mobile → Splash screen normal
      home: _getHomeScreen(),
    );
  }

  Widget _getHomeScreen() {
    // PC Windows → écran login (admin se connecte)
    if (!kIsWeb && Platform.isWindows) {
      return const LoginScreen(); // ← Login sur PC, admin entre ses credentials
    }
    // Mobile → splash screen normal → flow agriculteur
    return const SplashScreen();
  }
}