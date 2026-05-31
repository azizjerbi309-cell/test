import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  String _language = 'FR';

  late AnimationController _logoController;
  late AnimationController _particlesController;
  late AnimationController _ringController;
  late AnimationController _textController;
  late AnimationController _progressController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _ringScale;
  late Animation<double> _ringOpacity;
  late Animation<double> _progressValue;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startSequence();
  }

  void _initAnimations() {
    _logoController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn)));

    _particlesController = AnimationController(
      vsync: this, duration: const Duration(seconds: 8))..repeat();

    _ringController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _ringScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeInOut));
    _ringOpacity = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeInOut));

    _textController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));

    _progressController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3800));
    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut));
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();
    _progressController.forward();
    await Future.delayed(const Duration(milliseconds: 800));
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 3200));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => LoginScreen(language: _language),
          transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _particlesController.dispose();
    _ringController.dispose();
    _textController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0A1F06),
      body: Stack(
        children: [

          // ── FOND GRADIENT ────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.2),
                radius: 1.4,
                colors: [
                  Color(0xFF1A3A0A),
                  Color(0xFF0D2206),
                  Color(0xFF060F03),
                ],
              ),
            ),
          ),

          // ── PARTICULES ANIMÉES ───────────────────────────────────────
          AnimatedBuilder(
            animation: _particlesController,
            builder: (context, _) => CustomPaint(
              size: size,
              painter: _ParticlesPainter(_particlesController.value),
            ),
          ),

          // ── CONTENU PRINCIPAL ────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [

                // ── BOUTONS LANGUE ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 12, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _langButton('FR'),
                      const SizedBox(width: 8),
                      _langButton('AR'),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                // ── LOGO CENTRAL ─────────────────────────────────────
                AnimatedBuilder(
                  animation: Listenable.merge([_logoController, _ringController]),
                  builder: (context, _) {
                    return Opacity(
                      opacity: _logoOpacity.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [

                            // Ring extérieur pulsant
                            Transform.scale(
                              scale: _ringScale.value,
                              child: Container(
                                width: 180, height: 180,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFC8A96E)
                                      .withOpacity(_ringOpacity.value),
                                    width: 1.5)),
                              ),
                            ),

                            // Ring intermédiaire
                            Transform.scale(
                              scale: 2.0 - _ringScale.value * 0.5,
                              child: Container(
                                width: 150, height: 150,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF4A7C2F)
                                      .withOpacity(0.4),
                                    width: 1)),
                              ),
                            ),

                            // Logo PNG central
                            Container(
                              width: 300, height: 300,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF4A7C2F)
                                      .withOpacity(0.5),
                                    blurRadius: 30, spreadRadius: 5),
                                  BoxShadow(
                                    color: const Color(0xFFC8A96E)
                                      .withOpacity(0.2),
                                    blurRadius: 60, spreadRadius: 10),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),

                          ], // fin children Stack logo
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 40),

                // ── TEXTE ET VISION STATEMENT ────────────────────────
                FadeTransition(
                  opacity: _textController,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.3),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: _textController,
                      curve: Curves.easeOutCubic)),
                    child: Column(
                      children: [

                        // Titre principal
                        Text(
                          _language == 'FR'
                              ? 'Agriculture\nIntelligente'
                              : 'الفلاحة\nالذكية',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 46,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.1,
                            letterSpacing: 1),
                        ),

                        const SizedBox(height: 6),

                        // Sous-titre pays
                        Text(
                          _language == 'FR'
                              ? 'pour la Tunisie 🌿'
                              : 'لتونس 🌿',
                          style: GoogleFonts.montserrat(
                            fontSize: 14,
                            color: const Color(0xFF6B8F3E),
                            letterSpacing: 2,
                            fontWeight: FontWeight.w400)),

                        const SizedBox(height: 24),

                        // Vision statement
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 36),
                          child: Text(
                            _language == 'FR'
                                ? 'Parce que chaque terre mérite d’être comprise\nchaque culture protégé\net chaque agriculteur accompagné.'
                                : 'تمكين المزارعين من خلال رؤى ذكية\nمن أجل فلاحة أكثر استدامة.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cormorantGaramond(
                              fontSize: 15,
                              color: Colors.white.withOpacity(0.55),
                              fontStyle: FontStyle.italic,
                              height: 1.6,
                              letterSpacing: 0.3)),
                        ),

                      ], // fin children Column texte
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                // ── BARRE DE PROGRESSION ──────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: AnimatedBuilder(
                    animation: _progressValue,
                    builder: (context, _) {
                      return Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: _progressValue.value,
                              backgroundColor: Colors.white.withOpacity(0.08),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFC8A96E)),
                              minHeight: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${(_progressValue.value * 100).toInt()}%',
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              color: Colors.white.withOpacity(0.3),
                              letterSpacing: 2)),
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 32),

              ], // fin children Column principale
            ),
          ),

        ], // fin children Stack principal
      ),
    );
  }

  Widget _langButton(String lang) {
    final isSelected = _language == lang;
    return GestureDetector(
      onTap: () => setState(() => _language = lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFC8A96E).withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFC8A96E)
                : Colors.white.withOpacity(0.2),
            width: 1)),
        child: Text(lang,
          style: GoogleFonts.montserrat(
            color: isSelected
                ? const Color(0xFFC8A96E)
                : Colors.white.withOpacity(0.4),
            fontWeight: FontWeight.w600,
            fontSize: 12,
            letterSpacing: 1)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// PAINTER : Particules flottantes
// ═══════════════════════════════════════════════════════════════════════

class _ParticlesPainter extends CustomPainter {
  final double progress;
  _ParticlesPainter(this.progress);

  static const _particles = [
    [0.1, 0.15], [0.85, 0.1],  [0.25, 0.45], [0.75, 0.35],
    [0.5, 0.2],  [0.15, 0.7],  [0.9, 0.6],   [0.4, 0.8],
    [0.6, 0.65], [0.05, 0.5],  [0.95, 0.85], [0.3, 0.25],
    [0.7, 0.75], [0.55, 0.5],  [0.2, 0.9],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      final phase = (progress + i * 0.07) % 1.0;
      final float = math.sin(phase * math.pi * 2) * 8;
      final x = p[0] * size.width;
      final y = p[1] * size.height + float;
      final radius = 1.2 + (i % 3) * 0.8;
      final opacity = 0.15 + math.sin(phase * math.pi * 2 + i) * 0.1;
      final color = i % 3 == 0
          ? const Color(0xFFC8A96E).withOpacity(opacity.clamp(0.05, 0.3))
          : const Color(0xFF4A7C2F).withOpacity(opacity.clamp(0.05, 0.25));
      canvas.drawCircle(Offset(x, y), radius, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter old) => old.progress != progress;
}