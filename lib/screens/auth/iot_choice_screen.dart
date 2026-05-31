import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../agriculteur/dashboard_screen.dart';
import '../agriculteur/sensor_detection_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : iot_choice_screen.dart
// RÔLE    : Affiché après inscription
//           L'utilisateur choisit s'il utilise des capteurs IoT ou non
//           Si IoT → choisit le mode d'irrigation (auto ou semi-auto)
//
// FLOW :
//   Sans IoT → Dashboard directement
//   Avec IoT → affiche 2 sous-choix :
//     ├── Automatique    → ESP32 irrigue seul + notifie l'agriculteur
//     └── Semi-auto      → agriculteur confirme via app
// ═══════════════════════════════════════════════════════════════════════

class IoTChoiceScreen extends StatefulWidget {
  final String language;
  const IoTChoiceScreen({super.key, this.language = 'FR'});

  @override
  State<IoTChoiceScreen> createState() => _IoTChoiceScreenState();
}

class _IoTChoiceScreenState extends State<IoTChoiceScreen> {
  late String _lang;
  bool _isLoading = false;

  // ── true = l'agriculteur a cliqué sur "Avec IoT"
  // ── affiche les sous-choix d'irrigation
  bool _showIoTSubChoices = false;

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  // ── SANS IoT → Dashboard directement ─────────────────────────────────
  Future<void> _choisirSansIoT() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mode_iot', false);
    await prefs.setString('mode_irrigation', 'aucun');
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => DashboardScreen(language: _lang)),
        (route) => false,
      );
    }
  }

  // ── AVEC IoT → affiche les sous-choix ────────────────────────────────
  void _choisirAvecIoT() {
    setState(() => _showIoTSubChoices = true);
  }

  // ── MODE AUTOMATIQUE ──────────────────────────────────────────────────
  // ESP32 décide seul + notifie l'agriculteur
  Future<void> _choisirAutomatique() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mode_iot', true);
    await prefs.setString('mode_irrigation', 'automatique');
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SensorDetectionScreen(language: _lang)),
      );
    }
  }

  // ── MODE SEMI-AUTOMATIQUE ─────────────────────────────────────────────
  // Agriculteur confirme via app
  Future<void> _choisirSemiAutomatique() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mode_iot', true);
    await prefs.setString('mode_irrigation', 'semi_automatique');
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SensorDetectionScreen(language: _lang)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A3A0A), Color(0xFF2D5016)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // ── EN-TÊTE ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _langButton('FR'),
                      const SizedBox(width: 8),
                      _langButton('AR'),
                    ],
                  ),
                ),

                // ── CONTENU ───────────────────────────────────────────
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF5F0E8),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(40),
                        topRight: Radius.circular(40),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 20),

                          // ── ICÔNE ─────────────────────────────────
                          Container(
                            width: 100, height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF2D5016),
                              boxShadow: [BoxShadow(
                                color: const Color(0xFF2D5016).withOpacity(0.3),
                                blurRadius: 25, offset: const Offset(0, 10))],
                            ),
                            child: const Icon(Icons.sensors,
                              size: 55, color: Color(0xFFC8A96E)),
                          ).animate().fadeIn(duration: 600.ms).scale(),
                          const SizedBox(height: 24),

                          // ── TITRE ─────────────────────────────────
                          Text(
                            _t('Comment souhaitez-vous\nutiliser AgriTN Smart ?',
                              'كيف تريد استخدام\nAgriTN Smart ؟'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 22, fontWeight: FontWeight.bold,
                              color: const Color(0xFF2D5016), height: 1.3),
                          ).animate().fadeIn(delay: 200.ms),
                          const SizedBox(height: 8),
                          Text(
                            _t('Choisissez votre mode d\'utilisation',
                              'اختر طريقة الاستخدام'),
                            style: GoogleFonts.poppins(
                              fontSize: 13, color: const Color(0xFF8B5E3C)),
                          ).animate().fadeIn(delay: 300.ms),
                          const SizedBox(height: 36),

                          // ── CARTE : SANS IoT ──────────────────────
                          _buildChoiceCard(
                            emoji: '📱',
                            title: _t('Sans capteurs IoT',
                              'بدون أجهزة استشعار IoT'),
                            subtitle: _t(
                              'Utilisez l\'application avec les fonctionnalités de base',
                              'استخدم التطبيق بالميزات الأساسية'),
                            features: _lang == 'FR'
                                ? ['📸 Analyse photo de feuille',
                                   '🌤️ Météo en temps réel',
                                   '🤖 Assistant IA agricole',
                                   '📊 Statistiques générales']
                                : ['📸 تحليل صورة الورقة',
                                   '🌤️ الطقس في الوقت الحقيقي',
                                   '🤖 المساعد الزراعي الذكي',
                                   '📊 إحصائيات عامة'],
                            color: const Color(0xFF6B8F3E),
                            onTap: _isLoading ? null : _choisirSansIoT,
                            delay: 400,
                          ),
                          const SizedBox(height: 16),

                          // ── SÉPARATEUR ────────────────────────────
                          Row(children: [
                            Expanded(child: Divider(color: Colors.grey.shade300)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(_t('ou', 'أو'),
                                style: GoogleFonts.poppins(
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w500)),
                            ),
                            Expanded(child: Divider(color: Colors.grey.shade300)),
                          ]).animate().fadeIn(delay: 500.ms),
                          const SizedBox(height: 16),

                          // ── CARTE : AVEC IoT ──────────────────────
                          _buildChoiceCard(
                            emoji: '🔌',
                            title: _t('Avec capteurs IoT',
                              'مع أجهزة استشعار IoT'),
                            subtitle: _t(
                              'Connectez vos capteurs pour des données en temps réel',
                              'اربط أجهزتك للحصول على بيانات فورية'),
                            features: _lang == 'FR'
                                ? ['💧 Humidité du sol en temps réel',
                                   '🌡️ Température précise',
                                   '⚡ Alertes automatiques',
                                   '🎯 Recommandations personnalisées',
                                   '+ Toutes les fonctions de base']
                                : ['💧 رطوبة التربة في الوقت الحقيقي',
                                   '🌡️ درجة حرارة دقيقة',
                                   '⚡ تنبيهات تلقائية',
                                   '🎯 توصيات مخصصة',
                                   '+ جميع الميزات الأساسية'],
                            color: const Color(0xFF2D5016),
                            badge: _t('⭐ Recommandé', '⭐ موصى به'),
                            onTap: _isLoading ? null : _choisirAvecIoT,
                            delay: 600,
                            showButton: !_showIoTSubChoices,
                          ),

                          // ── SOUS-CHOIX IoT ────────────────────────
                          if (_showIoTSubChoices) ...[
                            const SizedBox(height: 16),
                            _buildIoTSubChoices(),
                          ],

                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── SOUS-CHOIX : Automatique ou Semi-automatique ──────────────────────
  Widget _buildIoTSubChoices() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF2D5016).withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(
          color: const Color(0xFF2D5016).withOpacity(0.1),
          blurRadius: 15, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF2D5016).withOpacity(0.08),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18))),
            child: Row(children: [
              const Icon(Icons.water_drop, color: Color(0xFF2D5016), size: 20),
              const SizedBox(width: 8),
              Text(
                _t('Choisissez votre mode d\'irrigation',
                  'اختر وضع الري'),
                style: GoogleFonts.poppins(
                  color: const Color(0xFF2D5016), fontSize: 14,
                  fontWeight: FontWeight.bold)),
            ]),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [

              // ── AUTOMATIQUE ─────────────────────────────────────────
              _buildIrrigationOption(
                icon: '⚡',
                titre: _t('Automatique', 'تلقائي'),
                description: _t(
                  'L\'ESP32 irrigue automatiquement sans votre intervention. Vous recevez une notification après chaque irrigation.',
                  'يقوم ESP32 بالري تلقائياً دون تدخل منك. ستتلقى إشعاراً بعد كل عملية ري.'),
                badge: _t('⭐ Recommandé', '⭐ موصى به'),
                couleur: Colors.deepPurple.shade600,
                onTap: _isLoading ? null : _choisirAutomatique,
              ),
              const SizedBox(height: 12),

              // ── SEMI-AUTOMATIQUE ────────────────────────────────────
              _buildIrrigationOption(
                icon: '🖱️',
                titre: _t('Semi-automatique', 'شبه تلقائي'),
                description: _t(
                  'Vous recevez une alerte et choisissez d\'activer la pompe ou d\'irriguer manuellement.',
                  'تتلقى تنبيهاً وتختار تشغيل المضخة أو الري يدوياً.'),
                couleur: const Color(0xFF1565C0),
                onTap: _isLoading ? null : _choisirSemiAutomatique,
              ),
            ]),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2);
  }

  // ── OPTION D'IRRIGATION ───────────────────────────────────────────────
  Widget _buildIrrigationOption({
    required String icon,
    required String titre,
    required String description,
    required Color couleur,
    required VoidCallback? onTap,
    String? badge,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: couleur.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: couleur.withOpacity(0.3), width: 1.5)),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(titre,
                    style: GoogleFonts.poppins(
                      fontSize: 14, fontWeight: FontWeight.bold,
                      color: couleur)),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC8A96E),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text(badge,
                        style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 8,
                          fontWeight: FontWeight.bold)),
                    ),
                  ],
                ]),
                const SizedBox(height: 4),
                Text(description,
                  style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.grey.shade600, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _isLoading
              ? const SizedBox(width: 24, height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: couleur,
                    borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.arrow_forward_rounded,
                    color: Colors.white, size: 16)),
        ]),
      ),
    );
  }

  // ── CARTE PRINCIPALE ──────────────────────────────────────────────────
  Widget _buildChoiceCard({
    required String emoji,
    required String title,
    required String subtitle,
    required List<String> features,
    required Color color,
    required VoidCallback? onTap,
    required int delay,
    String? badge,
    bool showButton = true,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.3), width: 2),
        boxShadow: [BoxShadow(
          color: color.withOpacity(0.15),
          blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22))),
            child: Row(children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16)),
                child: Center(child: Text(emoji,
                  style: const TextStyle(fontSize: 28))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GoogleFonts.poppins(
                      color: Colors.white, fontSize: 16,
                      fontWeight: FontWeight.bold)),
                    Text(subtitle, style: GoogleFonts.poppins(
                      color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _showIoTSubChoices
                        ? Colors.green.shade600
                        : const Color(0xFFC8A96E),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    _showIoTSubChoices
                        ? _t('✅ Sélectionné', '✅ تم الاختيار')
                        : badge,
                    style: GoogleFonts.poppins(
                      color: Colors.white, fontSize: 9,
                      fontWeight: FontWeight.bold)),
                ),
            ]),
          ),

          // Fonctionnalités
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...features.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Container(width: 6, height: 6,
                      decoration: BoxDecoration(
                        color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(f,
                      style: GoogleFonts.poppins(
                        fontSize: 12, color: const Color(0xFF2D5016),
                        fontWeight: f.startsWith('+')
                            ? FontWeight.bold : FontWeight.normal))),
                  ]),
                )),
                const SizedBox(height: 8),

                // Bouton (caché si sous-choix IoT affichés)
                if (showButton)
                  SizedBox(
                    width: double.infinity, height: 48,
                    child: ElevatedButton(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                        elevation: 3),
                      child: _isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2)
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_t('Choisir ce mode', 'اختر هذا الوضع'),
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_rounded,
                                  color: Colors.white, size: 18),
                              ]),
                    ),
                  )
                else
                  // Affiche "Changer" si sous-choix déjà visibles
                  TextButton.icon(
                    onPressed: () => setState(() => _showIoTSubChoices = false),
                    icon: const Icon(Icons.arrow_back,
                      color: Color(0xFF2D5016), size: 16),
                    label: Text(_t('Changer le choix', 'تغيير الاختيار'),
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF2D5016), fontSize: 12)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ).animate()
     .fadeIn(delay: Duration(milliseconds: delay))
     .slideY(begin: 0.3, delay: Duration(milliseconds: delay));
  }

  Widget _langButton(String lang) {
    final isSelected = _lang == lang;
    return GestureDetector(
      onTap: () => setState(() => _lang = lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFC8A96E) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC8A96E))),
        child: Text(lang,
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}