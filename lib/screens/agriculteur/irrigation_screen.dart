import 'package:flutter/material.dart'; // Package Flutter principal — contient tous les widgets (boutons, textes, écrans...)
import 'package:flutter_animate/flutter_animate.dart'; // Package animations — fadeIn, slideY, etc.
import 'package:google_fonts/google_fonts.dart'; // Package police — on utilise Poppins partout
import '../../services/api_service.dart'; // Notre service qui appelle le backend Node.js
import 'Irrigation_success_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : irrigation_screen.dart
// RÔLE    : Écran de suivi des sessions d'irrigation des parcelles
// POURQUOI : L'agriculteur enregistre chaque fois qu'il arrose
//            → voir combien d'eau il utilise
//            → suivre l'historique d'irrigation
//            → recevoir des recommandations personnalisées
// CONTIENT :
//   1. Carte bleue résumé (total eau + nb sessions)
//   2. Graphique barres 7 derniers jours
//   3. Liste historique des irrigations
//   4. Formulaire ajout/modification (dans AjouterIrrigationScreen)
// ═══════════════════════════════════════════════════════════════════════

// IrrigationScreen = écran principal qui affiche la liste et les stats
// StatefulWidget car les données changent (chargement, ajout, suppression)
class IrrigationScreen extends StatefulWidget {
  final String language; // Langue de l'interface : 'FR' ou 'AR'
  const IrrigationScreen({super.key, this.language = 'FR'}); // FR par défaut

  @override
  State<IrrigationScreen> createState() => _IrrigationScreenState();
}

class _IrrigationScreenState extends State<IrrigationScreen> {
  // ── Variables d'état ─────────────────────────────────────────────────
  late String _lang;               // Langue active ('FR' ou 'AR')
  bool _isLoading = true;          // true = affiche le spinner de chargement
  String? _errorMessage;           // null = pas d'erreur, sinon = message d'erreur
  List<dynamic> _irrigations = []; // Liste des irrigations récupérées depuis MongoDB
  int _totalEau = 0;               // Total de l'eau utilisée en litres (toutes sessions)
  List<dynamic> _irrigationsRecentes = []; // Irrigations des 7 derniers jours pour le graphique

  @override
  void initState() {
    // initState = appelé UNE FOIS quand l'écran s'ouvre
    super.initState(); // Toujours appeler super.initState() en premier
    _lang = widget.language; // Récupère la langue depuis le widget parent
    _loadIrrigations(); // Lance le chargement des données dès l'ouverture
  }

  // Fonction utilitaire bilingue : retourne le texte français ou arabe selon la langue
  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  // ── CHARGEMENT DES DONNÉES ────────────────────────────────────────────
  // Cette fonction appelle le backend Node.js pour récupérer les irrigations
  Future<void> _loadIrrigations() async {
    // Met à jour l'état : active le spinner et efface les erreurs précédentes
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Future.wait = lance DEUX appels API EN MÊME TEMPS (en parallèle)
      // Au lieu d'attendre le 1er puis le 2ème, les deux partent ensemble
      // → beaucoup plus rapide qu'attendre l'un après l'autre
      final results = await Future.wait([
        ApiService.getMesIrrigations(),   // Appel 1 : GET /api/irrigations → toutes les irrigations
        ApiService.getStatsIrrigations(), // Appel 2 : GET /api/irrigations/stats → stats 7 jours
      ]);

      // results[0] = réponse du 1er appel (getMesIrrigations)
      // results[1] = réponse du 2ème appel (getStatsIrrigations)
      setState(() {
        // ?? [] = si 'irrigations' est null, utilise une liste vide (évite les erreurs)
        _irrigations = results[0]['irrigations'] ?? [];

        // .toInt() = convertit le nombre en entier (ex: 500.0 → 500)
        _totalEau = (results[0]['totalEau'] ?? 0).toInt();

        // Les irrigations des 7 derniers jours pour le graphique
        _irrigationsRecentes = results[1]['irrigationsRecentes'] ?? [];

        _isLoading = false; // Désactive le spinner — les données sont prêtes
      });

    } catch (e) {
      // Si une erreur réseau ou serveur se produit
      setState(() {
        _errorMessage = _t(
          'Impossible de charger les irrigations.',
          'تعذر تحميل بيانات الري.',
        );
        _isLoading = false; // Désactive le spinner même en cas d'erreur
      });
    }
  }

  // ── COULEUR SELON LE STATUT ───────────────────────────────────────────
  // Chaque statut a une couleur différente pour l'indicateur visuel
  Color _getStatutColor(String? statut) {
    switch (statut) {
      case 'réalisée':  return const Color(0xFF6B8F3E); // Vert = irrigation effectuée
      case 'planifiée': return const Color(0xFFD4A017); // Ocre = prévue mais pas encore faite
      case 'échouée':   return const Color(0xFF9B3A2A); // Rouge = problème lors de l'irrigation
      default:          return Colors.grey;              // Gris = statut inconnu
    }
  }

  // ── EMOJI SELON LA MÉTHODE D'IRRIGATION ──────────────────────────────
  // Chaque méthode d'irrigation a un emoji représentatif pour l'affichage
  String _getMethodeEmoji(String? methode) {
    switch (methode) {
      case 'goutte_a_goutte': return '💧'; // Goutte à goutte = une goutte
      case 'aspersion':       return '🌧'; // Aspersion = pluie artificielle
      case 'submersion':      return '🌊'; // Submersion = inondation contrôlée
      default:                return '🚿'; // Autre = arrosoir générique
    }
  }

  // ── LABEL LISIBLE DE LA MÉTHODE ──────────────────────────────────────
  // Convertit la valeur technique ('goutte_a_goutte') en texte lisible bilingue
  String _getMethodeLabel(String? methode) {
    switch (methode) {
      case 'goutte_a_goutte': return _t('Goutte à goutte', 'بالتنقيط');
      case 'aspersion':       return _t('Aspersion',       'بالرش');
      case 'submersion':      return _t('Submersion',      'بالغمر');
      default:                return _t('Autre',           'أخرى');
    }
  }

  String _getStatutLabel(String statut) {
    switch (statut) {
      case 'réalisée': return _t('Complété', 'مكتمل');
      case 'échouée':  return _t('Échouée', 'فشل');
      case 'planifiée': return _t('Planifiée', 'مجدولة');
      default: return statut;
    }
  }

  // ── SUPPRESSION D'UNE IRRIGATION ─────────────────────────────────────
  // Demande confirmation puis supprime l'irrigation via l'API
  Future<void> _supprimerIrrigation(String id) async {
    // showDialog = affiche une boîte de dialogue modale
    // Retourne true si l'utilisateur confirme, false s'il annule
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          _t('Supprimer ?', 'حذف ؟'),
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.red),
        ),
        content: Text(
          _t('Supprimer cette irrigation ?', 'حذف هذا الري ؟'),
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          // Bouton Annuler → retourne false (ne supprime pas)
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('Annuler', 'إلغاء'),
              style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          // Bouton Supprimer rouge → retourne true (confirme la suppression)
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(_t('Supprimer', 'حذف'),
              style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );

    // Si l'utilisateur a confirmé (confirm == true)
    if (confirm == true) {
      try {
        await ApiService.supprimerIrrigation(id); // Appel API : DELETE /api/irrigations/:id
        await _loadIrrigations(); // Recharge la liste après suppression
        

        // mounted = vérifie que l'écran est encore affiché (évite les erreurs si l'écran est fermé)
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('✅ Irrigation supprimée', '✅ تم حذف الري')),
              backgroundColor: const Color(0xFF6B8F3E), // Vert = succès
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('❌ Erreur suppression', '❌ خطأ في الحذف')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // ── OUVRIR LE FORMULAIRE D'AJOUT OU MODIFICATION ─────────────────────
  // irrigation = null → mode ajout (nouvelle irrigation)
  // irrigation = données existantes → mode modification
  void _ouvrirFormulaire({Map<String, dynamic>? irrigation}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AjouterIrrigationScreen(
          language: _lang,
          irrigationAModifier: irrigation, // null = ajout, non-null = modification
        ),
      ),
    ).then((_) => _loadIrrigations()); // Recharge la liste quand on revient du formulaire
  }

  // ── BUILD PRINCIPAL ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Directionality(
      // Directionality = sens de lecture : RTL pour l'arabe, LTR pour le français
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8), // Fond beige terre
        appBar: AppBar(
          backgroundColor: const Color(0xFF1565C0), // Bleu eau — couleur irrigation
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context), // Retourne à l'écran précédent
          ),
          title: Text(
            _t('💧 Irrigation', '💧 الري'),
            style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            _langButton('FR'), // Bouton FR
            const SizedBox(width: 4),
            _langButton('AR'), // Bouton AR
            const SizedBox(width: 8),
          ],
        ),

        // FloatingActionButton = bouton rond flottant en bas à droite
        // Appuyer dessus ouvre le formulaire d'ajout
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _ouvrirFormulaire(), // Ouvre le formulaire d'ajout
          backgroundColor: const Color(0xFF1565C0),
          icon: const Icon(Icons.add, color: Colors.white),
          label: Text(
            _t('Ajouter', 'إضافة'),
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),

        // Corps de l'écran : affichage conditionnel selon l'état
        body: _isLoading
            // CAS 1 : Chargement en cours → affiche un spinner bleu
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF1565C0)),
              )
            : _errorMessage != null
                // CAS 2 : Erreur → affiche le message d'erreur + bouton réessayer
                ? _buildErrorState()
                // CAS 3 : Données chargées → affiche le contenu
                : RefreshIndicator(
                    // RefreshIndicator = permet de "tirer vers le bas" pour recharger
                    onRefresh: _loadIrrigations,
                    color: const Color(0xFF1565C0),
                    child: SingleChildScrollView(
                      // AlwaysScrollableScrollPhysics = permet le scroll même si peu de contenu
                      // Nécessaire pour que le RefreshIndicator fonctionne
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      // Marge bas = 100 pour que le FAB ne cache pas le dernier élément
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTotalCard(),        // 1️⃣ Carte résumé total eau
                          const SizedBox(height: 16),
                          _buildGraphique7Jours(),  // 2️⃣ Graphique 7 derniers jours
                          const SizedBox(height: 20),
                          _buildIrrigationsList(),  // 3️⃣ Liste des irrigations
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // WIDGET : Carte bleue résumé — Total eau + nombre de sessions
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildTotalCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // Dégradé bleu de gauche à droite
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 6), // Ombre vers le bas
          ),
        ],
      ),
      child: Row(
        children: [
          // GAUCHE : Textes total eau + nb sessions
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('Total eau utilisée', 'إجمالي المياه المستخدمة'),
                  style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                // Affiche le total en gros caractères
                Text(
                  '$_totalEau L', // Ex: "1500 L"
                  style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_irrigations.length} ${_t('sessions', 'جلسة')}',
                  style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          // DROITE : Icône goutte d'eau dans un carré transparent
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15), // Blanc très transparent
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.water_drop_outlined, color: Colors.white, size: 32),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.1);
    // .animate() = applique l'animation définie
    // .fadeIn() = apparition progressive en 600ms
    // .slideY(begin: -0.1) = glisse légèrement depuis le haut
  }

  // ═══════════════════════════════════════════════════════════════════════
  // WIDGET : Graphique des 7 derniers jours
  // Affiche une barre horizontale pour chaque irrigation récente
  // La longueur de la barre est proportionnelle à la quantité d'eau
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildGraphique7Jours() {
    // Si aucune irrigation récente → n'affiche rien
    // SizedBox.shrink() = widget invisible qui prend 0 espace
    if (_irrigationsRecentes.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t('7 derniers jours', 'آخر 7 أيام'),
            style: GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.bold,
              color: const Color(0xFF1565C0)),
          ),
          const SizedBox(height: 14),

          // Génère une ligne par irrigation récente (max 7)
          // .take(7) = prend seulement les 7 premiers éléments
          ..._irrigationsRecentes.take(7).map((irrig) {
            // Récupère la quantité d'eau de cette irrigation
            final quantite = (irrig['quantiteEau'] ?? 0).toInt();

            // Trouve la valeur maximale parmi toutes les irrigations récentes
            // pour calculer les proportions des barres
            final maxQ = _irrigationsRecentes
                .map((i) => (i['quantiteEau'] ?? 0).toDouble())
                .fold(0.0, (a, b) => a > b ? a : b);
            // fold = équivalent de reduce mais avec une valeur initiale
            // a = valeur accumulée, b = valeur courante
            // a > b ? a : b = garde la plus grande valeur

            // pct = proportion de cette irrigation par rapport au maximum
            // Ex: 300L / 500L max = 0.6 = 60% de la largeur de la barre
            final pct = maxQ > 0 ? quantite / maxQ : 0.0;

            // Formate la date en DD/MM
            String dateStr = '--';
            if (irrig['dateIrrigation'] != null) {
              try {
                final d = DateTime.parse(irrig['dateIrrigation']);
                dateStr = '${d.day}/${d.month}';
              } catch (_) {
                // Si la date est mal formatée, garde '--'
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  // Date à gauche (largeur fixe 40px pour alignement)
                  SizedBox(
                    width: 40,
                    child: Text(
                      dateStr,
                      style: GoogleFonts.poppins(
                        fontSize: 11, color: Colors.grey.shade500),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Barre de progression proportionnelle
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct, // Entre 0.0 et 1.0
                        backgroundColor: Colors.blue.shade50, // Fond bleu très clair
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF1565C0)), // Remplissage bleu
                        minHeight: 14, // Hauteur de la barre
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Quantité à droite
                  Text(
                    '$quantite L',
                    style: GoogleFonts.poppins(
                      fontSize: 11, fontWeight: FontWeight.bold,
                      color: const Color(0xFF1565C0)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // WIDGET : Liste des irrigations ou état vide
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildIrrigationsList() {
    // Si aucune irrigation → affiche un message encourageant
    if (_irrigations.isEmpty) {
      return Center(
        child: Column(
          children: [
            const Text('💧', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 12),
            Text(
              _t('Aucune irrigation enregistrée', 'لا توجد جلسات ري مسجلة'),
              style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.bold,
                color: const Color(0xFF1565C0)),
            ),
            Text(
              _t('Appuyez sur "Ajouter" pour commencer',
                'اضغط "إضافة" للبدء'),
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ).animate().fadeIn(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _t('Historique des irrigations', 'سجل الري'),
          style: GoogleFonts.poppins(
            fontSize: 16, fontWeight: FontWeight.bold,
            color: const Color(0xFF1565C0)),
        ),
        const SizedBox(height: 12),
        // asMap().entries = donne accès à l'index ET la valeur en même temps
        // Nécessaire pour décaler les animations de chaque card
        ..._irrigations.asMap().entries.map((e) =>
          _buildIrrigationCard(e.value, e.key)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // WIDGET : Card d'une irrigation
  // Affiche : emoji méthode + nom parcelle + date + quantité + statut + boutons
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildIrrigationCard(dynamic irrig, int index) {
    // Récupère les données de cette irrigation
    final statut = irrig['statut'] ?? 'planifiée';
    final statutColor = _getStatutColor(statut);    // Couleur selon statut
    final methodeEmoji = _getMethodeEmoji(irrig['methode']); // Emoji méthode
    final methodeLabel = _getMethodeLabel(irrig['methode']); // Label méthode
    final quantite = (irrig['quantiteEau'] ?? 0).toInt();    // Quantité en entier
    final unite = irrig['unite'] ?? 'litre';                  // Unité

    // Récupère le nom de la parcelle depuis populate()
    // populate() = le backend a remplacé l'ObjectId par les vraies données
    final parcelle = irrig['parcelle'];
    final nomParcelle = parcelle?['nom'] ??
        _t('Parcelle non définie', 'قطعة غير محددة');

    // Formate la date ISO en DD/MM/YYYY
    String dateStr = '--';
    if (irrig['dateIrrigation'] != null) {
      try {
        final d = DateTime.parse(irrig['dateIrrigation']);
        dateStr = '${d.day}/${d.month}/${d.year}';
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10), // Espace entre les cards
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
        // Bordure gauche colorée selon le statut (vert/ocre/rouge)
        // Indicateur visuel rapide sans lire le texte
        border: Border(
          left: BorderSide(color: statutColor, width: 4),
        ),
      ),
      child: Row(
        children: [
          // GAUCHE : Grand emoji de la méthode d'irrigation
          Text(methodeEmoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),

          // MILIEU : Méthode + parcelle + date + badge statut
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nom de la méthode en gras
                Text(
                  methodeLabel,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold, fontSize: 13,
                    color: const Color(0xFF1565C0)),
                ),
                // Nom de la parcelle + date
                Text(
                  '📍 $nomParcelle · $dateStr',
                  style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.grey.shade500),
                ),
                // Badge statut coloré
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statutColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    statut,
                    style: GoogleFonts.poppins(
                      fontSize: 10, fontWeight: FontWeight.w600,
                      color: statutColor),
                  ),
                ),
              ],
            ),
          ),

          // DROITE : Quantité eau + boutons modifier/supprimer
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Quantité en grand bleu
              Text(
                '$quantite $unite',
                style: GoogleFonts.poppins(
                  fontSize: 14, fontWeight: FontWeight.bold,
                  color: const Color(0xFF1565C0)),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  // Bouton modifier (crayon orange)
                  GestureDetector(
                    onTap: () => _ouvrirFormulaire(
                      irrigation: Map<String, dynamic>.from(irrig)),
                    // Map<String, dynamic>.from() = crée une copie de la map
                    // Sans ça, modifier le formulaire modifierait l'original
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4A017).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.edit_outlined,
                        size: 16, color: Color(0xFFD4A017)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Bouton supprimer (poubelle rouge)
                  GestureDetector(
                    onTap: () => _supprimerIrrigation(irrig['_id']),
                    // irrig['_id'] = l'identifiant MongoDB de cette irrigation
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9B3A2A).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.delete_outline,
                        size: 16, color: Color(0xFF9B3A2A)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    )
    .animate()
    .fadeIn(delay: Duration(milliseconds: 80 * index)) // Chaque card apparaît 80ms après la précédente
    .slideY(begin: 0.1); // Glisse légèrement depuis le bas
  }

  // ── Widget état d'erreur ──────────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_outlined, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text(_errorMessage!,
            style: GoogleFonts.poppins(color: Colors.grey.shade500),
            textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loadIrrigations, // Réessaie de charger
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0)),
            child: Text(_t('Réessayer', 'إعادة المحاولة'),
              style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Widget bouton langue FR/AR ────────────────────────────────────────
  Widget _langButton(String lang) {
    final isSelected = _lang == lang; // true si c'est la langue active
    return GestureDetector(
      onTap: () => setState(() => _lang = lang), // Change la langue + reconstruit l'UI
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300), // Transition animée de 300ms
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFC8A96E) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC8A96E)),
        ),
        child: Text(lang,
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// ÉCRAN FORMULAIRE : AjouterIrrigationScreen
// RÔLE    : Formulaire pour ajouter OU modifier une irrigation
// COMMENT : Si irrigationAModifier = null → mode ajout (nouveauformulaire vide)
//           Si irrigationAModifier = données → mode modification (champs pré-remplis)
// ═══════════════════════════════════════════════════════════════════════
class AjouterIrrigationScreen extends StatefulWidget {
  final String language;
  final Map<String, dynamic>? irrigationAModifier; // null = ajout, données = modification

  const AjouterIrrigationScreen({
    super.key,
    this.language = 'FR',
    this.irrigationAModifier,
  });

  @override
  State<AjouterIrrigationScreen> createState() => _AjouterIrrigationScreenState();
}

class _AjouterIrrigationScreenState extends State<AjouterIrrigationScreen> {
  late String _lang;
  final _formKey = GlobalKey<FormState>(); // Clé pour valider tous les champs du formulaire
  bool _isLoading = false; // true = affiche le spinner sur le bouton Enregistrer

  // Contrôleurs = objets qui gèrent les champs texte
  // Chaque contrôleur est lié à un TextField et permet de lire/écrire sa valeur
  final _quantiteController = TextEditingController(); // Quantité d'eau
  final _dureeController = TextEditingController();    // Durée en minutes
  final _notesController = TextEditingController();    // Notes libres
  final _regionController = TextEditingController();   // Région de la parcelle

  // Valeurs sélectionnées dans les menus déroulants
  String _methode = 'goutte_a_goutte'; // Méthode d'irrigation par défaut
  String _unite = 'litre';             // Unité de mesure par défaut
  String _statut = 'réalisée';         // Statut par défaut
  String _sourceDonnees = 'manuel';    // Source de données par défaut
  bool _alerteEau = false;             // false = irrigation normale (pas suite à alerte)
  DateTime? _dateIrrigation;           // Date choisie par l'utilisateur

  @override
  void initState() {
    super.initState();
    _lang = widget.language;

    // Si on est en mode MODIFICATION → pré-remplit tous les champs
    // avec les données de l'irrigation existante
    if (widget.irrigationAModifier != null) {
      final i = widget.irrigationAModifier!; // Raccourci pour ne pas répéter
      _quantiteController.text = i['quantiteEau']?.toString() ?? '';
      _dureeController.text = i['duree']?.toString() ?? '';
      _notesController.text = i['notes'] ?? '';
      _regionController.text = i['region'] ?? '';
      _methode = i['methode'] ?? 'goutte_a_goutte';
      _unite = i['unite'] ?? 'litre';
      _statut = i['statut'] ?? 'réalisée';
      _alerteEau = i['alerteEau'] ?? false;
    }
  }

  @override
  void dispose() {
    // dispose = appelé quand l'écran est fermé
    // IMPORTANT : libérer les contrôleurs pour éviter les fuites mémoire
    _quantiteController.dispose();
    _dureeController.dispose();
    _notesController.dispose();
    _regionController.dispose();
    super.dispose();
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  String _getMethodeLabel(String method) {
    switch (method) {
      case 'goutte_a_goutte':
        return _t('Goutte à goutte', 'بالتنقيط');
      case 'aspersion':
        return _t('Aspersion', 'بالرش');
      case 'submersion':
        return _t('Submersion', 'بالغمر');
      default:
        return _t('Autre', 'أخرى');
    }
  }

  String _getStatutLabel(String statut) {
    switch (statut) {
      case 'réalisée':
        return _t('Complété', 'مكتمل');
      case 'échouée':
        return _t('Échouée', 'فشل');
      case 'planifiée':
        return _t('Planifiée', 'مجدولة');
      default:
        return statut;
    }
  }

  // Ouvre le calendrier pour choisir la date d'irrigation
  Future<void> _choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateIrrigation ?? DateTime.now(), // Date initiale = aujourd'hui
      firstDate: DateTime(2020),   // Date minimum
      lastDate: DateTime.now(),    // Date maximum = aujourd'hui (pas de date future)
      builder: (ctx, child) => Theme(
        // Personnalise le calendrier avec la couleur bleue eau
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF1565C0))),
        child: child!,
      ),
    );
    // Si l'utilisateur a choisi une date (pas annulé)
    if (date != null) setState(() => _dateIrrigation = date);
  }

  // Enregistre l'irrigation (ajout ou modification)
  Future<void> _enregistrer() async {
    // validate() = vérifie tous les champs avec leurs validator
    // Si un champ est invalide → affiche l'erreur et retourne false
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true); // Active le spinner sur le bouton

    // Construit l'objet à envoyer au backend
    final data = {
      'methode': _methode,
      'unite': _unite,
      'statut': _statut,
      'sourceDonnees': _sourceDonnees,
      'alerteEau': _alerteEau,

      // if (condition) 'clé': valeur = ajoute ce champ SEULEMENT si la condition est vraie
      // Évite d'envoyer des champs vides au backend
      if (_quantiteController.text.isNotEmpty)
        'quantiteEau': double.parse(_quantiteController.text),
      // double.parse() = convertit le texte "500" en nombre 500.0

      if (_dureeController.text.isNotEmpty)
        'duree': int.parse(_dureeController.text),
      // int.parse() = convertit "45" en entier 45

      if (_notesController.text.isNotEmpty)
        'notes': _notesController.text.trim(),
      // .trim() = supprime les espaces en début et fin

      if (_regionController.text.isNotEmpty)
        'region': _regionController.text.trim(),

      // Si une date est choisie → l'envoie en format ISO
      // Sinon → utilise la date/heure actuelle (DateTime.now())
      if (_dateIrrigation != null)
        'dateIrrigation': _dateIrrigation!.toIso8601String()
      else
        'dateIrrigation': DateTime.now().toIso8601String(),
      // toIso8601String() = convertit en format "2026-03-15T10:30:00.000Z"
    };

    try {
      if (widget.irrigationAModifier != null) {
        // MODE MODIFICATION : appel PUT /api/irrigations/:id
        await ApiService.modifierIrrigation(
          widget.irrigationAModifier!['_id'], // ID de l'irrigation à modifier
          data,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('✅ Irrigation modifiée !', '✅ تم تعديل الري !')),
              backgroundColor: const Color(0xFF6B8F3E),
            ),
          );
          Navigator.pop(context); // Retourne à la liste des irrigations
        }
      } else {
        // MODE AJOUT : appel POST /api/irrigations
        await ApiService.ajouterIrrigation(data);

        if (mounted) {
          final quantite = double.parse(_quantiteController.text);
          final quantiteLabel =
              '${quantite.toStringAsFixed(0)} ${_unite == 'litre' ? 'L' : 'm³'}';
          final modeLabel = _getMethodeLabel(_methode);
          final statutLabel = _getStatutLabel(_statut);

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => IrrigationSuccessScreen(
                language: _lang,
                modeAutomatique: _sourceDonnees != 'manuel',
                quantiteEau: quantite,
                unite: _unite,
                nomParcelle: _regionController.text.isNotEmpty
                    ? _regionController.text
                    : _t('Ma parcelle', 'قطعة منى'),
                modeLabel: modeLabel,
                statut: _statut,
                statutLabel: statutLabel,
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // finally = s'exécute TOUJOURS (succès ou erreur)
      // Désactive le spinner dans tous les cas
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isModif = widget.irrigationAModifier != null; // true = mode modification
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1565C0),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            isModif
                ? _t('✏️ Modifier irrigation', '✏️ تعديل الري')
                : _t('💧 Ajouter irrigation', '💧 إضافة ري'),
            style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            // Form + GlobalKey = permet de valider tous les champs en une fois
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── 1️⃣ Méthode d'irrigation ──────────────────────────
                _buildSectionTitle('1️⃣', _t('Méthode d\'irrigation', 'طريقة الري')),
                _buildDropdown(
                  value: _methode,
                  items: ['goutte_a_goutte', 'aspersion', 'submersion', 'autre'],
                  labelBuilder: (v) {
                    // Convertit la valeur technique en texte affiché avec emoji
                    final labels = {
                      'goutte_a_goutte': '💧 Goutte à goutte',
                      'aspersion':       '🌧 Aspersion',
                      'submersion':      '🌊 Submersion',
                      'autre':           '🚿 Autre',
                    };
                    return labels[v] ?? v; // Retourne le label ou la valeur si inconnu
                  },
                  onChanged: (v) => setState(() => _methode = v!),
                ),
                const SizedBox(height: 16),

                // ── 2️⃣ Quantité d'eau + unité ────────────────────────
                _buildSectionTitle('2️⃣', _t('Quantité d\'eau', 'كمية الماء')),
                Row(
                  children: [
                    // Champ quantité (prend 2/3 de la largeur)
                    Expanded(
                      flex: 2, // flex: 2 = 2x plus large que le dropdown unité
                      child: _buildTextField(
                        controller: _quantiteController,
                        label: _t('Ex: 500', 'مثال: 500'),
                        icon: Icons.water_drop_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Dropdown unité (prend 1/3 de la largeur)
                    Expanded(
                      child: _buildDropdown(
                        value: _unite,
                        items: ['litre', 'm3'],
                        labelBuilder: (v) => v == 'litre' ? 'Litre' : 'M³',
                        onChanged: (v) => setState(() => _unite = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── 3️⃣ Durée ──────────────────────────────────────────
                _buildSectionTitle('3️⃣', _t('Durée (minutes)', 'المدة (دقائق)')),
                _buildTextField(
                  controller: _dureeController,
                  label: _t('Ex: 45', 'مثال: 45'),
                  icon: Icons.timer_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),

                // ── 4️⃣ Date ───────────────────────────────────────────
                _buildSectionTitle('4️⃣', _t('Date d\'irrigation', 'تاريخ الري')),
                GestureDetector(
                  onTap: _choisirDate, // Ouvre le calendrier au clic
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC8A96E)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                          color: Color(0xFF1565C0)),
                        const SizedBox(width: 12),
                        Text(
                          // Affiche la date choisie ou "Choisir une date"
                          _dateIrrigation != null
                              ? '${_dateIrrigation!.day}/${_dateIrrigation!.month}/${_dateIrrigation!.year}'
                              : _t('📅 Choisir une date', '📅 اختر تاريخاً'),
                          style: GoogleFonts.poppins(
                            color: _dateIrrigation != null
                                ? const Color(0xFF1565C0)
                                : Colors.grey.shade400),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── 5️⃣ Statut ─────────────────────────────────────────
                _buildSectionTitle('5️⃣', _t('Statut', 'الحالة')),
                _buildDropdown(
                  value: _statut,
                  items: ['planifiée', 'réalisée', 'échouée'],
                  labelBuilder: (v) {
                    final labels = {
                      'planifiée': '⏳ Planifiée',
                      'réalisée':  '✅ Réalisée',
                      'échouée':   '❌ Échouée',
                    };
                    return labels[v] ?? v;
                  },
                  onChanged: (v) => setState(() => _statut = v!),
                ),
                const SizedBox(height: 16),

                // ── 6️⃣ Région ─────────────────────────────────────────
                _buildSectionTitle('6️⃣', _t('Région', 'المنطقة')),
                _buildTextField(
                  controller: _regionController,
                  label: _t('Ex: Jendouba', 'مثال: جندوبة'),
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 16),

                // ── Toggle alerte eau ──────────────────────────────────
                // Switch = interrupteur ON/OFF pour indiquer si c'est une alerte
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFC8A96E)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_outlined,
                        color: Color(0xFFD4A017), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _t('Suite à une alerte eau ?', 'هل هذا الري بسبب تنبيه ؟'),
                          style: GoogleFonts.poppins(
                            fontSize: 13, color: const Color(0xFF1565C0)),
                        ),
                      ),
                      Switch(
                        value: _alerteEau, // État actuel du switch
                        onChanged: (v) => setState(() => _alerteEau = v),
                        // onChanged = appelé quand l'utilisateur bascule le switch
                        activeColor: const Color(0xFF1565C0), // Couleur quand ON
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── 7️⃣ Notes ──────────────────────────────────────────
                _buildSectionTitle('7️⃣', _t('Notes (optionnel)', 'ملاحظات (اختياري)')),
                _buildTextField(
                  controller: _notesController,
                  label: _t('Ex: Pompe en panne...', 'مثال: مشكل في الضخة...'),
                  icon: Icons.notes_outlined,
                ),
                const SizedBox(height: 30),

                // ── BOUTONS Annuler + Enregistrer ──────────────────────
                Row(
                  children: [
                    // Bouton Annuler (gris, contour)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.grey),
                        label: Text(
                          _t('Annuler', 'إلغاء'),
                          style: GoogleFonts.poppins(
                            color: Colors.grey, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Bouton Enregistrer (bleu, plein) — 2x plus large
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        // onPressed = null quand _isLoading → désactive le bouton
                        onPressed: _isLoading ? null : _enregistrer,
                        icon: _isLoading
                            // Spinner pendant l'enregistrement
                            ? const SizedBox(
                                width: 16, height: 16,
                                child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined, color: Colors.white),
                        label: Text(
                          _isLoading
                              ? _t('Enregistrement...', 'جار الحفظ...')
                              : _t('💾 Enregistrer', '💾 حفظ'),
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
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

  // ── Widget titre de section (ex: "1️⃣ Méthode d'irrigation") ──────────
  Widget _buildSectionTitle(String number, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(number, style: const TextStyle(fontSize: 16)), // Numéro emoji
          const SizedBox(width: 8),
          Text(title,
            style: GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.bold,
              color: const Color(0xFF1565C0))),
        ],
      ),
    );
  }

  // ── Widget champ texte réutilisable ───────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,          // Lie le champ au contrôleur
      keyboardType: keyboardType,      // Type de clavier (texte, nombre...)
      validator: validator,            // Fonction de validation
      style: GoogleFonts.poppins(color: const Color(0xFF1565C0), fontSize: 14),
      decoration: InputDecoration(
        hintText: label,               // Texte placeholder
        hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFF1565C0), size: 20),
        filled: true,
        fillColor: Colors.white,       // Fond blanc
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFC8A96E), width: 1)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
      ),
    );
  }

  // ── Widget menu déroulant réutilisable ────────────────────────────────
  Widget _buildDropdown({
    required String value,                       // Valeur sélectionnée
    required List<String> items,                 // Liste des options
    required String Function(String) labelBuilder, // Convertit valeur → texte affiché
    required void Function(String?) onChanged,  // Appelé quand sélection change
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8A96E)),
      ),
      child: DropdownButtonHideUnderline(
        // DropdownButtonHideUnderline = supprime la ligne sous le dropdown
        child: DropdownButton<String>(
          value: value,
          isExpanded: true, // Prend toute la largeur disponible
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF1565C0)),
          items: items.map((item) => DropdownMenuItem(
            value: item,
            child: Text(
              labelBuilder(item), // Affiche le texte lisible
              style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF1565C0))),
          )).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}