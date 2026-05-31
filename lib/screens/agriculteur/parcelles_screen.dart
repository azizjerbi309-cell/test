import 'package:flutter/material.dart'; // Package Flutter principal pour les widgets UI
import 'package:flutter_animate/flutter_animate.dart'; // Package pour les animations élégantes
import 'package:google_fonts/google_fonts.dart'; // Package pour la police Poppins
import '../../services/api_service.dart'; // Service qui gère les appels vers le backend Node.js
import 'donnees_agricoles_screen.dart'; // Écran des données agricoles d'une parcelle
import 'analyse_ia_screen.dart'; // Écran analyse IA (photo feuille)

// ParcellesScreen = écran de gestion des parcelles agricoles
// StatefulWidget car la liste peut changer (ajout, modification, suppression)
class ParcellesScreen extends StatefulWidget {
  final String language; // Langue : 'FR' ou 'AR'
  const ParcellesScreen({super.key, this.language = 'FR'});

  @override
  State<ParcellesScreen> createState() => _ParcellesScreenState();
}

class _ParcellesScreenState extends State<ParcellesScreen> {
  late String _lang; // Langue active
  List<dynamic> _parcelles = []; // Liste des parcelles récupérées depuis le backend
  bool _isLoading = true; // true = affiche le spinner de chargement
  String? _errorMessage; // Message d'erreur si le chargement échoue

  @override
  void initState() {
    super.initState(); // Toujours appeler super.initState() en premier
    _lang = widget.language; // Initialise la langue depuis le widget parent
    _loadParcelles(); // Charge les parcelles au démarrage
  }

  // Fonction utilitaire bilingue
  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  // Récupère les parcelles depuis le backend Node.js
  Future<void> _loadParcelles() async {
    setState(() {
      _isLoading = true; // Active le spinner
      _errorMessage = null; // Réinitialise l'erreur
    });
    try {
      final result = await ApiService.getMesParcelles(); // Appel API GET /api/parcelles
      setState(() {
        // Le backend retourne { total: ..., parcelles: [...] }
        _parcelles = result['parcelles'] ?? []; // Si null, utilise une liste vide
        _isLoading = false; // Désactive le spinner
      });
    } catch (e) {
      setState(() {
        _errorMessage = _t(
          'Impossible de charger les parcelles. Vérifiez votre connexion.',
          'تعذر تحميل القطع. تحقق من اتصالك.',
        );
        _isLoading = false;
      });
    }
  }

  // Retourne la couleur selon le type de culture
  Color _getCultureColor(String? culture) {
    if (culture == null) return const Color(0xFF6B8F3E); // Vert olive par défaut
    final c = culture.toLowerCase();
    if (c.contains('olive') || c.contains('olivier')) return const Color(0xFF6B8F3E); // Vert olive
    if (c.contains('blé') || c.contains('ble')) return const Color(0xFFC8A96E); // Beige doré
    if (c.contains('tomate')) return Colors.red.shade400; // Rouge tomate
    if (c.contains('pomme')) return Colors.green.shade400; // Vert pomme
    return const Color(0xFF2D5016); // Vert foncé par défaut
  }

  // Retourne l'emoji selon le type de culture
  String _getCultureEmoji(String? culture) {
    if (culture == null) return '🌿';
    final c = culture.toLowerCase();
    if (c.contains('olive') || c.contains('olivier')) return '🫒';
    if (c.contains('blé') || c.contains('ble')) return '🌾';
    if (c.contains('tomate')) return '🍅';
    if (c.contains('pomme')) return '🍎';
    if (c.contains('mais') || c.contains('maïs')) return '🌽';
    return '🌿';
  }

  // Retourne le label du type de sol en français lisible
  String _getSolLabel(String? typeSol) {
    switch (typeSol) {
      case 'argileux': return _t('Argileux', 'طيني');
      case 'sableux': return _t('Sableux', 'رملي');
      case 'limoneux': return _t('Limoneux', 'طمي');
      case 'calcaire': return _t('Calcaire', 'جيري');
      default: return _t('Autre', 'أخرى');
    }
  }

  // Retourne le label du système d'irrigation
  String _getIrrigationLabel(String? systeme) {
    switch (systeme) {
      case 'goutte_a_goutte': return _t('Goutte à goutte', 'بالتنقيط');
      case 'aspersion': return _t('Aspersion', 'بالرش');
      case 'manuel': return _t('Manuel', 'يدوي');
      default: return _t('Aucun', 'لا يوجد');
    }
  }

  // Supprime une parcelle après confirmation
  Future<void> _supprimerParcelle(String id) async {
    try {
      await ApiService.supprimerParcelle(id); // Appel API DELETE /api/parcelles/:id
      await _loadParcelles(); // Recharge la liste après suppression
      if (mounted) { // Vérifie que le widget est encore affiché
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('✅ Parcelle supprimée !', '✅ تم حذف القطعة !')),
            backgroundColor: const Color(0xFF2D5016),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('❌ Erreur lors de la suppression', '❌ خطأ في الحذف')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Affiche le dialog de confirmation de suppression
  void _confirmerSuppression(String id, String nom) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          _t('Supprimer la parcelle ?', 'حذف القطعة ؟'),
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red.shade400),
        ),
        content: Text(
          _t(
            'Voulez-vous vraiment supprimer "$nom" ? Cette action est irréversible.',
            'هل تريد حذف "$nom" ؟ هذا الإجراء لا يمكن التراجع عنه.',
          ),
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          // Bouton Annuler
          TextButton(
            onPressed: () => Navigator.pop(context), // Ferme le dialog sans rien faire
            child: Text(_t('Annuler', 'إلغاء'), style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          // Bouton Supprimer (rouge)
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Ferme le dialog
              _supprimerParcelle(id); // Lance la suppression
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400),
            child: Text(_t('Supprimer', 'حذف'), style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Ouvre l'écran d'ajout ou de modification d'une parcelle
  void _ouvrirFormulaire({Map<String, dynamic>? parcelle}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AjouterParcelleScreen(
          language: _lang,
          parcelleAModifier: parcelle, // null = ajout, non-null = modification
        ),
      ),
    ).then((_) => _loadParcelles()); // Recharge la liste après retour du formulaire
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8), // Fond beige
        appBar: AppBar(
          backgroundColor: const Color(0xFF2D5016), // Vert foncé
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            _t('🗺 Mes Parcelles', '🗺 قطعي'),
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            _langButton('FR'),
            const SizedBox(width: 4),
            _langButton('AR'),
            const SizedBox(width: 8),
          ],
        ),
        // Bouton flottant vert pour ajouter une parcelle
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _ouvrirFormulaire(), // Ouvre le formulaire d'ajout
          backgroundColor: const Color(0xFF2D5016),
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            _t('Ajouter', 'إضافة'),
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
        body: _isLoading
            ? _buildLoadingState() // Affiche le spinner si chargement en cours
            : _errorMessage != null
                ? _buildErrorState() // Affiche l'erreur si échec
                : _parcelles.isEmpty
                    ? _buildEmptyState() // Affiche "Aucune parcelle" si liste vide
                    : _buildParcellesList(), // Affiche la liste des parcelles
      ),
    );
  }

  // Widget état de chargement (spinner animé)
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Color(0xFF2D5016)), // Spinner vert
          const SizedBox(height: 16),
          Text(
            _t('Chargement de vos parcelles...', 'جار تحميل قطعك...'),
            style: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // Widget état d'erreur
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_outlined, size: 70, color: Colors.grey), // Icône pas de connexion
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            // Bouton réessayer
            ElevatedButton.icon(
              onPressed: _loadParcelles, // Réessaie de charger les parcelles
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: Text(_t('Réessayer', 'إعادة المحاولة'), style: GoogleFonts.poppins(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2D5016)),
            ),
          ],
        ),
      ),
    );
  }

  // Widget état vide (aucune parcelle)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🌱', style: TextStyle(fontSize: 70)).animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1), duration: 1500.ms), // Emoji qui pulse
          const SizedBox(height: 16),
          Text(
            _t('Aucune parcelle pour l\'instant', 'لا توجد قطع حتى الآن'),
            style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)),
          ),
          const SizedBox(height: 8),
          Text(
            _t('Appuyez sur "Ajouter" pour créer votre première parcelle !', 'اضغط على "إضافة" لإنشاء قطعتك الأولى !'),
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ).animate().fadeIn(duration: 600.ms),
    );
  }

  // Widget liste des parcelles
  Widget _buildParcellesList() {
    return RefreshIndicator(
      // RefreshIndicator = permet de faire "tirer vers le bas" pour recharger
      onRefresh: _loadParcelles,
      color: const Color(0xFF2D5016),
      child: ListView.builder(
        // ListView.builder = liste scrollable qui construit chaque élément à la demande
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), // Marge bas = 100 pour le FAB
        itemCount: _parcelles.length, // Nombre de parcelles
        itemBuilder: (context, index) {
          final parcelle = _parcelles[index]; // La parcelle à afficher à cet index
          return _buildParcelleCard(parcelle, index); // Construit la card
        },
      ),
    );
  }

  // Widget card d'une parcelle
  Widget _buildParcelleCard(Map<String, dynamic> parcelle, int index) {
    final color = _getCultureColor(parcelle['typeCulture']); // Couleur selon culture
    final emoji = _getCultureEmoji(parcelle['typeCulture']); // Emoji selon culture
    final nom = parcelle['nom'] ?? _t('Parcelle sans nom', 'قطعة بدون اسم');
    final superficie = parcelle['superficie']?.toString() ?? '--';
    final region = parcelle['localisation']?['region'] ?? _t('Région non définie', 'المنطقة غير محددة');
    final typeSol = _getSolLabel(parcelle['typeSol']);
    final typeCulture = parcelle['typeCulture'] ?? '--';
    final irrigation = _getIrrigationLabel(parcelle['systemeIrrigation']);
    final notes = parcelle['notes'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          // EN-TÊTE DE LA CARD : Couleur + Emoji + Nom
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withOpacity(0.7)], // Dégradé de la couleur de culture
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20), // Coins arrondis seulement en haut
              ),
            ),
            child: Row(
              children: [
                // Grand emoji culture dans un cercle blanc
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2), // Fond blanc transparent
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(child: Text(emoji, style: const TextStyle(fontSize: 28))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nom, // Nom de la parcelle
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        typeCulture, // Type de culture
                        style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                // Menu 3 points (modifier / supprimer)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (value) {
                    if (value == 'modifier') {
                      _ouvrirFormulaire(parcelle: Map<String, dynamic>.from(parcelle));
                    } else if (value == 'supprimer') {
                      _confirmerSuppression(parcelle['_id'], nom);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'modifier',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, color: Color(0xFF2D5016), size: 18),
                          const SizedBox(width: 8),
                          Text(_t('Modifier', 'تعديل'), style: GoogleFonts.poppins(fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'supprimer',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, color: Colors.red.shade400, size: 18),
                          const SizedBox(width: 8),
                          Text(_t('Supprimer', 'حذف'), style: GoogleFonts.poppins(fontSize: 13, color: Colors.red.shade400)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // CORPS DE LA CARD : Infos de la parcelle
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Ligne 1 : Surface + Région
                Row(
                  children: [
                    Expanded(child: _buildInfoChip(icon: '📏', label: _t('Surface', 'المساحة'), value: '$superficie ha')),
                    const SizedBox(width: 8),
                    Expanded(child: _buildInfoChip(icon: '📍', label: _t('Région', 'المنطقة'), value: region)),
                  ],
                ),
                const SizedBox(height: 8),
                // Ligne 2 : Type de sol + Irrigation
                Row(
                  children: [
                    Expanded(child: _buildInfoChip(icon: '🌍', label: _t('Sol', 'التربة'), value: typeSol)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildInfoChip(icon: '💧', label: _t('Irrigation', 'الري'), value: irrigation)),
                  ],
                ),
                // Notes si présentes
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D5016).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Text('📝', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            notes, // Notes de l'agriculteur
                            style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // BOUTONS D'ACTION : Voir données + Analyser feuille
               // BOUTONS D'ACTION : Voir données + Analyser feuille
Row(
  children: [
    // Bouton Voir données agricoles
    Expanded(
      child: OutlinedButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => DonneesAgricolesScreen(
            language: _lang,
            parcelleId: parcelle['_id'],    // ← AJOUTE ICI
            parcelleName: parcelle['nom'],  // ← AJOUTE ICI
          )),
        ),
        icon: const Icon(Icons.bar_chart, size: 16, color: Color(0xFF2D5016)),
        label: Text(
          _t('Données', 'البيانات'),
          style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF2D5016), fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFF2D5016)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    ),
    const SizedBox(width: 8),
    // Bouton Analyser feuille IA
    Expanded(
      child: ElevatedButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AnalyseIAScreen(language: _lang)), // ← RESTORE AnalyseIAScreen
        ),
        icon: const Icon(Icons.camera_alt_outlined, size: 16, color: Colors.white),
        label: Text(
          _t('Analyser', 'تحليل'),
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    ),
  ],
),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 100 * index)).slideY(begin: 0.2);
  }

  // Widget chip d'information (icône + label + valeur)
  Widget _buildInfoChip({required String icon, required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF2D5016).withOpacity(0.04), // Fond vert très léger
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 14)), // Emoji
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey.shade400)), // Label petit
                Text(value, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF2D5016))), // Valeur
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Widget bouton langue FR/AR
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
          border: Border.all(color: const Color(0xFFC8A96E)),
        ),
        child: Text(lang, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// ÉCRAN FORMULAIRE : Ajouter ou Modifier une parcelle
// ═══════════════════════════════════════════════════════════════
class AjouterParcelleScreen extends StatefulWidget {
  final String language; // Langue active
  final Map<String, dynamic>? parcelleAModifier; // null = ajout, non-null = modification

  const AjouterParcelleScreen({super.key, this.language = 'FR', this.parcelleAModifier});

  @override
  State<AjouterParcelleScreen> createState() => _AjouterParcelleScreenState();
}

class _AjouterParcelleScreenState extends State<AjouterParcelleScreen> {
  late String _lang;
  final _formKey = GlobalKey<FormState>(); // Clé pour valider le formulaire
  bool _isLoading = false; // true = spinner sur le bouton Enregistrer

  // Contrôleurs de texte — chaque contrôleur gère un champ du formulaire
  final _nomController = TextEditingController(); // Champ nom de la parcelle
  final _superficieController = TextEditingController(); // Champ superficie
  final _regionController = TextEditingController(); // Champ région/localisation
  final _notesController = TextEditingController(); // Champ notes optionnel

  // Valeurs sélectionnées dans les menus déroulants
  String _typeSol = 'argileux'; // Type de sol sélectionné
  String _typeCulture = 'Olivier'; // Type de culture sélectionné
  String _systemeIrrigation = 'aucun'; // Système d'irrigation sélectionné
  DateTime? _datePlantation; // Date de plantation sélectionnée

  // Options disponibles pour les menus déroulants
  final List<String> _typesSol = ['argileux', 'sableux', 'limoneux', 'calcaire', 'autre'];
  final List<String> _typesCulture = ['Olivier', 'Blé', 'Tomate', 'Pomme de terre', 'Orge', 'Maïs', 'Autre'];
  final List<Map<String, String>> _systemesIrrigation = [
    {'value': 'goutte_a_goutte', 'label_fr': 'Goutte à goutte', 'label_ar': 'بالتنقيط'},
    {'value': 'aspersion', 'label_fr': 'Aspersion', 'label_ar': 'بالرش'},
    {'value': 'manuel', 'label_fr': 'Manuel', 'label_ar': 'يدوي'},
    {'value': 'aucun', 'label_fr': 'Aucun système', 'label_ar': 'لا يوجد'},
  ];

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
    // Si on est en mode MODIFICATION, pré-remplit les champs avec les données existantes
    if (widget.parcelleAModifier != null) {
      final p = widget.parcelleAModifier!;
      _nomController.text = p['nom'] ?? ''; // Pré-remplit le nom
      _superficieController.text = p['superficie']?.toString() ?? ''; // Pré-remplit la superficie
      _regionController.text = p['localisation']?['region'] ?? ''; // Pré-remplit la région
      _notesController.text = p['notes'] ?? ''; // Pré-remplit les notes
      _typeSol = p['typeSol'] ?? 'argileux'; // Pré-sélectionne le type de sol
      _typeCulture = p['typeCulture'] ?? 'Olivier'; // Pré-sélectionne la culture
      _systemeIrrigation = p['systemeIrrigation'] ?? 'aucun'; // Pré-sélectionne l'irrigation
    }
  }

  @override
  void dispose() {
    // Libère tous les contrôleurs pour éviter les fuites mémoire
    _nomController.dispose();
    _superficieController.dispose();
    _regionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Fonction utilitaire bilingue
  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  // Ouvre le sélecteur de date pour la date de plantation
  Future<void> _choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _datePlantation ?? DateTime.now(), // Date initiale = aujourd'hui
      firstDate: DateTime(2000), // Date minimum = l'an 2000
      lastDate: DateTime.now(), // Date maximum = aujourd'hui
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF2D5016)), // Calendrier vert
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _datePlantation = date); // Sauvegarde la date choisie
  }

  // Enregistre la parcelle (ajout ou modification)
  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return; // Vérifie que le formulaire est valide

    setState(() => _isLoading = true); // Active le spinner

    // Construit l'objet parcelle à envoyer au backend
    final data = {
      'nom': _nomController.text.trim(), // trim() supprime les espaces inutiles
      'superficie': double.parse(_superficieController.text), // Convertit le texte en nombre
      'typeSol': _typeSol, // IMPORTANT : en minuscules pour correspondre au modèle backend
      'typeCulture': _typeCulture,
      'systemeIrrigation': _systemeIrrigation,
      'localisation': {'region': _regionController.text.trim()},
      'notes': _notesController.text.trim(),
      if (_datePlantation != null)
        'datePlantation': _datePlantation!.toIso8601String(), // Format date ISO standard
    };

    try {
      if (widget.parcelleAModifier != null) {
        // MODE MODIFICATION : appel PUT /api/parcelles/:id
        await ApiService.modifierParcelle(widget.parcelleAModifier!['_id'], data);
      } else {
        // MODE AJOUT : appel POST /api/parcelles
        await ApiService.ajouterParcelle(data);
      }

      if (mounted) {
        // Affiche un message de succès
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.parcelleAModifier != null
                  ? _t('✅ Parcelle modifiée !', '✅ تم تعديل القطعة !')
                  : _t('✅ Parcelle ajoutée !', '✅ تم إضافة القطعة !'),
            ),
            backgroundColor: const Color(0xFF2D5016),
          ),
        );
        Navigator.pop(context); // Retourne à la liste des parcelles
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('❌ Erreur : ${e.toString()}', '❌ خطأ : ${e.toString()}')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false); // Désactive le spinner
    }
  }

  @override
  Widget build(BuildContext context) {
    final isModification = widget.parcelleAModifier != null; // true = mode modification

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
            // Titre différent selon le mode ajout/modification
            isModification
                ? _t('✏️ Modifier la parcelle', '✏️ تعديل القطعة')
                : _t('➕ Ajouter une parcelle', '➕ إضافة قطعة'),
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            // Form + GlobalKey permettent de valider tous les champs d'un coup
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1️⃣ Champ Nom de la parcelle
                _buildSectionTitle('1️⃣', _t('Nom de la parcelle', 'اسم القطعة')),
                _buildTextField(
                  controller: _nomController,
                  label: _t('Ex: Olivier Nord', 'مثال: زيتون الشمال'),
                  icon: Icons.landscape_outlined,
                  validator: (v) => v!.isEmpty ? _t('Entrez un nom', 'أدخل اسماً') : null,
                ),
                const SizedBox(height: 20),

                // 2️⃣ Type de culture
                _buildSectionTitle('2️⃣', _t('Type de culture', 'نوع المحصول')),
                _buildDropdown(
                  value: _typeCulture,
                  items: _typesCulture,
                  icon: '🌱',
                  onChanged: (v) => setState(() => _typeCulture = v!),
                  labelBuilder: (item) => item, // Affiche l'item tel quel
                ),
                const SizedBox(height: 20),

                // 3️⃣ Surface
                _buildSectionTitle('3️⃣', _t('Surface (hectares)', 'المساحة (هكتار)')),
                _buildTextField(
                  controller: _superficieController,
                  label: _t('Ex: 2.5', 'مثال: 2.5'),
                  icon: Icons.straighten_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v!.isEmpty) return _t('Entrez la superficie', 'أدخل المساحة');
                    if (double.tryParse(v) == null) return _t('Nombre invalide', 'رقم غير صالح');
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // 4️⃣ Localisation
                _buildSectionTitle('4️⃣', _t('Localisation (Région)', 'الموقع (المنطقة)')),
                _buildTextField(
                  controller: _regionController,
                  label: _t('Ex: Jendouba', 'مثال: جندوبة'),
                  icon: Icons.location_on_outlined,
                  validator: (v) => v!.isEmpty ? _t('Entrez la région', 'أدخل المنطقة') : null,
                ),
                const SizedBox(height: 20),

                // 5️⃣ Type de sol
                _buildSectionTitle('5️⃣', _t('Type de sol', 'نوع التربة')),
                _buildDropdown(
                  value: _typeSol,
                  items: _typesSol,
                  icon: '🌍',
                  onChanged: (v) => setState(() => _typeSol = v!),
                  labelBuilder: (item) {
                    // Affiche le label lisible selon la langue
                    final labels = {
                      'argileux': _t('Argileux', 'طيني'),
                      'sableux': _t('Sableux', 'رملي'),
                      'limoneux': _t('Limoneux', 'طمي'),
                      'calcaire': _t('Calcaire', 'جيري'),
                      'autre': _t('Autre', 'أخرى'),
                    };
                    return labels[item] ?? item;
                  },
                ),
                const SizedBox(height: 20),

                // 6️⃣ Système d'irrigation
                _buildSectionTitle('6️⃣', _t('Système d\'irrigation', 'نظام الري')),
                _buildDropdown(
                  value: _systemeIrrigation,
                  items: _systemesIrrigation.map((s) => s['value']!).toList(),
                  icon: '💧',
                  onChanged: (v) => setState(() => _systemeIrrigation = v!),
                  labelBuilder: (item) {
                    // Trouve le label correspondant à la valeur
                    final systeme = _systemesIrrigation.firstWhere((s) => s['value'] == item);
                    return _lang == 'FR' ? systeme['label_fr']! : systeme['label_ar']!;
                  },
                ),
                const SizedBox(height: 20),

                // 7️⃣ Date de plantation
                _buildSectionTitle('7️⃣', _t('Date de plantation', 'تاريخ الزراعة')),
                GestureDetector(
                  onTap: _choisirDate, // Ouvre le calendrier au clic
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC8A96E)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, color: Color(0xFF2D5016)),
                        const SizedBox(width: 12),
                        Text(
                          // Affiche la date choisie ou "Choisir une date"
                          _datePlantation != null
                              ? '${_datePlantation!.day}/${_datePlantation!.month}/${_datePlantation!.year}'
                              : _t('📅 Choisir une date', '📅 اختر تاريخاً'),
                          style: GoogleFonts.poppins(
                            color: _datePlantation != null ? const Color(0xFF2D5016) : Colors.grey.shade400,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 8️⃣ Notes optionnelles
                _buildSectionTitle('8️⃣', _t('Notes (optionnel)', 'ملاحظات (اختياري)')),
                _buildTextField(
                  controller: _notesController,
                  label: _t('Ex: Cette parcelle est exposée au vent.', 'مثال: هذه القطعة معرضة للرياح.'),
                  icon: Icons.notes_outlined,
                  maxLines: 3, // Zone de texte multi-lignes
                ),
                const SizedBox(height: 30),
                

                // BOUTONS : Enregistrer + Annuler
                Row(
                  children: [
                    // Bouton Annuler
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context), // Retourne sans sauvegarder
                        icon: const Icon(Icons.close, color: Colors.grey),
                        label: Text(
                          _t('❌ Annuler', '❌ إلغاء'),
                          style: GoogleFonts.poppins(color: Colors.grey, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Bouton Enregistrer (vert)
                    Expanded(
                      flex: 2, // Plus large que le bouton Annuler
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _enregistrer, // Désactivé pendant le chargement
                        icon: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined, color: Colors.white),
                        label: Text(
                          _isLoading
                              ? _t('Enregistrement...', 'جار الحفظ...')
                              : _t('💾 Enregistrer', '💾 حفظ'),
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2D5016),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget titre de section (ex: "1️⃣ Nom de la parcelle")
  Widget _buildSectionTitle(String number, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(number, style: const TextStyle(fontSize: 16)), // Numéro emoji
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)),
          ),
        ],
      ),
    );
  }

  // Widget champ texte réutilisable
  Widget _buildTextField({
    required TextEditingController controller, // Contrôleur du champ
    required String label, // Texte placeholder
    required IconData icon, // Icône à gauche
    TextInputType keyboardType = TextInputType.text, // Type de clavier (texte par défaut)
    int maxLines = 1, // Nombre de lignes (1 = champ simple, 3 = zone de texte)
    String? Function(String?)? validator, // Fonction de validation (optionnel)
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator, // Affiche une erreur rouge si la validation échoue
      style: GoogleFonts.poppins(color: const Color(0xFF2D5016), fontSize: 14),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFF6B8F3E), size: 20), // Icône à gauche
        filled: true,
        fillColor: Colors.white, // Fond blanc
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFC8A96E), width: 1), // Bordure beige
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2D5016), width: 2), // Bordure verte quand actif
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1), // Bordure rouge si erreur
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red.shade400, width: 2),
        ),
      ),
    );
  }

  // Widget menu déroulant réutilisable
  Widget _buildDropdown({
    required String value, // Valeur actuellement sélectionnée
    required List<String> items, // Liste des options disponibles
    required String icon, // Emoji à gauche
    required void Function(String?) onChanged, // Appelé quand l'utilisateur change la sélection
    required String Function(String) labelBuilder, // Convertit la valeur en texte affiché
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC8A96E)), // Bordure beige
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)), // Emoji
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              // DropdownButtonHideUnderline supprime la ligne sous le dropdown
              child: DropdownButton<String>(
                value: value,
                isExpanded: true, // Prend toute la largeur disponible
                icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF2D5016)),
                items: items.map((item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    labelBuilder(item), // Affiche le label lisible
                    style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF2D5016)),
                  ),
                )).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}