// ═══════════════════════════════════════════════════════════════════
// FICHIER : parcelle_setup_screen.dart
// RÔLE    : Formulaire obligatoire d'ajout de parcelle après config IoT
// FLUX    : Sensor Detection → Parcelle Setup → Dashboard
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import 'dashboard_screen.dart';

class ParcelleSetupScreen extends StatefulWidget {
  final String language;
  final String? deviceId;

  const ParcelleSetupScreen({
    super.key,
    this.language = 'FR',
    this.deviceId,
  });

  @override
  State<ParcelleSetupScreen> createState() => _ParcelleSetupScreenState();
}

class _ParcelleSetupScreenState extends State<ParcelleSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _superficieController = TextEditingController();
  final _regionController = TextEditingController();
  bool _loading = false;

  String _typeCulture = 'Tomate';
  String _typeSol = 'limoneux';

  final List<String> _cultures = [
    'Tomate', 'Pomme de terre', 'Olivier',
    'Orge', 'Blé', 'Piment', 'Vigne', 'Maïs'
  ];

  final List<String> _sols = [
    'limoneux', 'sableux', 'argileux', 'calcaire'
  ];

  @override
  void dispose() {
    _nomController.dispose();
    _superficieController.dispose();
    _regionController.dispose();
    super.dispose();
  }

  String _t(String fr, String ar) =>
      widget.language == 'FR' ? fr : ar;

  // ── Ajouter la parcelle ──────────────────────────────────────────
  Future<void> _ajouterParcelle() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final result = await ApiService.ajouterParcelle({
        'nom': _nomController.text.trim(),
        'superficie': double.parse(_superficieController.text.trim()),
        'typeCulture': _typeCulture,
        'typeSol': _typeSol,
        'localisation': {'region': _regionController.text.trim()},
      });

      if (result != null && mounted) {
        // ── Sauvegarder l'id de la parcelle ─────────────────────
        final prefs = await SharedPreferences.getInstance();
        final parcelleId = result['parcelle']?['_id'] ?? '';
        await prefs.setString('parcelle_id', parcelleId);

        // ── Configurer le capteur avec l'id de la parcelle ──────
        if (widget.deviceId != null && widget.deviceId!.isNotEmpty) {
          await ApiService.configurerCapteur(
            deviceId: widget.deviceId!,
            parcelleId: parcelleId,
          );
        }

        // ── Naviguer vers Dashboard ──────────────────────────────
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardScreen(language: widget.language)),
          (route) => false,
        );

      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_t(
              '❌ Erreur lors de l\'ajout. Réessayez.',
              '❌ خطأ في الإضافة. حاول مجدداً.')),
            backgroundColor: Colors.red.shade400,
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('❌ ${e.toString()}'),
          backgroundColor: Colors.red.shade400,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection:
          widget.language == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2D5016),
          automaticallyImplyLeading: false,
          title: Text(
            _t('Ma première parcelle', 'قطعتي الأولى'),
            style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold)),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Bannière d'information ─────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D5016).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF2D5016).withOpacity(0.25))),
                  child: Row(children: [
                    const Text('🌱', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('Configurez votre parcelle', 'قم بإعداد قطعتك'),
                          style: GoogleFonts.poppins(
                            fontSize: 14, fontWeight: FontWeight.bold,
                            color: const Color(0xFF2D5016))),
                        Text(
                          _t(
                            'L\'ESP32-C6 associera automatiquement\nles mesures à cette parcelle.',
                            'سيربط ESP32-C6 القياسات تلقائياً\nبهذه القطعة.'),
                          style: GoogleFonts.poppins(
                            fontSize: 10, color: Colors.grey.shade600,
                            height: 1.4)),
                      ])),
                  ]),
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 24),

                // ── Nom ────────────────────────────────────────
                _buildLabel('🏷️', _t('Nom de la parcelle', 'اسم القطعة')),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nomController,
                  decoration: _inputDecoration(
                    hint: _t('Ex: Parcelle Nord', 'مثال: القطعة الشمالية'),
                    icon: Icons.landscape_outlined),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? _t('Champ obligatoire', 'حقل مطلوب') : null,
                ).animate().fadeIn(delay: 150.ms),

                const SizedBox(height: 20),

                // ── Superficie ─────────────────────────────────
                _buildLabel('📏', _t('Superficie (ha)', 'المساحة (هكتار)')),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _superficieController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true),
                  decoration: _inputDecoration(
                    hint: _t('Ex: 2.5', 'مثال: 2.5'),
                    icon: Icons.straighten_outlined),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty)
                      return _t('Champ obligatoire', 'حقل مطلوب');
                    if (double.tryParse(v) == null)
                      return _t('Nombre invalide', 'رقم غير صالح');
                    return null;
                  },
                ).animate().fadeIn(delay: 200.ms),

                const SizedBox(height: 20),

                // ── Région ─────────────────────────────────────
                _buildLabel('📍', _t('Région', 'المنطقة')),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _regionController,
                  decoration: _inputDecoration(
                    hint: _t('Ex: Jendouba', 'مثال: جندوبة'),
                    icon: Icons.location_on_outlined),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? _t('Champ obligatoire', 'حقل مطلوب') : null,
                ).animate().fadeIn(delay: 250.ms),

                const SizedBox(height: 20),

                // ── Type de culture ────────────────────────────
                _buildLabel('🌾', _t('Type de culture', 'نوع المحصول')),
                const SizedBox(height: 8),
                _buildDropdown(
                  value: _typeCulture,
                  items: _cultures,
                  onChanged: (v) => setState(() => _typeCulture = v!),
                  delay: 300,
                ),

                const SizedBox(height: 20),

                // ── Type de sol ────────────────────────────────
                _buildLabel('🌍', _t('Type de sol', 'نوع التربة')),
                const SizedBox(height: 8),
                _buildDropdown(
                  value: _typeSol,
                  items: _sols,
                  onChanged: (v) => setState(() => _typeSol = v!),
                  delay: 350,
                ),

                const SizedBox(height: 36),

                // ── Bouton Enregistrer ─────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _ajouterParcelle,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D5016),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                      elevation: 4),
                    child: _loading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_circle_outline,
                                color: Colors.white),
                              const SizedBox(width: 10),
                              Text(
                                _t('Enregistrer et accéder au Dashboard',
                                   'حفظ والذهاب إلى لوحة التحكم'),
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13)),
                            ]),
                  ),
                ).animate().fadeIn(delay: 400.ms),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String emoji, String text) {
    return Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 16)),
      const SizedBox(width: 8),
      Text(text, style: GoogleFonts.poppins(
        fontSize: 14, fontWeight: FontWeight.w600,
        color: const Color(0xFF2D5016))),
    ]);
  }

  InputDecoration _inputDecoration({
    required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        color: Colors.grey.shade400, fontSize: 13),
      prefixIcon: Icon(icon, color: const Color(0xFF6B8F3E), size: 20),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFC8A96E), width: 1)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2D5016), width: 2)),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.red, width: 1)),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
    required int delay,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC8A96E))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF2D5016)),
          items: items.map((item) => DropdownMenuItem(
            value: item,
            child: Text(item, style: GoogleFonts.poppins(
              fontSize: 13, color: const Color(0xFF2D5016))))).toList(),
          onChanged: onChanged,
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: delay));
  }
}