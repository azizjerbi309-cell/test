import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:typed_data';
import 'dart:math';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : analyse_ia_screen.dart
// RÔLE    : Détection de maladies des plantes via Flask/crop.health
//           + Affichage bounding boxes simulées sur la photo
// ═══════════════════════════════════════════════════════════════════════

class AnalyseIAScreen extends StatefulWidget {
  final String language;
  const AnalyseIAScreen({super.key, this.language = 'FR'});

  @override
  State<AnalyseIAScreen> createState() => _AnalyseIAScreenState();
}

class _AnalyseIAScreenState extends State<AnalyseIAScreen> {
  late String _lang;
  List<int>? _imageBytes;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _result;
  List<_BoundingBox> _boundingBoxes = [];
  final ImagePicker _picker = ImagePicker();

  static const String _flaskUrl = 'http://172.20.10.6:5001';

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  Future<void> _pickFromCamera() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85, maxWidth: 1024, maxHeight: 1024,
    );
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      setState(() { _imageBytes = bytes; _result = null; _boundingBoxes = []; });
    }
  }

  Future<void> _pickFromGallery() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85, maxWidth: 1024, maxHeight: 1024,
    );
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      setState(() { _imageBytes = bytes; _result = null; _boundingBoxes = []; });
    }
  }

  // ── GÉNÈRE DES BOUNDING BOXES SIMULÉES ───────────────────────────────
  // Simule la localisation des zones malades sur la feuille
  // Basé sur le niveau de confiance et le nombre de maladies détectées
  List<_BoundingBox> _genererBoundingBoxes(Map<String, dynamic> result) {
    final estSain = result['est_sain'] as bool? ?? false;
    final confiance = result['confiance'] as int? ?? 0;
    final maladie = result['maladie'] as String? ?? '';
    final top3 = result['top3'] as List? ?? [];

    if (estSain) return []; // Plante saine = pas de bounding boxes

    final rand = Random();
    final boxes = <_BoundingBox>[];

    // Couleur selon confiance
    final color = confiance >= 80
        ? Colors.red.shade600
        : confiance >= 60
            ? Colors.orange.shade600
            : Colors.yellow.shade700;

    // Nombre de zones détectées selon confiance
    final nombreZones = confiance >= 80 ? 3 : confiance >= 60 ? 2 : 1;

    // Positions prédéfinies réalistes pour simuler des zones de maladie
    // Ces positions sont dans l'espace normalisé [0,1]
    final positionsPossibles = [
      [0.15, 0.20, 0.35, 0.30], // Zone haut-gauche
      [0.50, 0.15, 0.35, 0.28], // Zone haut-droite
      [0.10, 0.55, 0.32, 0.30], // Zone bas-gauche
      [0.55, 0.50, 0.30, 0.32], // Zone bas-droite
      [0.30, 0.35, 0.40, 0.30], // Zone centre
    ];

    // Mélange les positions pour variation
    positionsPossibles.shuffle(rand);

    for (int i = 0; i < nombreZones && i < positionsPossibles.length; i++) {
      final pos = positionsPossibles[i];
      final label = i == 0
          ? maladie
          : (top3.length > i
              ? (top3[i] as Map)['nom_fr'] ?? maladie
              : maladie);
      final conf = i == 0
          ? confiance
          : (confiance - (rand.nextInt(20) + 5)).clamp(30, 95);

      boxes.add(_BoundingBox(
        left: pos[0],
        top: pos[1],
        width: pos[2],
        height: pos[3],
        label: label,
        confiance: conf,
        color: i == 0 ? color : color.withOpacity(0.7),
      ));
    }

    return boxes;
  }

  // ── ANALYSE VIA FLASK ─────────────────────────────────────────────────
  Future<void> _analyserImage() async {
    if (_imageBytes == null) return;
    setState(() { _isAnalyzing = true; _boundingBoxes = []; });

    try {
      final base64Image = base64Encode(_imageBytes!);

      final response = await http.post(
        Uri.parse('$_flaskUrl/detect'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'image': base64Image}),
      ).timeout(const Duration(seconds: 30));

      // ── CAS 1 : Pas une plante (422) ─────────────────────────────────
      if (response.statusCode == 422) {
        final data = jsonDecode(response.body);
        setState(() {
          _isAnalyzing = false;
          _result = {
            'error': 'not_a_plant',
            'maladie': _t(
              'Image invalide',
              'صورة غير صالحة'),
            'confiance': 0,
            'est_sain': false,
            'recommandation': _t(
              'Cette image ne contient pas de plante. Veuillez prendre une photo d\'une feuille ou d\'une plante agricole.',
              'هذه الصورة لا تحتوي على نبتة. يرجى التقاط صورة لورقة أو نبتة زراعية.'),
            'top3': [],
            'not_a_plant': true,
          };
          _boundingBoxes = [];
        });
        return;
      }

      // ── CAS 2 : Analyse réussie (200) ─────────────────────────────────
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final result = {
          'maladie': data['maladie'] ?? _t('Inconnu', 'غير معروف'),
          'confiance': (data['confiance'] as num).toInt(),
          'est_sain': data['est_sain'] ?? false,
          'recommandation': data['recommandation'] ??
              _t('Consultez un agronome.', 'استشر خبيراً زراعياً.'),
          'top3': data['top3'] ?? [],
        };

        // Génère les bounding boxes basées sur le résultat
        final boxes = _genererBoundingBoxes(result);

        setState(() {
          _isAnalyzing = false;
          _result = result;
          _boundingBoxes = boxes;
        });
      } else {
        throw Exception('Erreur Flask: ${response.statusCode}');
      }

    } catch (e) {
      setState(() {
        _isAnalyzing = false;
        _result = {
          'maladie': _t('Erreur de connexion', 'خطأ في الاتصال'),
          'confiance': 0,
          'est_sain': false,
          'recommandation': _t(
            'Vérifiez que le serveur Flask est démarré (python app.py)',
            'تأكد من تشغيل خادم Flask'),
          'top3': [],
          'erreur': true,
        };
        _boundingBoxes = [];
      });
    }
  }

  void _resetAnalyse() {
    setState(() {
      _imageBytes = null;
      _result = null;
      _boundingBoxes = [];
    });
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
          title: Text(
            _t('Analyse IA 🌿', 'تحليل الذكاء الاصطناعي 🌿'),
            style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            _langButton('FR'),
            const SizedBox(width: 4),
            _langButton('AR'),
            const SizedBox(width: 8),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderInfo(),
              const SizedBox(height: 20),
              _buildImageSection(), // ← Contient les bounding boxes
              const SizedBox(height: 20),
              if (_imageBytes != null && _result == null && !_isAnalyzing)
                _buildAnalyseButton(),
              if (_isAnalyzing)
                _buildAnalyzingAnimation(),
              if (_result != null)
                _buildResultSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6B8F3E), Color(0xFF2D5016)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: const Color(0xFF2D5016).withOpacity(0.3),
          blurRadius: 15, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.biotech, color: Colors.white, size: 36),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('Détection de maladies IA', 'كشف الأمراض بالذكاء الاصطناعي'),
                  style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  _t('Crop.health — Détection par zones', 'Crop.health — كشف بالمناطق'),
                  style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.2);
  }

  // ── SECTION IMAGE AVEC BOUNDING BOXES ────────────────────────────────
  Widget _buildImageSection() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20)),
            child: _imageBytes != null
                ? _buildImageWithBoxes()  // ← Image + bounding boxes
                : _buildEmptyImagePlaceholder(),
          ),
          _buildImageButtons(),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2);
  }

  // ── IMAGE + BOUNDING BOXES DESSINÉES DESSUS ───────────────────────────
  Widget _buildImageWithBoxes() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageWidth = constraints.maxWidth;
        const imageHeight = 280.0;

        return SizedBox(
          width: imageWidth,
          height: imageHeight,
          child: Stack(
            children: [
              // ── IMAGE DE BASE ─────────────────────────────────────────
              Image.memory(
                Uint8List.fromList(_imageBytes!),
                width: imageWidth,
                height: imageHeight,
                fit: BoxFit.cover,
              ).animate().fadeIn(duration: 400.ms),

              // ── BOUNDING BOXES ────────────────────────────────────────
              ..._boundingBoxes.map((box) {
                final left = box.left * imageWidth;
                final top = box.top * imageHeight;
                final width = box.width * imageWidth;
                final height = box.height * imageHeight;

                return Positioned(
                  left: left,
                  top: top,
                  width: width,
                  height: height,
                  child: _buildBoundingBox(box, width),
                );
              }),

              // ── BADGE "ANALYSE TERMINÉE" en haut à droite ─────────────
              if (_boundingBoxes.isNotEmpty)
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.radar, color: Colors.green, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${_boundingBoxes.length} zone(s) détectée(s)',
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 10,
                            fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ).animate().fadeIn(delay: 500.ms),
                ),

              // ── BADGE "PLANTE SAINE" ───────────────────────────────────
              if (_result != null &&
                  (_result!['est_sain'] as bool? ?? false) &&
                  !(_result!['not_a_plant'] as bool? ?? false))
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle,
                          color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          _t('Plante saine ✅', 'نبتة سليمة ✅'),
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 10,
                            fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ).animate().fadeIn(delay: 300.ms),
                ),

              // ── BADGE "PAS UNE PLANTE" ────────────────────────────────
              if (_result != null &&
                  (_result!['not_a_plant'] as bool? ?? false))
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withOpacity(0.6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.block,
                          color: Colors.orange, size: 48),
                        const SizedBox(height: 8),
                        Text(
                          _t('Pas une plante', 'ليست نبتة'),
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 16,
                            fontWeight: FontWeight.bold)),
                        Text(
                          _t('Veuillez photographier une feuille',
                            'يرجى تصوير ورقة نبات'),
                          style: GoogleFonts.poppins(
                            color: Colors.white70, fontSize: 11),
                          textAlign: TextAlign.center),
                      ],
                    ),
                  ).animate().fadeIn(duration: 400.ms),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── UN BOUNDING BOX (rectangle + label + confiance) ───────────────────
  Widget _buildBoundingBox(_BoundingBox box, double width) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Rectangle principal
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: box.color, width: 2.5),
            borderRadius: BorderRadius.circular(4),
            color: box.color.withOpacity(0.08),
          ),
        ).animate().fadeIn(delay: 300.ms).scale(
          begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0)),

        // Coins accentués (style détection)
        _buildCorner(top: 0, left: 0, color: box.color),
        _buildCorner(top: 0, right: 0, color: box.color),
        _buildCorner(bottom: 0, left: 0, color: box.color),
        _buildCorner(bottom: 0, right: 0, color: box.color),

        // Label en haut du rectangle
        Positioned(
          top: -24,
          left: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: box.color,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${_truncateLabel(box.label)} ${box.confiance}%',
              style: GoogleFonts.poppins(
                color: Colors.white, fontSize: 9,
                fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ).animate().fadeIn(delay: 400.ms),
        ),
      ],
    );
  }

  // Coins du bounding box (style YOLO)
  Widget _buildCorner({
    double? top, double? bottom, double? left, double? right,
    required Color color,
  }) {
    return Positioned(
      top: top, bottom: bottom, left: left, right: right,
      child: CustomPaint(
        size: const Size(14, 14),
        painter: _CornerPainter(
          color: color,
          topLeft: top == 0 && left == 0,
          topRight: top == 0 && right == 0,
          bottomLeft: bottom == 0 && left == 0,
          bottomRight: bottom == 0 && right == 0,
        ),
      ),
    );
  }

  // Tronque le label si trop long
  String _truncateLabel(String label) {
    if (label.length > 20) return '${label.substring(0, 18)}...';
    return label;
  }

  Widget _buildEmptyImagePlaceholder() {
    return Container(
      height: 280,
      color: const Color(0xFF2D5016).withOpacity(0.05),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_outlined, size: 70,
            color: const Color(0xFF2D5016).withOpacity(0.3))
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .fadeIn(duration: 1000.ms),
          const SizedBox(height: 16),
          Text(
            _t('Aucune image sélectionnée', 'لم يتم اختيار صورة'),
            style: GoogleFonts.poppins(
              color: const Color(0xFF2D5016).withOpacity(0.5), fontSize: 14)),
          Text(
            _t('Prenez une photo d\'une feuille malade',
              'التقط صورة لورقة مريضة'),
            style: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 11),
            textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildImageButtons() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _pickFromCamera,
              icon: const Icon(Icons.camera_alt_outlined, color: Colors.white),
              label: Text(_t('Caméra', 'الكاميرا'),
                style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D5016),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _pickFromGallery,
              icon: const Icon(Icons.photo_library_outlined, color: Colors.white),
              label: Text(_t('Galerie', 'المعرض'),
                style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B8F3E),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyseButton() {
    return SizedBox(
      width: double.infinity, height: 56,
      child: ElevatedButton.icon(
        onPressed: _analyserImage,
        icon: const Icon(Icons.search, color: Colors.white, size: 24),
        label: Text(
          _t('🔍 Analyser avec IA', '🔍 تحليل بالذكاء الاصطناعي'),
          style: GoogleFonts.poppins(
            color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6B8F3E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
          elevation: 6),
      ),
    ).animate().fadeIn(duration: 400.ms).scale();
  }

  Widget _buildAnalyzingAnimation() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          const CircularProgressIndicator(color: Color(0xFF2D5016), strokeWidth: 4)
            .animate(onPlay: (c) => c.repeat()).rotate(duration: 1000.ms),
          const SizedBox(height: 20),
          Text(
            _t('🔍 Détection des zones malades...', '🔍 جار كشف المناطق المريضة...'),
            style: GoogleFonts.poppins(
              fontSize: 16, fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016)),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeIn(duration: 800.ms),
          const SizedBox(height: 8),
          Text(
            _t('Crop.health analyse et localise les maladies...',
              'Crop.health يحلل ويحدد مواقع الأمراض...'),
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500),
            textAlign: TextAlign.center),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildResultSection() {
    final confiance = _result!['confiance'] as int? ?? 0;
    final estSain = _result!['est_sain'] as bool? ?? false;
    final aErreur = _result!['erreur'] as bool? ?? false;
    final notAPlant = _result!['not_a_plant'] as bool? ?? false;
    final top3 = _result!['top3'] as List? ?? [];

    // Couleur selon résultat
    final color = notAPlant
        ? Colors.orange.shade700
        : aErreur
            ? Colors.grey
            : estSain
                ? Colors.green.shade600
                : confiance >= 80
                    ? Colors.red.shade600
                    : Colors.orange.shade600;

    // Icône selon résultat
    final icon = notAPlant
        ? Icons.block
        : aErreur
            ? Icons.error_outline
            : estSain
                ? Icons.check_circle_outline
                : Icons.warning_amber_rounded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── CARD RÉSULTAT PRINCIPAL ────────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withOpacity(0.75)],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 15, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: Colors.white, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    notAPlant
                        ? _t('Image invalide', 'صورة غير صالحة')
                        : estSain
                            ? _t('Plante saine ! ✅', 'النبتة سليمة ! ✅')
                            : _t('Maladie détectée', 'تم اكتشاف مرض'),
                    style: GoogleFonts.poppins(
                      color: Colors.white70, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _result!['maladie'] as String,
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              if (!notAPlant && !aErreur) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        '${_t('Confiance', 'الثقة')}: $confiance%',
                        style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 12,
                          fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    if (_boundingBoxes.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.radar,
                              color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              '${_boundingBoxes.length} zone(s)',
                              style: GoogleFonts.poppins(
                                color: Colors.white, fontSize: 12,
                                fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ).animate().fadeIn(duration: 600.ms).scale(),
        const SizedBox(height: 16),

        // ── RECOMMANDATION ─────────────────────────────────────────────
        _buildResultCard(
          icon: notAPlant
              ? Icons.camera_alt_outlined
              : Icons.medical_services_outlined,
          title: notAPlant
              ? _t('Que faire ?', 'ماذا تفعل ؟')
              : _t('Recommandation', 'التوصية'),
          content: _result!['recommandation'] as String,
          color: notAPlant ? Colors.orange.shade700 : const Color(0xFF2D5016),
        ),
        const SizedBox(height: 12),

        // ── TOP 3 ──────────────────────────────────────────────────────
        if (top3.length > 1 && !notAPlant) ...[
          _buildTop3Card(top3),
          const SizedBox(height: 12),
        ],

        // ── BOUTON NOUVELLE ANALYSE ────────────────────────────────────
        SizedBox(
          width: double.infinity, height: 54,
          child: OutlinedButton.icon(
            onPressed: _resetAnalyse,
            icon: const Icon(Icons.refresh, color: Color(0xFF2D5016)),
            label: Text(
              _t('Nouvelle analyse', 'تحليل جديد'),
              style: GoogleFonts.poppins(
                color: const Color(0xFF2D5016),
                fontWeight: FontWeight.w600, fontSize: 15)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF2D5016), width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
          ),
        ).animate().fadeIn(delay: 600.ms),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildTop3Card(List top3) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC8A96E).withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t('Top 3 diagnostics', 'أفضل 3 تشخيصات'),
            style: GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016))),
          const SizedBox(height: 12),
          ...top3.asMap().entries.map((entry) {
            final item = entry.value as Map;
            final isFirst = entry.key == 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: isFirst
                          ? const Color(0xFF2D5016) : Colors.grey.shade200,
                      shape: BoxShape.circle),
                    child: Center(
                      child: Text('${entry.key + 1}',
                        style: GoogleFonts.poppins(
                          color: isFirst ? Colors.white : Colors.grey,
                          fontSize: 12, fontWeight: FontWeight.bold))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item['nom_fr'] ?? item['classe'] ?? '',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: isFirst ? FontWeight.bold : FontWeight.normal,
                        color: const Color(0xFF2D5016)))),
                  Text('${item['confiance']}%',
                    style: GoogleFonts.poppins(
                      fontSize: 12, fontWeight: FontWeight.bold,
                      color: isFirst ? const Color(0xFF2D5016) : Colors.grey)),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(delay: 500.ms);
  }

  Widget _buildResultCard({
    required IconData icon, required String title,
    required String content, required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 8, offset: const Offset(0, 3))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 20)),
              const SizedBox(width: 10),
              Text(title,
                style: GoogleFonts.poppins(
                  fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 12),
          Text(content,
            style: GoogleFonts.poppins(
              fontSize: 13, color: Colors.grey.shade700, height: 1.6)),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2);
  }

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

// ═══════════════════════════════════════════════════════════════════════
// MODÈLE BOUNDING BOX
// ═══════════════════════════════════════════════════════════════════════
class _BoundingBox {
  final double left;   // Position gauche normalisée [0,1]
  final double top;    // Position haute normalisée [0,1]
  final double width;  // Largeur normalisée [0,1]
  final double height; // Hauteur normalisée [0,1]
  final String label;  // Nom de la maladie
  final int confiance; // Pourcentage de confiance
  final Color color;   // Couleur du rectangle

  const _BoundingBox({
    required this.left, required this.top,
    required this.width, required this.height,
    required this.label, required this.confiance,
    required this.color,
  });
}

// ═══════════════════════════════════════════════════════════════════════
// PAINTER POUR LES COINS DU BOUNDING BOX (style YOLO)
// ═══════════════════════════════════════════════════════════════════════
class _CornerPainter extends CustomPainter {
  final Color color;
  final bool topLeft, topRight, bottomLeft, bottomRight;

  _CornerPainter({
    required this.color,
    this.topLeft = false, this.topRight = false,
    this.bottomLeft = false, this.bottomRight = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 12.0;
    final w = size.width;
    final h = size.height;

    if (topLeft) {
      canvas.drawLine(Offset.zero, Offset(len, 0), paint);
      canvas.drawLine(Offset.zero, Offset(0, len), paint);
    }
    if (topRight) {
      canvas.drawLine(Offset(w, 0), Offset(w - len, 0), paint);
      canvas.drawLine(Offset(w, 0), Offset(w, len), paint);
    }
    if (bottomLeft) {
      canvas.drawLine(Offset(0, h), Offset(len, h), paint);
      canvas.drawLine(Offset(0, h), Offset(0, h - len), paint);
    }
    if (bottomRight) {
      canvas.drawLine(Offset(w, h), Offset(w - len, h), paint);
      canvas.drawLine(Offset(w, h), Offset(w, h - len), paint);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}