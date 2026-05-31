import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../agriculteur/dashboard_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : irrigation_success_screen.dart
// RÔLE    : Écran affiché après irrigation réussie
//           - Affiche le mode utilisé (automatique ou manuelle)
//           - Affiche la quantité d'eau consommée
//           - Bouton retour au dashboard
// ═══════════════════════════════════════════════════════════════════════

class IrrigationSuccessScreen extends StatelessWidget {
  final String language;
  final bool modeAutomatique;
  final double quantiteEau;
  final String unite;
  final String nomParcelle;
  final String modeLabel; // ← Automatique / Semi-auto / Manuelle
  final String statut;
  final String statutLabel;

  const IrrigationSuccessScreen({
    super.key,
    this.language = 'FR',
    required this.modeAutomatique,
    required this.quantiteEau,
    required this.unite,
    required this.nomParcelle,
    required this.modeLabel,
    required this.statut,
    required this.statutLabel,
  });

  String _t(String fr, String ar) => language == 'FR' ? fr : ar;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: language == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(),

                // ── ANIMATION SUCCÈS ─────────────────────────────────
                Container(
                  width: 140, height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2D5016).withOpacity(0.1),
                    border: Border.all(
                      color: const Color(0xFF2D5016), width: 3)),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: Color(0xFF2D5016), size: 80),
                ).animate()
                 .fadeIn(duration: 600.ms)
                 .scale(begin: const Offset(0.5, 0.5)),
                const SizedBox(height: 32),

                // ── TITRE SUCCÈS / STATUT ──────────────────────────────
                Text(
                  statut == 'réalisée'
                      ? _t('Irrigation réussie ! ✅', 'تم الري بنجاح ! ✅')
                      : statut == 'échouée'
                          ? _t('Irrigation échouée ! ❌', 'فشل الري ! ❌')
                          : _t('Irrigation planifiée', 'الري مجدول'),
                  style: GoogleFonts.poppins(
                    fontSize: 26, fontWeight: FontWeight.bold,
                    color: const Color(0xFF2D5016)),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 8),

                Text(
                  nomParcelle,
                  style: GoogleFonts.poppins(
                    fontSize: 16, color: Colors.grey.shade600),
                ).animate().fadeIn(delay: 400.ms),
                const SizedBox(height: 32),

                // ── DÉTAILS IRRIGATION ────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10, offset: const Offset(0, 4))]),
                  child: Column(
                    children: [
                      // Mode utilisé
                      _buildDetailRow(
                        icon: modeAutomatique
                            ? Icons.electric_bolt
                            : Icons.person_outline,
                        label: _t('Mode', 'الوضع'),
                        value: modeLabel,
                        color: modeAutomatique
                            ? const Color(0xFF1565C0)
                            : const Color(0xFF6B8F3E),
                      ),
                      const Divider(height: 24),
                      // Quantité d'eau
                      _buildDetailRow(
                        icon: Icons.water_drop_outlined,
                        label: _t('Quantité utilisée', 'الكمية المستخدمة'),
                        value: '${quantiteEau.toStringAsFixed(0)} ${unite == 'litre' ? 'L' : 'm³'}',
                        color: const Color(0xFF1565C0),
                      ),
                      const Divider(height: 24),
                      // Statut
                      _buildDetailRow(
                        icon: statut == 'réalisée'
                            ? Icons.check_circle_outline
                            : statut == 'échouée'
                                ? Icons.cancel_outlined
                                : Icons.schedule,
                        label: _t('Statut', 'الحالة'),
                        value: statutLabel,
                        color: statut == 'réalisée'
                            ? Colors.green.shade600
                            : statut == 'échouée'
                                ? Colors.red.shade600
                                : Colors.orange.shade700,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.3),
                const SizedBox(height: 24),

                // ── MESSAGE CONSEIL ───────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D5016).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF2D5016).withOpacity(0.2))),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                        color: Color(0xFF2D5016), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _t(
                            'Vérifiez l\'humidité dans 2 heures pour confirmer l\'efficacité de l\'irrigation.',
                            'تحقق من الرطوبة بعد ساعتين للتأكد من فعالية الري.'),
                          style: GoogleFonts.poppins(
                            fontSize: 12, color: const Color(0xFF2D5016),
                            height: 1.5)),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 600.ms),

                const Spacer(),

                // ── BOUTON RETOUR ACCUEIL ─────────────────────────────
                SizedBox(
                  width: double.infinity, height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DashboardScreen(language: language)),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.home_outlined, color: Colors.white),
                    label: Text(
                      _t('Retour à l\'accueil', 'العودة إلى الرئيسية'),
                      style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 16,
                        fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D5016),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                      elevation: 4),
                  ),
                ).animate().fadeIn(delay: 700.ms),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label,
            style: GoogleFonts.poppins(
              fontSize: 13, color: Colors.grey.shade500))),
        Text(value,
          style: GoogleFonts.poppins(
            fontSize: 14, fontWeight: FontWeight.bold,
            color: const Color(0xFF2D5016))),
      ],
    );
  }
}