// ═══════════════════════════════════════════════════════════════════
// FICHIER : irrigation_choice_screen.dart
// RÔLE    : Choix du mode d'irrigation (automatique / semi-auto)
// FLUX    : IoT Choice → Irrigation Choice → Sensor Detection → Parcelle → Dashboard
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sensor_detection_screen.dart'; // ← Navigation vers détection capteur

class IrrigationChoiceScreen extends StatefulWidget {
  final String language;
  final double humiditeActuelle;
  final String nomParcelle;

  const IrrigationChoiceScreen({
    super.key,
    this.language = 'FR',
    this.humiditeActuelle = 0,
    this.nomParcelle = '',
  });

  @override
  State<IrrigationChoiceScreen> createState() =>
      _IrrigationChoiceScreenState();
}

class _IrrigationChoiceScreenState extends State<IrrigationChoiceScreen> {
  late String _lang;
  String? _modeChoisi;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  Future<void> _confirmerChoix() async {
    if (_modeChoisi == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t(
          'Veuillez choisir un mode d\'irrigation.',
          'يرجى اختيار وضع الري.')),
        backgroundColor: Colors.orange.shade400,
      ));
      return;
    }

    setState(() => _loading = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mode_irrigation', _modeChoisi!);
    await prefs.setBool('mode_iot', true);

    if (mounted) {
      // ✅ Navigation vers SensorDetectionScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SensorDetectionScreen(language: _lang),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2D5016),
          automaticallyImplyLeading: false,
          title: Text(
            _t('Mode d\'irrigation', 'وضع الري'),
            style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold)),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── En-tête ──────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D5016).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF2D5016).withOpacity(0.2))),
                child: Row(children: [
                  const Text('💧', style: TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t('Choisissez votre mode d\'irrigation',
                           'اختر وضع الري الخاص بك'),
                        style: GoogleFonts.poppins(
                          fontSize: 15, fontWeight: FontWeight.bold,
                          color: const Color(0xFF2D5016))),
                      const SizedBox(height: 4),
                      Text(
                        _t(
                          'Ce choix détermine comment votre ESP32-C6\ngèrera l\'irrigation de vos parcelles.',
                          'هذا الاختيار يحدد كيف يدير ESP32-C6 ري قطعك.'),
                        style: GoogleFonts.poppins(
                          fontSize: 11, color: Colors.grey.shade600,
                          height: 1.4)),
                    ])),
                ]),
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),

              const SizedBox(height: 28),

              // ── Mode Automatique ──────────────────────────────
              _buildModeCard(
                mode: 'automatique',
                emoji: '⚡',
                titre: _t('Mode Automatique', 'الوضع التلقائي'),
                description: _t(
                  'L\'ESP32-C6 surveille en permanence les capteurs et déclenche l\'irrigation automatiquement dès que les seuils sont dépassés. Aucune intervention manuelle requise.',
                  'يراقب ESP32-C6 أجهزة الاستشعار باستمرار ويبدأ الري تلقائياً عند تجاوز العتبات.'),
                avantages: _t(
                  '✅ Irrigation 24h/24\n✅ Réaction immédiate\n✅ Économie d\'eau optimale',
                  '✅ ري على مدار 24 ساعة\n✅ استجابة فورية\n✅ توفير مثالي للمياه'),
                couleur: const Color(0xFF1565C0),
                delay: 200,
              ),

              const SizedBox(height: 16),

              // ── Mode Semi-automatique ─────────────────────────
              _buildModeCard(
                mode: 'semi_automatique',
                emoji: '🤝',
                titre: _t('Mode Semi-automatique', 'الوضع شبه التلقائي'),
                description: _t(
                  'L\'ESP32-C6 détecte les besoins et vous envoie une alerte. Vous confirmez manuellement le déclenchement de la pompe depuis l\'application.',
                  'يكتشف ESP32-C6 الاحتياجات ويرسل لك تنبيهاً. تؤكد يدوياً تشغيل المضخة من التطبيق.'),
                avantages: _t(
                  '✅ Contrôle total agriculteur\n✅ Décision personnalisée\n✅ Suivi précis de l\'irrigation',
                  '✅ تحكم كامل للمزارع\n✅ قرار مخصص\n✅ متابعة دقيقة للري'),
                couleur: const Color(0xFF6B8F3E),
                delay: 300,
              ),

              const SizedBox(height: 32),

              // ── Bouton Confirmer ──────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _confirmerChoix,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _modeChoisi != null
                        ? const Color(0xFF2D5016)
                        : Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                    elevation: _modeChoisi != null ? 4 : 0),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_t('Continuer', 'متابعة'),
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded,
                              color: Colors.white),
                          ]),
                ),
              ).animate().fadeIn(delay: 400.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required String mode,
    required String emoji,
    required String titre,
    required String description,
    required String avantages,
    required Color couleur,
    required int delay,
  }) {
    final isSelected = _modeChoisi == mode;

    return GestureDetector(
      onTap: () => setState(() => _modeChoisi = mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? couleur.withOpacity(0.08) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? couleur : Colors.grey.shade200,
            width: isSelected ? 2.5 : 1),
          boxShadow: [BoxShadow(
            color: isSelected
                ? couleur.withOpacity(0.2)
                : Colors.black.withOpacity(0.04),
            blurRadius: isSelected ? 16 : 8,
            offset: const Offset(0, 4))]),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: isSelected
                    ? couleur.withOpacity(0.15)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(14)),
              child: Center(child: Text(emoji,
                style: const TextStyle(fontSize: 28)))),
            const SizedBox(width: 16),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(titre,
                    style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.bold,
                      color: isSelected ? couleur : const Color(0xFF2D5016)))),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24, height: 24,
                    decoration: BoxDecoration(
                      color: isSelected ? couleur : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? couleur : Colors.grey.shade400,
                        width: 2)),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 14)
                        : null),
                ]),
                const SizedBox(height: 8),
                Text(description,
                  style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.grey.shade600, height: 1.5)),
                const SizedBox(height: 10),
                if (isSelected)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: couleur.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10)),
                    child: Text(avantages,
                      style: GoogleFonts.poppins(
                        fontSize: 11, color: couleur,
                        fontWeight: FontWeight.w500, height: 1.6))),
              ])),
          ]),
      ),
    ).animate()
     .fadeIn(delay: Duration(milliseconds: delay))
     .slideY(begin: 0.2);
  }
}