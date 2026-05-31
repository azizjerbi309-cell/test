import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : donnees_agricoles_screen.dart
// RÔLE    : Affiche les données agricoles d'une parcelle :
//           - Dernière mesure (humidité, température, luminosité)
//           - Historique des mesures depuis MongoDB
//           - Graphiques d'évolution
//           - Formulaire ajout mesure manuelle (optionnel)
//           - Génération rapport PDF téléchargeable
// ═══════════════════════════════════════════════════════════════════════

class DonneesAgricolesScreen extends StatefulWidget {
  final String language;
  final String? parcelleId;   // ID MongoDB de la parcelle
  final String? parcelleName; // Nom de la parcelle pour l'affichage
  const DonneesAgricolesScreen({
    super.key,
    this.language = 'FR',
    this.parcelleId,
    this.parcelleName,
  });

  @override
  State<DonneesAgricolesScreen> createState() => _DonneesAgricolesScreenState();
}

class _DonneesAgricolesScreenState extends State<DonneesAgricolesScreen>
    with TickerProviderStateMixin {
  late String _lang;

  // Animation pulse pour les cartes données actuelles
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Mesures chargées depuis MongoDB via le backend
  List<Map<String, dynamic>> _mesures = [];
  bool _isLoading = false;
  bool _isSaving = false;

  // Contrôleurs formulaire ajout mesure manuelle
  final _humiditeController    = TextEditingController();
  final _temperatureController = TextEditingController();
  final _luminositeController  = TextEditingController();
  final _pHController          = TextEditingController();
  final _saliniteController    = TextEditingController();
  final _azoteController       = TextEditingController();
  final _phosphoreController   = TextEditingController();
  final _potassiumController   = TextEditingController();
  final _notesController       = TextEditingController();

  @override
  void initState() {
    super.initState();
    _lang = widget.language;

    // Initialise l'animation pulse (0.95 → 1.0 en boucle)
    _pulseController = AnimationController(
      vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    // Charge les mesures dès l'ouverture de l'écran
    _chargerMesures();
  }

  @override
  void dispose() {
    // Libère tous les contrôleurs pour éviter les fuites mémoire
    _pulseController.dispose();
    _humiditeController.dispose();
    _temperatureController.dispose();
    _luminositeController.dispose();
    _pHController.dispose();
    _saliniteController.dispose();
    _azoteController.dispose();
    _phosphoreController.dispose();
    _potassiumController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Fonction utilitaire bilingue FR/AR
  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  // ── Getter : retourne la première mesure (la plus récente) ────────────
  Map<String, dynamic>? get _derniereMesure =>
      _mesures.isNotEmpty ? _mesures.first : null;

  // ── Charge les mesures depuis le backend Node.js/MongoDB ──────────────
  Future<void> _chargerMesures() async {
    if (widget.parcelleId == null) return;
    setState(() => _isLoading = true);
    try {
      final headers = await ApiService.getHeaders();
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/mesures/parcelle/${widget.parcelleId}'),
        headers: headers,
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        setState(() {
          // Les mesures sont triées du plus récent au plus ancien côté backend
          _mesures = List<Map<String, dynamic>>.from(data['mesures']);
        });
      }
    } catch (e) {
      debugPrint('Erreur chargement mesures: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Enregistre une mesure manuelle ET génère le rapport ───────────────
  Future<void> _enregistrerMesure() async {
    if (widget.parcelleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('⚠️ Aucune parcelle sélectionnée', '⚠️ لم يتم اختيار قطعة')),
        backgroundColor: Colors.orange,
      ));
      return;
    }

    // Vérifie si au moins un champ est rempli pour enregistrer une mesure
    final bool aDesDonnees = _humiditeController.text.isNotEmpty ||
        _temperatureController.text.isNotEmpty ||
        _luminositeController.text.isNotEmpty;

    if (aDesDonnees) {
      // Si des données sont saisies → les enregistre dans MongoDB
      setState(() => _isSaving = true);
      try {
        final headers = await ApiService.getHeaders();
        final body = <String, dynamic>{
          'parcelleId': widget.parcelleId,
          'source': 'manuel', // Source = saisie manuelle par l'agriculteur
        };

        // Ajoute uniquement les champs remplis dans le body
        if (_humiditeController.text.isNotEmpty)
          body['humiditeSol'] = double.tryParse(_humiditeController.text) ?? 0;
        if (_temperatureController.text.isNotEmpty)
          body['temperature'] = double.tryParse(_temperatureController.text) ?? 0;
        if (_luminositeController.text.isNotEmpty)
          body['luminosite'] = double.tryParse(_luminositeController.text) ?? 0;
        if (_pHController.text.isNotEmpty)
          body['pH'] = double.tryParse(_pHController.text) ?? 0;
        if (_saliniteController.text.isNotEmpty)
          body['salinite'] = double.tryParse(_saliniteController.text) ?? 0;
        if (_azoteController.text.isNotEmpty)
          body['azote'] = double.tryParse(_azoteController.text) ?? 0;
        if (_phosphoreController.text.isNotEmpty)
          body['phosphore'] = double.tryParse(_phosphoreController.text) ?? 0;
        if (_potassiumController.text.isNotEmpty)
          body['potassium'] = double.tryParse(_potassiumController.text) ?? 0;
        if (_notesController.text.isNotEmpty)
          body['notes'] = _notesController.text;

        final response = await http.post(
          Uri.parse('${ApiService.baseUrl}/mesures'),
          headers: headers,
          body: jsonEncode(body),
        );
        final data = jsonDecode(response.body);

        if (response.statusCode == 201 && data['success'] == true) {
          // Vide les champs après enregistrement réussi
          _humiditeController.clear();
          _temperatureController.clear();
          _luminositeController.clear();
          _pHController.clear();
          _saliniteController.clear();
          _azoteController.clear();
          _phosphoreController.clear();
          _potassiumController.clear();
          _notesController.clear();
          // Recharge les mesures pour afficher la nouvelle mesure
          await _chargerMesures();
        }
      } catch (e) {
        debugPrint('Erreur enregistrement mesure: $e');
      } finally {
        setState(() => _isSaving = false);
      }
    }

    // Dans tous les cas (avec ou sans données saisies) → ouvre le rapport
    _genererRapport();
  }

  // ── Affiche le dialog rapport avec bouton téléchargement PDF ──────────
  void _genererRapport() {
    final derniere = _derniereMesure;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          const Text('📄', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 8),
          Text(_t('Rapport de parcelle', 'تقرير القطعة'),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016),
              fontSize: 16)),
        ]),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Infos de la parcelle
              _buildRapportSection('🌱 Parcelle', widget.parcelleName ?? '--'),
              _buildRapportSection('📅 Date rapport',
                '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}'),
              const Divider(),

              // Dernière mesure disponible
              Text(_t('📡 Dernière mesure', '📡 آخر قياس'),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold, color: const Color(0xFF2D5016))),
              const SizedBox(height: 8),
              if (derniere != null) ...[
                _buildRapportSection('💧 Humidité sol', '${derniere['humiditeSol'] ?? '--'}%'),
                _buildRapportSection('🌡 Température', '${derniere['temperature'] ?? '--'}°C'),
                _buildRapportSection('☀️ Luminosité', '${derniere['luminosite'] ?? '--'}%'),
                if (derniere['pH'] != null)
                  _buildRapportSection('⚗️ pH', '${derniere['pH']}'),
                if (derniere['salinite'] != null)
                  _buildRapportSection('🧂 Salinité', '${derniere['salinite']} dS/m'),
                if (derniere['azote'] != null)
                  _buildRapportSection('🌿 Azote', '${derniere['azote']} mg/kg'),
              ] else
                Text(_t('Aucune mesure disponible', 'لا توجد قياسات'),
                  style: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 12)),
              const Divider(),

              // Historique résumé (5 dernières mesures)
              Text(_t('📋 Historique (${_mesures.length} mesures)',
                '📋 السجل (${_mesures.length} قياسات)'),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold, color: const Color(0xFF2D5016))),
              const SizedBox(height: 8),
              if (_mesures.isEmpty)
                Text(_t('Aucune mesure enregistrée', 'لا توجد قياسات مسجلة'),
                  style: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 12))
              else
                ..._mesures.take(5).map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${_formatDate(m['dateMesure'] ?? '')} — '
                    '💧${m['humiditeSol'] ?? '--'}% '
                    '🌡${m['temperature'] ?? '--'}°C',
                    style: GoogleFonts.poppins(
                      fontSize: 11, color: Colors.grey.shade700)),
                )),
              const Divider(),

              // Recommandation automatique
              Text(_t('💡 Recommandation', '💡 التوصية'),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold, color: const Color(0xFF2D5016))),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D5016).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12)),
                child: Text(
                  _getRecommandation(derniere),
                  style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.grey.shade700, height: 1.5)),
              ),
            ],
          ),
        ),
        actions: [
          // Bouton fermer le dialog
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_t('Fermer', 'إغلاق'),
              style: GoogleFonts.poppins(color: Colors.grey))),

          // Bouton télécharger PDF — génère le vrai PDF
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context); // Ferme le dialog avant de générer le PDF
              await _telechargerPDF(); // Lance la génération et l'impression PDF
            },
            icon: const Icon(Icons.download, color: Colors.white, size: 16),
            label: Text(_t('⬇ Télécharger PDF', '⬇ تحميل PDF'),
              style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D5016),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
          ),
        ],
      ),
    );
  }

  // ── Génère le PDF et l'affiche pour téléchargement ────────────────────
  Future<void> _telechargerPDF() async {
    final derniere = _derniereMesure;
    final doc = pw.Document(); // Crée un nouveau document PDF

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4, // Format A4 standard
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [

          // ── EN-TÊTE VERT ──────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('2D5016'),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12))),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('AGRI TN SMART',
                  style: pw.TextStyle(
                    color: PdfColors.white, fontSize: 22,
                    fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text('Rapport de données agricoles',
                  style: pw.TextStyle(color: PdfColors.white, fontSize: 14)),
              ])),
          pw.SizedBox(height: 20),

          // ── INFOS PARCELLE ────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColor.fromHex('C8A96E')),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Informations de la parcelle',
                  style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('2D5016'))),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColor.fromHex('C8A96E')),
                pw.SizedBox(height: 8),
                _pdfRow('Nom de la parcelle', widget.parcelleName ?? '--'),
                _pdfRow('Date du rapport',
                  '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}'),
                _pdfRow('Nombre de mesures', '${_mesures.length} mesures'),
              ])),
          pw.SizedBox(height: 16),

          // ── DERNIÈRE MESURE ───────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColor.fromHex('1565C0')),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Dernière mesure enregistrée',
                  style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('1565C0'))),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColor.fromHex('1565C0')),
                pw.SizedBox(height: 8),
                if (derniere != null) ...[
                  _pdfRow('Date mesure', _formatDate(derniere['dateMesure'] ?? '')),
                  _pdfRow('Humidité du sol', '${derniere['humiditeSol'] ?? '--'} %'),
                  _pdfRow('Température', '${derniere['temperature'] ?? '--'} °C'),
                  _pdfRow('Luminosité', '${derniere['luminosite'] ?? '--'} %'),
                  if (derniere['pH'] != null)
                    _pdfRow('pH du sol', '${derniere['pH']}'),
                  if (derniere['salinite'] != null)
                    _pdfRow('Salinité', '${derniere['salinite']} dS/m'),
                  if (derniere['azote'] != null)
                    _pdfRow('Azote', '${derniere['azote']} mg/kg'),
                  if (derniere['phosphore'] != null)
                    _pdfRow('Phosphore', '${derniere['phosphore']} mg/kg'),
                  if (derniere['potassium'] != null)
                    _pdfRow('Potassium', '${derniere['potassium']} mg/kg'),
                ] else
                  pw.Text('Aucune mesure disponible',
                    style: pw.TextStyle(color: PdfColors.grey)),
              ])),
          pw.SizedBox(height: 16),

          // ── HISTORIQUE TABLEAU ────────────────────────────────────
          if (_mesures.isNotEmpty) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColor.fromHex('6B8F3E')),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Historique des mesures',
                    style: pw.TextStyle(
                      fontSize: 14, fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('6B8F3E'))),
                  pw.SizedBox(height: 8),
                  pw.Divider(color: PdfColor.fromHex('6B8F3E')),
                  pw.SizedBox(height: 8),
                  // En-tête tableau
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8, vertical: 6),
                    color: PdfColor.fromHex('2D5016'),
                    child: pw.Row(children: [
                      pw.Expanded(flex: 3, child: pw.Text('Date',
                        style: pw.TextStyle(color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      pw.Expanded(child: pw.Text('Hum%',
                        style: pw.TextStyle(color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      pw.Expanded(child: pw.Text('Temp C',
                        style: pw.TextStyle(color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold, fontSize: 10))),
                      pw.Expanded(child: pw.Text('Lum%',
                        style: pw.TextStyle(color: PdfColors.white,
                          fontWeight: pw.FontWeight.bold, fontSize: 10))),
                    ])),
                  // Lignes du tableau (max 10 mesures)
                  ..._mesures.take(10).toList().asMap().entries.map((entry) {
                    final i = entry.key;
                    final m = entry.value;
                    return pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8, vertical: 5),
                      color: i % 2 == 0
                          ? PdfColor.fromHex('F5F0E8')
                          : PdfColors.white,
                      child: pw.Row(children: [
                        pw.Expanded(flex: 3, child: pw.Text(
                          _formatDate(m['dateMesure'] ?? ''),
                          style: const pw.TextStyle(fontSize: 9))),
                        pw.Expanded(child: pw.Text(
                          '${m['humiditeSol'] ?? '--'}',
                          style: const pw.TextStyle(fontSize: 9))),
                        pw.Expanded(child: pw.Text(
                          '${m['temperature'] ?? '--'}',
                          style: const pw.TextStyle(fontSize: 9))),
                        pw.Expanded(child: pw.Text(
                          '${m['luminosite'] ?? '--'}',
                          style: const pw.TextStyle(fontSize: 9))),
                      ]));
                  }),
                ])),
            pw.SizedBox(height: 16),
          ],

          // ── RECOMMANDATION ────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('F5F0E8'),
              border: pw.Border.all(color: PdfColor.fromHex('2D5016')),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Recommandation',
                  style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('2D5016'))),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColor.fromHex('2D5016')),
                pw.SizedBox(height: 8),
                // Supprime les emojis car le PDF ne les supporte pas
                pw.Text(
                  _getRecommandation(derniere)
                    .replaceAll('🚨', '[URGENT] ')
                    .replaceAll('⚠️', '[ATTENTION] ')
                    .replaceAll('✅', '[OK] ')
                    .replaceAll('🌡', '')
                    .replaceAll('⚗️', '')
                    .trim(),
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: PdfColor.fromHex('333333'),
                    lineSpacing: 4)),
              ])),
          pw.SizedBox(height: 20),

          // ── PIED DE PAGE ──────────────────────────────────────────
          pw.Center(
            child: pw.Text(
              'Agri TN Smart — Rapport genere le ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
              style: pw.TextStyle(
                fontSize: 10, color: PdfColors.grey,
                fontStyle: pw.FontStyle.italic))),
        ],
      ),
    );

    // Ouvre le dialog d'impression/téléchargement natif du système
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'rapport_${widget.parcelleName ?? 'parcelle'}_${DateTime.now().day}-${DateTime.now().month}-${DateTime.now().year}.pdf',
    );
  }

  // ── Widget ligne du rapport PDF ───────────────────────────────────────
  pw.Widget _pdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
            style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
          pw.Text(value,
            style: pw.TextStyle(
              fontSize: 11, fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('2D5016'))),
        ]));
  }

  // ── Widget ligne rapport Flutter (dialog) ─────────────────────────────
  Widget _buildRapportSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.poppins(
            fontSize: 12, color: Colors.grey.shade600)),
          Text(value, style: GoogleFonts.poppins(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: const Color(0xFF2D5016))),
        ]));
  }

  // ── Génère la recommandation selon les valeurs ────────────────────────
  String _getRecommandation(Map<String, dynamic>? m) {
    if (m == null) return _t(
      'Aucune donnée disponible. Ajoutez une mesure pour obtenir des recommandations.',
      'لا توجد بيانات. أضف قياساً للحصول على توصيات.');

    final humidite = (m['humiditeSol'] ?? 50).toDouble();
    final temp     = (m['temperature'] ?? 25).toDouble();
    final pH       = (m['pH'] ?? 7.0).toDouble();

    if (humidite < 25) return _t(
      '🚨 Irrigation urgente ! Le taux d\'humidité (${humidite.toStringAsFixed(0)}%) est critique. Irriguer immédiatement.',
      '🚨 ري عاجل ! نسبة الرطوبة (${humidite.toStringAsFixed(0)}%) حرجة. يجب الري فوراً.');
    if (humidite < 40) return _t(
      '⚠️ Irrigation recommandée. L\'humidité (${humidite.toStringAsFixed(0)}%) est en dessous du seuil optimal.',
      '⚠️ يُنصح بالري. الرطوبة (${humidite.toStringAsFixed(0)}%) أقل من المستوى الأمثل.');
    if (temp > 40) return _t(
      '🌡 Stress thermique détecté (${temp.toStringAsFixed(0)}°C). Ombrager les cultures et augmenter l\'irrigation.',
      '🌡 إجهاد حراري (${temp.toStringAsFixed(0)}°C). قم بالتظليل وزيادة الري.');
    if (pH < 5.5) return _t(
      '⚗️ Sol trop acide (pH ${pH.toStringAsFixed(1)}). Ajouter de la chaux agricole.',
      '⚗️ التربة حمضية جداً (pH ${pH.toStringAsFixed(1)}). أضف الجير الزراعي.');
    if (pH > 8.0) return _t(
      '⚗️ Sol trop alcalin (pH ${pH.toStringAsFixed(1)}). Acidifier le sol.',
      '⚗️ التربة قلوية جداً (pH ${pH.toStringAsFixed(1)}). قم بتحميض التربة.');

    return _t(
      '✅ Conditions optimales ! Humidité ${humidite.toStringAsFixed(0)}%, Température ${temp.toStringAsFixed(0)}°C. Continuez le suivi régulier.',
      '✅ ظروف مثالية ! الرطوبة ${humidite.toStringAsFixed(0)}%، الحرارة ${temp.toStringAsFixed(0)}°C. استمر في المتابعة المنتظمة.');
  }

  // ── Formate la date ISO en format lisible ─────────────────────────────
  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr).toLocal();
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) { return '--'; }
  }

  // ── Retourne la couleur selon le niveau ───────────────────────────────
  Color _getNiveauColor(String niveau) {
    switch (niveau) {
      case 'normal':   return const Color(0xFF6B8F3E);
      case 'moyen':    return Colors.orange.shade400;
      case 'critique': return Colors.red.shade400;
      default:         return Colors.grey;
    }
  }

  // ── Retourne le label niveau bilingue ─────────────────────────────────
  String _getNiveauLabel(String niveau) {
    switch (niveau) {
      case 'normal':   return _t('🟢 Normal',   '🟢 طبيعي');
      case 'moyen':    return _t('🟡 Moyen',    '🟡 متوسط');
      case 'critique': return _t('🔴 Critique', '🔴 حرج');
      default: return '--';
    }
  }

  // ── Calcule le niveau selon le type et la valeur ──────────────────────
  String _calculerNiveau(String type, double valeur) {
    switch (type) {
      case 'humidite':
        if (valeur >= 50) return 'normal';
        if (valeur >= 30) return 'moyen';
        return 'critique';
      case 'temperature':
        if (valeur <= 30) return 'normal';
        if (valeur <= 35) return 'moyen';
        return 'critique';
      case 'luminosite':
        if (valeur >= 60) return 'normal';
        if (valeur >= 40) return 'moyen';
        return 'critique';
      default: return 'normal';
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
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_t('📊 Données Agricoles', '📊 البيانات الزراعية'),
                style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              if (widget.parcelleName != null)
                Text(widget.parcelleName!,
                  style: GoogleFonts.poppins(color: Colors.white60, fontSize: 11)),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _chargerMesures,
              tooltip: _t('Actualiser', 'تحديث')),
            _langButton('FR'),
            const SizedBox(width: 4),
            _langButton('AR'),
            const SizedBox(width: 8),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(
                color: Color(0xFF2D5016)))
            : RefreshIndicator(
                onRefresh: _chargerMesures,
                color: const Color(0xFF2D5016),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avertissement si aucune parcelle sélectionnée
                      if (widget.parcelleId == null)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.shade200)),
                          child: Row(children: [
                            Icon(Icons.warning_amber, color: Colors.orange.shade600),
                            const SizedBox(width: 8),
                            Text(_t(
                              'Sélectionnez une parcelle pour voir ses données',
                              'اختر قطعة لعرض بياناتها'),
                              style: GoogleFonts.poppins(fontSize: 12)),
                          ])),
                      const SizedBox(height: 16),
                      _buildDonneesActuelles(),
                      const SizedBox(height: 20),
                      // Graphiques uniquement si au moins 2 mesures
                      if (_mesures.length >= 2) ...[
                        _buildGraphiqueHumidite(),
                        const SizedBox(height: 16),
                        _buildGraphiqueTemperature(),
                        const SizedBox(height: 20),
                      ],
                      _buildHistorique(),
                      const SizedBox(height: 20),
                      _buildAjoutDonnees(),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // ── Cartes données actuelles (dernière mesure) ────────────────────────
  Widget _buildDonneesActuelles() {
    final m = _derniereMesure;
    final donnees = [
      {
        'icon': '💧',
        'label': _t('Humidité sol', 'رطوبة التربة'),
        'valeur': m != null ? (m['humiditeSol'] ?? 0).toDouble() : 0.0,
        'unite': '%',
        'type': 'humidite',
        'color': const Color(0xFF1565C0),
      },
      {
        'icon': '🌡',
        'label': _t('Température', 'درجة الحرارة'),
        'valeur': m != null ? (m['temperature'] ?? 0).toDouble() : 0.0,
        'unite': '°C',
        'type': 'temperature',
        'color': const Color(0xFFFF8C00),
      },
      {
        'icon': '☀️',
        'label': _t('Luminosité', 'الإضاءة'),
        'valeur': m != null ? (m['luminosite'] ?? 0).toDouble() : 0.0,
        'unite': '%',
        'type': 'luminosite',
        'color': const Color(0xFFC8A96E),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_t('📡 Dernière mesure', '📡 آخر قياس'),
              style: GoogleFonts.poppins(
                fontSize: 18, fontWeight: FontWeight.bold,
                color: const Color(0xFF2D5016))),
            if (m != null)
              Text(_formatDate(m['dateMesure'] ?? ''),
                style: GoogleFonts.poppins(
                  fontSize: 10, color: Colors.grey.shade500)),
          ],
        ),
        const SizedBox(height: 12),
        // Message si aucune mesure, sinon affiche les 3 cartes
        m == null
            ? Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Center(child: Text(
                  _t('Aucune mesure — ajoutez votre première mesure ci-dessous',
                    'لا توجد قياسات — أضف قياسك الأول أدناه'),
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade400, fontSize: 13),
                  textAlign: TextAlign.center)))
            : Row(
                children: donnees.asMap().entries.map((entry) {
                  final index = entry.key;
                  final d    = entry.value;
                  final niveau = _calculerNiveau(
                    d['type'] as String, d['valeur'] as double);
                  return Expanded(
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) => Transform.scale(
                        scale: _pulseAnimation.value,
                        child: Container(
                          margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _getNiveauColor(niveau).withOpacity(0.3),
                              width: 2),
                            boxShadow: [BoxShadow(
                              color: (d['color'] as Color).withOpacity(0.15),
                              blurRadius: 10, offset: const Offset(0, 4))]),
                          child: Column(children: [
                            Text(d['icon'] as String,
                              style: const TextStyle(fontSize: 28)),
                            const SizedBox(height: 6),
                            Text(
                              '${(d['valeur'] as double).toStringAsFixed(0)}${d['unite']}',
                              style: GoogleFonts.poppins(
                                fontSize: 18, fontWeight: FontWeight.bold,
                                color: d['color'] as Color)),
                            Text(d['label'] as String,
                              style: GoogleFonts.poppins(
                                fontSize: 9, color: Colors.grey.shade500),
                              textAlign: TextAlign.center),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getNiveauColor(niveau).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10)),
                              child: Text(_getNiveauLabel(niveau),
                                style: GoogleFonts.poppins(
                                  fontSize: 8, fontWeight: FontWeight.w600,
                                  color: _getNiveauColor(niveau)))),
                          ]),
                        ),
                      ),
                    ).animate().fadeIn(
                      delay: Duration(milliseconds: 200 + index * 100)).scale(),
                  );
                }).toList(),
              ),
      ],
    );
  }

  // ── Graphique évolution humidité (Line Chart) ─────────────────────────
  Widget _buildGraphiqueHumidite() {
    // Inverse la liste pour afficher du plus ancien au plus récent sur le graphique
    final spots = _mesures.reversed.toList().asMap().entries.map((e) =>
      FlSpot(e.key.toDouble(), (e.value['humiditeSol'] ?? 0).toDouble())).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_t('💧 Évolution humidité du sol', '💧 تطور رطوبة التربة'),
            style: GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016))),
          const SizedBox(height: 16),
          SizedBox(height: 160,
            child: LineChart(LineChartData(
              minY: 0, maxY: 100,
              gridData: FlGridData(show: true, drawVerticalLine: false,
                getDrawingHorizontalLine: (v) => FlLine(
                  color: Colors.grey.shade100, strokeWidth: 1)),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 35,
                  getTitlesWidget: (v, m) => Text('${v.toInt()}%',
                    style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey)))),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false))),
              borderData: FlBorderData(show: false),
              lineBarsData: [LineChartBarData(
                spots: spots, isCurved: true,
                color: const Color(0xFF1565C0), barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(show: true,
                  getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                    radius: 4, color: const Color(0xFF1565C0),
                    strokeWidth: 2, strokeColor: Colors.white)),
                belowBarData: BarAreaData(show: true,
                  color: const Color(0xFF1565C0).withOpacity(0.1)))],
            ))),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms);
  }

  // ── Graphique température par mesure (Bar Chart) ──────────────────────
  Widget _buildGraphiqueTemperature() {
    final barGroups = _mesures.reversed.toList().asMap().entries.map((e) =>
      BarChartGroupData(x: e.key, barRods: [
        BarChartRodData(
          toY: (e.value['temperature'] ?? 0).toDouble(),
          gradient: const LinearGradient(
            colors: [Color(0xFFFF8C00), Color(0xFFFFD700)],
            begin: Alignment.bottomCenter, end: Alignment.topCenter),
          width: 14,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4), topRight: Radius.circular(4))),
      ])).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_t('🌡 Température par mesure', '🌡 درجة الحرارة لكل قياس'),
            style: GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016))),
          const SizedBox(height: 16),
          SizedBox(height: 160,
            child: BarChart(BarChartData(
              maxY: 50,
              gridData: FlGridData(show: true, drawVerticalLine: false,
                getDrawingHorizontalLine: (v) => FlLine(
                  color: Colors.grey.shade100, strokeWidth: 1)),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(
                  showTitles: true, reservedSize: 35,
                  getTitlesWidget: (v, m) => Text('${v.toInt()}°',
                    style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey)))),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false))),
              borderData: FlBorderData(show: false),
              barGroups: barGroups))),
        ],
      ),
    ).animate().fadeIn(delay: 500.ms);
  }

  // ── Tableau historique des mesures ────────────────────────────────────
  Widget _buildHistorique() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('📋', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(_t('Historique des mesures', 'سجل القياسات'),
              style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.bold,
                color: const Color(0xFF2D5016))),
            const Spacer(),
            Text('${_mesures.length} ${_t('mesures', 'قياسات')}',
              style: GoogleFonts.poppins(
                fontSize: 11, color: Colors.grey.shade500)),
          ]),
          const SizedBox(height: 16),
          // En-tête du tableau
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF2D5016),
              borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Expanded(child: Text(_t('Date', 'التاريخ'),
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
              Expanded(child: Text('💧%',
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center)),
              Expanded(child: Text('🌡°C',
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center)),
              Expanded(child: Text('☀️%',
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center)),
            ]),
          ),
          const SizedBox(height: 8),
          // Lignes du tableau
          if (_mesures.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(child: Text(
                _t('Aucune mesure enregistrée', 'لا توجد قياسات مسجلة'),
                style: GoogleFonts.poppins(
                  color: Colors.grey.shade400, fontSize: 12))))
          else
            ..._mesures.take(10).toList().asMap().entries.map((entry) {
              final index = entry.key;
              final m     = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: index % 2 == 0
                      ? const Color(0xFF2D5016).withOpacity(0.03)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Expanded(child: Text(
                    _formatDate(m['dateMesure'] ?? ''),
                    style: GoogleFonts.poppins(
                      fontSize: 9, color: Colors.grey.shade600))),
                  Expanded(child: Text(
                    '${m['humiditeSol'] ?? '--'}%',
                    style: GoogleFonts.poppins(
                      fontSize: 11, color: const Color(0xFF1565C0),
                      fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center)),
                  Expanded(child: Text(
                    '${m['temperature'] ?? '--'}°',
                    style: GoogleFonts.poppins(
                      fontSize: 11, color: const Color(0xFFFF8C00),
                      fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center)),
                  Expanded(child: Text(
                    '${m['luminosite'] ?? '--'}%',
                    style: GoogleFonts.poppins(
                      fontSize: 11, color: const Color(0xFFC8A96E),
                      fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center)),
                ]),
              ).animate().fadeIn(delay: Duration(milliseconds: 60 * index));
            }),
        ],
      ),
    ).animate().fadeIn(delay: 600.ms);
  }

  // ── Formulaire ajout mesure manuelle (optionnel) ──────────────────────
  Widget _buildAjoutDonnees() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('➕', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(_t('Ajouter une mesure (optionnel)', 'إضافة قياس (اختياري)'),
              style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.bold,
                color: const Color(0xFF2D5016))),
          ]),
          const SizedBox(height: 4),
          Text(_t(
            'Remplissez si vous avez des données. Sinon, cliquez directement sur Rapport.',
            'أدخل البيانات إن وجدت. وإلا اضغط مباشرة على التقرير.'),
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade400)),
          const SizedBox(height: 16),

          // Ligne 1 : Humidité + Température
          Row(children: [
            Expanded(child: _buildFormField(
              controller: _humiditeController,
              label: _t('💧 Humidité (%)', '💧 الرطوبة (%)'),
              hint: 'Ex: 45')),
            const SizedBox(width: 12),
            Expanded(child: _buildFormField(
              controller: _temperatureController,
              label: _t('🌡 Temp (°C)', '🌡 الحرارة (°C)'),
              hint: 'Ex: 28')),
          ]),
          const SizedBox(height: 12),
          // Ligne 2 : Luminosité + pH
          Row(children: [
            Expanded(child: _buildFormField(
              controller: _luminositeController,
              label: _t('☀️ Luminosité (%)', '☀️ الإضاءة (%)'),
              hint: 'Ex: 70')),
            const SizedBox(width: 12),
            Expanded(child: _buildFormField(
              controller: _pHController,
              label: _t('⚗️ pH', '⚗️ pH'),
              hint: 'Ex: 6.5')),
          ]),
          const SizedBox(height: 12),
          // Ligne 3 : Salinité + Azote
          Row(children: [
            Expanded(child: _buildFormField(
              controller: _saliniteController,
              label: _t('🧂 Salinité (dS/m)', '🧂 الملوحة'),
              hint: 'Ex: 0.8')),
            const SizedBox(width: 12),
            Expanded(child: _buildFormField(
              controller: _azoteController,
              label: _t('🌿 Azote (mg/kg)', '🌿 الأزوت'),
              hint: 'Ex: 50')),
          ]),
          const SizedBox(height: 12),
          // Ligne 4 : Phosphore + Potassium
          Row(children: [
            Expanded(child: _buildFormField(
              controller: _phosphoreController,
              label: _t('🔵 Phosphore', '🔵 الفوسفور'),
              hint: 'Ex: 20')),
            const SizedBox(width: 12),
            Expanded(child: _buildFormField(
              controller: _potassiumController,
              label: _t('🟤 Potassium', '🟤 البوتاسيوم'),
              hint: 'Ex: 100')),
              const SizedBox(width: 12),
            Expanded(child: _buildFormField(
              controller: _potassiumController,
              label: _t('🟤 TEST', '🟤 البوتاسيوم'),
              hint: 'Ex: 100')),
          ]),
          const SizedBox(height: 12),
          // Notes optionnelles
          _buildFormField(
            controller: _notesController,
            label: _t('📝 Notes (optionnel)', '📝 ملاحظات'),
            hint: _t('Ex: Mesure après arrosage', 'مثال: قياس بعد السقي'),
            maxLines: 2),
          const SizedBox(height: 20),

          // Bouton principal : enregistre les données si remplies + ouvre rapport
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _enregistrerMesure,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf_outlined, color: Colors.white),
              label: Text(
                _isSaving
                    ? _t('Chargement...', 'جار التحميل...')
                    : _t('📄 Générer le rapport', '📄 إنشاء التقرير'),
                style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D5016),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 700.ms);
  }

  // ── Champ formulaire réutilisable ─────────────────────────────────────
  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: maxLines == 1
          ? TextInputType.number
          : TextInputType.multiline,
      maxLines: maxLines,
      style: GoogleFonts.poppins(color: const Color(0xFF2D5016)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: GoogleFonts.poppins(
          color: const Color(0xFF6B8F3E), fontSize: 11),
        hintStyle: GoogleFonts.poppins(
          color: Colors.grey.shade300, fontSize: 11),
        filled: true,
        fillColor: const Color(0xFFF5F0E8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFC8A96E), width: 1)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2D5016), width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  // ── Bouton langue FR/AR ───────────────────────────────────────────────
  Widget _langButton(String lang) {
    final isSelected = _lang == lang;
    return GestureDetector(
      onTap: () => setState(() => _lang = lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFC8A96E) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC8A96E))),
        child: Text(lang,
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }
}