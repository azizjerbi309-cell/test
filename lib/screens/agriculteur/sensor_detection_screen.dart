import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../services/api_service.dart';
import 'parcelle_setup_screen.dart';

class SensorDetectionScreen extends StatefulWidget {
  final String language;
  const SensorDetectionScreen({super.key, this.language = 'FR'});

  @override
  State<SensorDetectionScreen> createState() => _SensorDetectionScreenState();
}

class _SensorDetectionScreenState extends State<SensorDetectionScreen>
    with TickerProviderStateMixin {

  bool _capteurTrouve = false;
  bool _recherche = true;
  String? _deviceId;
  Timer? _timer;
  late AnimationController _pulseController;
  int _dots = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);

    // Animation des points "..."
    Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (mounted) setState(() => _dots = (_dots + 1) % 4);
    });

    // Polling backend toutes les 2 secondes
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _verifierCapteur());
    _verifierCapteur(); // Premier appel immédiat
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String _t(String fr, String ar) =>
      widget.language == 'FR' ? fr : ar;

  Future<void> _verifierCapteur() async {
    try {
      final result = await ApiService.getIoTStatus();
      if (result['connected'] == true && mounted) {
        _timer?.cancel();
        setState(() {
          _capteurTrouve = true;
          _recherche = false;
          _deviceId = result['deviceId'];
        });
      }
    } catch (e) {
      // Continue à chercher
    }
  }

  void _continuer() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ParcelleSetupScreen(
          language: widget.language,
          deviceId: _deviceId!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          _t('Détection du capteur', 'اكتشاف المستشعر'),
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: _capteurTrouve
              ? _buildCapteurTrouve()
              : _buildRecherche(),
        ),
      ),
    );
  }

  // ── Écran de recherche ────────────────────────────────────────
  Widget _buildRecherche() {
    final dots = '.' * _dots;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [

        // Animation radar
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) => Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 160 + (_pulseController.value * 20),
                height: 160 + (_pulseController.value * 20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.blue.withOpacity(
                      0.3 - _pulseController.value * 0.3),
                    width: 2)),
              ),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue.withOpacity(0.1),
                  border: Border.all(color: const Color.fromARGB(255, 17, 127, 24), width: 2)),
                child: const Icon(Icons.sensors,
                  color: Colors.blue, size: 50),
              ),
            ],
          ),
        ),

        const SizedBox(height: 40),

        Text(
          _t('Recherche de capteur$dots',
             'البحث عن مستشعر$dots'),
          style: GoogleFonts.poppins(
            color: Colors.white, fontSize: 18,
            fontWeight: FontWeight.bold)),

        const SizedBox(height: 12),

        Text(
          _t(
            'Recherche de l\'ESP32-C6\nsur le réseau WiFi local...',
            'البحث عن ESP32-C6\nعلى شبكة WiFi المحلية...'),
          style: GoogleFonts.poppins(
            color: Colors.grey.shade400, fontSize: 13,
            height: 1.5),
          textAlign: TextAlign.center),

        const SizedBox(height: 32),

        // Infos réseau
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.1))),
          child: Column(children: [
            _buildInfoRow(
              Icons.wifi, _t('Réseau WiFi', 'شبكة WiFi'),
              _t('Même réseau requis', 'نفس الشبكة مطلوبة'),
              Colors.green),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.developer_board,
              'ESP32-C6',
              _t('En cours de scan...', 'جار المسح...'),
              Colors.blue),
          ]),
        ),

      ],
    ).animate().fadeIn(duration: 600.ms);
  }

  // ── Écran capteur trouvé ──────────────────────────────────────
  Widget _buildCapteurTrouve() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [

        // Icône succès
        Container(
          width: 120, height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.green.withOpacity(0.15),
            border: Border.all(color: Colors.green, width: 3)),
          child: const Icon(Icons.check_circle_outline,
            color: Colors.green, size: 60),
        ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),

        const SizedBox(height: 32),

        Text(
          _t('Capteur trouvé ! ✅', 'تم العثور على المستشعر ! ✅'),
          style: GoogleFonts.poppins(
            color: Colors.white, fontSize: 22,
            fontWeight: FontWeight.bold)),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.green.withOpacity(0.4))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.circle, color: Colors.green.shade400, size: 10),
            const SizedBox(width: 8),
            Text(
              _deviceId ?? 'ESP32-AgriTN',
              style: GoogleFonts.poppins(
                color: Colors.green.shade300, fontSize: 14,
                fontWeight: FontWeight.w600)),
          ]),
        ),

        const SizedBox(height: 16),

        Text(
          _t(
            'L\'ESP32-C6 est connecté au même\nréseau WiFi que le backend.',
            'ESP32-C6 متصل بنفس\nشبكة WiFi الخلفية.'),
          style: GoogleFonts.poppins(
            color: Colors.grey.shade400, fontSize: 13, height: 1.5),
          textAlign: TextAlign.center),

        const SizedBox(height: 40),

        SizedBox(
          width: double.infinity, height: 54,
          child: ElevatedButton(
            onPressed: _continuer,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
              elevation: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _t('Configurer la parcelle', 'إعداد القطعة'),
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
    ).animate().fadeIn(duration: 600.ms);
  }

  Widget _buildInfoRow(IconData icon, String label,
      String value, Color color) {
    return Row(children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(label,
        style: GoogleFonts.poppins(
          color: Colors.white70, fontSize: 12))),
      Text(value, style: GoogleFonts.poppins(
        color: color, fontSize: 12,
        fontWeight: FontWeight.w500)),
    ]);
  }
}