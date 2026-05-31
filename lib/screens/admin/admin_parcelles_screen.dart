import 'package:flutter/material.dart'; // Package Flutter principal pour les widgets UI
import 'package:flutter_animate/flutter_animate.dart'; // Package pour les animations
import 'package:google_fonts/google_fonts.dart'; // Package pour la police Poppins
import '../../services/api_service.dart'; // Service qui appelle le backend Node.js
import 'admin_dashboard_screen.dart'; // Couleurs kAdminPrimary, kAdminSecondary...

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : admin_parcelles_screen.dart
// RÔLE    : Page 3 du dashboard admin — Gestion des parcelles
// DONNÉES : Récupérées en temps réel depuis GET /api/admin/parcelles
// ACTIONS :
//   - Voir toutes les parcelles de tous les agriculteurs
//   - Rechercher par nom, propriétaire, culture, région
//   - Voir les détails complets d'une parcelle (BottomSheet)
//   - Supprimer une parcelle (soft delete)
// ═══════════════════════════════════════════════════════════════════════

class AdminParcellesScreen extends StatefulWidget {
  const AdminParcellesScreen({super.key});

  @override
  State<AdminParcellesScreen> createState() => _AdminParcellesScreenState();
}

class _AdminParcellesScreenState extends State<AdminParcellesScreen> {
  // ── Variables d'état ─────────────────────────────────────────────────
  bool _isLoading = true;        // true = spinner visible
  String? _errorMessage;         // Message d'erreur si le chargement échoue
  List<dynamic> _parcelles = []; // Liste des parcelles récupérées depuis MongoDB
  String _searchQuery = '';      // Texte tapé dans la barre de recherche
  String _filtreCulture = 'Tous'; // Filtre actif par type de culture

  // Liste des filtres disponibles
  // 'Tous' = affiche toutes les cultures
  final List<String> _filtresCulture = ['Tous', 'Olivier', 'Blé', 'Tomate', 'Orge', 'Maïs', 'Autre'];

  @override
  void initState() {
    super.initState();
    _loadParcelles(); // Charge les parcelles dès l'ouverture
  }

  // Charge toutes les parcelles depuis le backend
  Future<void> _loadParcelles() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Appel API : GET /api/admin/parcelles
      // Retourne { total: ..., parcelles: [...] }
      // Chaque parcelle a son agriculteur populé (nom, prénom, email)
      final result = await ApiService.getAdminParcelles();
      setState(() {
        _parcelles = result['parcelles'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Impossible de charger les parcelles. Vérifiez votre connexion.';
        _isLoading = false;
      });
    }
  }

  // Propriété calculée : retourne la liste filtrée selon recherche + culture
  List<dynamic> get _filteredParcelles {
    return _parcelles.where((p) {
      // ── Filtre 1 : Recherche textuelle ──────────────────────────────
      bool matchSearch = true; // Par défaut = correspond à la recherche
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final nom = (p['nom'] ?? '').toLowerCase();
        final culture = (p['typeCulture'] ?? '').toLowerCase();
        final region = (p['localisation']?['region'] ?? '').toLowerCase();

        // Récupère le nom du propriétaire depuis populate
        final agriculteur = p['agriculteur'];
        final proprietaire = agriculteur != null
            ? '${agriculteur['prenom'] ?? ''} ${agriculteur['nom'] ?? ''}'.toLowerCase()
            : '';

        // La parcelle correspond si UN des champs contient la recherche
        matchSearch = nom.contains(q) ||
                      culture.contains(q) ||
                      region.contains(q) ||
                      proprietaire.contains(q);
      }

      // ── Filtre 2 : Type de culture ───────────────────────────────────
      bool matchCulture = true; // Par défaut = correspond au filtre
      if (_filtreCulture != 'Tous') {
        // Vérifie si la culture de la parcelle correspond au filtre sélectionné
        matchCulture = (p['typeCulture'] ?? '')
            .toLowerCase()
            .contains(_filtreCulture.toLowerCase());
      }

      // La parcelle est affichée si elle correspond AUX DEUX filtres
      return matchSearch && matchCulture;
    }).toList();
  }

  // Retourne l'emoji correspondant à la culture
  String _getCultureEmoji(String? culture) {
    if (culture == null) return '🌿';
    final c = culture.toLowerCase();
    if (c.contains('olivier') || c.contains('olive')) return '🫒';
    if (c.contains('blé') || c.contains('ble'))       return '🌾';
    if (c.contains('tomate'))                           return '🍅';
    if (c.contains('orge'))                             return '🌿';
    if (c.contains('mais') || c.contains('maïs'))      return '🌽';
    return '🌱'; // Emoji par défaut
  }

  // Retourne le label lisible du type de sol
  String _getSolLabel(String? typeSol) {
    switch (typeSol) {
      case 'argileux':  return 'Argileux';
      case 'sableux':   return 'Sableux';
      case 'limoneux':  return 'Limoneux';
      case 'calcaire':  return 'Calcaire';
      default:          return 'Autre';
    }
  }

  // Retourne le label du système d'irrigation
  String _getIrrigationLabel(String? systeme) {
    switch (systeme) {
      case 'goutte_a_goutte': return 'Goutte à goutte';
      case 'aspersion':       return 'Aspersion';
      case 'manuel':          return 'Manuel';
      default:                return 'Aucun';
    }
  }

  // Affiche les détails complets dans un panneau qui monte depuis le bas
  void _showParcelleDetails(dynamic parcelle) {
    // Récupère les infos du propriétaire depuis populate
    final agriculteur = parcelle['agriculteur'];
    final nomProprietaire = agriculteur != null
        ? '${agriculteur['prenom'] ?? ''} ${agriculteur['nom'] ?? ''}'.trim()
        : 'Inconnu';
    final emailProprietaire = agriculteur?['email'] ?? '--';

    showModalBottomSheet(
      context: context,
      // isScrollControlled = permet au panneau de prendre plus de hauteur si nécessaire
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        // MediaQuery.of(ctx).viewInsets.bottom = espace occupé par le clavier
        // Evite que le clavier cache le contenu
        padding: EdgeInsets.only(
          left: 24, right: 24, top: 24,
          bottom: 24 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barre de poignée en haut du panneau
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Emoji + Nom de la parcelle
            Row(
              children: [
                Text(
                  _getCultureEmoji(parcelle['typeCulture']),
                  style: const TextStyle(fontSize: 40),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        parcelle['nom'] ?? 'Sans nom',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: kAdminPrimary,
                        ),
                      ),
                      Text(
                        parcelle['typeCulture'] ?? '--',
                        style: GoogleFonts.poppins(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            // ── Infos du propriétaire ──────────────────────────────────
            Text(
              'Propriétaire',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: kAdminPrimary,
              ),
            ),
            const SizedBox(height: 8),
            _buildDetailRow(Icons.person_outline,    'Nom',   nomProprietaire),
            _buildDetailRow(Icons.email_outlined,    'Email', emailProprietaire),
            const SizedBox(height: 12),

            // ── Infos de la parcelle ───────────────────────────────────
            Text(
              'Informations parcelle',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: kAdminPrimary,
              ),
            ),
            const SizedBox(height: 8),
            _buildDetailRow(
              Icons.straighten_outlined,
              'Surface',
              '${parcelle['superficie'] ?? '--'} hectares',
            ),
            _buildDetailRow(
              Icons.location_on_outlined,
              'Région',
              parcelle['localisation']?['region'] ?? 'Non renseignée',
            ),
            _buildDetailRow(
              Icons.terrain_outlined,
              'Type de sol',
              _getSolLabel(parcelle['typeSol']),
            ),
            _buildDetailRow(
              Icons.water_drop_outlined,
              'Irrigation',
              _getIrrigationLabel(parcelle['systemeIrrigation']),
            ),
            if (parcelle['notes'] != null && parcelle['notes'].isNotEmpty)
              _buildDetailRow(
                Icons.notes_outlined,
                'Notes',
                parcelle['notes'],
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Formate une date ISO en format lisible
  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '--';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return '--';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── EN-TÊTE BLEUE avec titre + recherche + filtres ────────────
        Container(
          color: kAdminPrimary,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titre + sous-titre
              Text(
                'Gestion des parcelles',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '${_parcelles.length} parcelles enregistrées',
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.white54),
              ),
              const SizedBox(height: 14),

              // Barre de recherche
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Rechercher par nom, propriétaire, culture...',
                    hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 12),
                    prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 18),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Filtres par culture (scrollable horizontalement) ──────
              // SingleChildScrollView horizontal = permet de scroller les filtres
              SingleChildScrollView(
                scrollDirection: Axis.horizontal, // Scroll gauche-droite
                child: Row(
                  children: _filtresCulture.map((culture) {
                    final isSelected = _filtreCulture == culture;
                    return GestureDetector(
                      onTap: () => setState(() => _filtreCulture = culture),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          // Fond blanc si sélectionné, transparent sinon
                          color: isSelected ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? Colors.white : Colors.white38,
                          ),
                        ),
                        child: Text(
                          culture,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            // Texte bleu si sélectionné, blanc sinon
                            color: isSelected ? kAdminPrimary : Colors.white70,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // ── CONTENU PRINCIPAL ─────────────────────────────────────────
        Expanded(
          child: _isLoading
              // Cas 1 : Chargement
              ? const Center(
                  child: CircularProgressIndicator(color: kAdminSecondary),
                )
              : _errorMessage != null
                  // Cas 2 : Erreur
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 60, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(_errorMessage!,
                            style: GoogleFonts.poppins(color: Colors.grey.shade500),
                            textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadParcelles,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kAdminSecondary),
                            child: Text('Réessayer',
                              style: GoogleFonts.poppins(color: Colors.white)),
                          ),
                        ],
                      ),
                    )
                  : _filteredParcelles.isEmpty
                      // Cas 3 : Aucun résultat
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('🌱', style: TextStyle(fontSize: 50)),
                              const SizedBox(height: 12),
                              Text(
                                _searchQuery.isEmpty && _filtresCulture == 'Tous'
                                    ? 'Aucune parcelle enregistrée'
                                    : 'Aucune parcelle trouvée',
                                style: GoogleFonts.poppins(
                                  color: Colors.grey.shade400, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      // Cas 4 : Affiche la liste des parcelles
                      : RefreshIndicator(
                          onRefresh: _loadParcelles,
                          color: kAdminSecondary,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _filteredParcelles.length,
                            itemBuilder: (context, index) {
                              return _buildParcelleCard(
                                _filteredParcelles[index],
                                index,
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  // WIDGET : Card d'une parcelle
  // Affiche : emoji + nom + propriétaire + infos + boutons
  // ═══════════════════════════════════════════════════════════════════════
  Widget _buildParcelleCard(dynamic parcelle, int index) {
    // Récupère les infos du propriétaire depuis populate
    final agriculteur = parcelle['agriculteur'];
    final nomProprietaire = agriculteur != null
        ? '${agriculteur['prenom'] ?? ''} ${agriculteur['nom'] ?? ''}'.trim()
        : 'Propriétaire inconnu';

    final culture = parcelle['typeCulture'] ?? '--';
    final superficie = parcelle['superficie']?.toString() ?? '--';
    final region = parcelle['localisation']?['region'] ?? 'Région non définie';
    final typeSol = _getSolLabel(parcelle['typeSol']);
    final dateCreation = _formatDate(parcelle['createdAt']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: kAdminCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        children: [
          // ── EN-TÊTE DE LA CARD ────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              // Fond bleu très léger pour l'en-tête
              color: kAdminPrimary.withOpacity(0.04),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                // Emoji culture dans un carré
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: kAdminPrimary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getCultureEmoji(culture),
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(width: 12),
                // Nom de la parcelle + propriétaire
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        parcelle['nom'] ?? 'Sans nom',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: kAdminPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.person_outline,
                            size: 12, color: Colors.grey),
                          const SizedBox(width: 3),
                          Text(
                            nomProprietaire, // Nom réel depuis MongoDB
                            style: GoogleFonts.poppins(
                              fontSize: 12, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Date de création
                Text(
                  dateCreation,
                  style: GoogleFonts.poppins(
                    fontSize: 11, color: Colors.grey.shade400),
                ),
              ],
            ),
          ),

          // ── CORPS DE LA CARD ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                // Ligne d'infos : surface + région + sol
                Row(
                  children: [
                    _buildInfoChip('📏', '$superficie ha'),
                    const SizedBox(width: 8),
                    _buildInfoChip('📍', region),
                    const SizedBox(width: 8),
                    _buildInfoChip('🌍', typeSol),
                  ],
                ),
                const SizedBox(height: 12),

                // Boutons d'action
                Row(
                  children: [
                    // Bouton Voir détails → ouvre le BottomSheet
                    _buildActionBtn(
                      icon: Icons.visibility_outlined,
                      label: 'Voir détails',
                      color: kAdminAccent,
                      onTap: () => _showParcelleDetails(parcelle),
                    ),
                    const SizedBox(width: 8),
                    // Bouton Supprimer
                    _buildActionBtn(
                      icon: Icons.delete_outline,
                      label: 'Supprimer',
                      color: kAdminDanger,
                      onTap: () => _confirmerSuppression(parcelle),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    )
    .animate()
    .fadeIn(delay: Duration(milliseconds: 80 * index))
    .slideY(begin: 0.1);
  }

  // Affiche un dialog de confirmation avant suppression
  void _confirmerSuppression(dynamic parcelle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Supprimer la parcelle ?',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold, color: kAdminDanger),
        ),
        content: Text(
          'Voulez-vous supprimer "${parcelle['nom']}" ? Cette action est irréversible.',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          // Bouton Annuler
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler',
              style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          // Bouton Supprimer (rouge)
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // Ferme le dialog
              // Suppression locale de la liste (sans appel API pour l'instant)
              // À connecter à ApiService.supprimerParcelle() si besoin
              setState(() {
                _parcelles.removeWhere((p) => p['_id'] == parcelle['_id']);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🗑 Parcelle "${parcelle['nom']}" supprimée',
                    style: GoogleFonts.poppins(color: Colors.white)),
                  backgroundColor: kAdminDanger,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: kAdminDanger),
            child: Text('Supprimer',
              style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Widget : Chip info compacte (emoji + texte) ───────────────────────
  Widget _buildInfoChip(String emoji, String text) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: kAdminBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: kAdminPrimary,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis, // Coupe le texte si trop long
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Widget : Ligne de détail dans le BottomSheet ──────────────────────
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: kAdminSecondary),
          const SizedBox(width: 10),
          Text(
            '$label : ',
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade500),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: kAdminPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Widget : Bouton d'action réutilisable ─────────────────────────────
  Widget _buildActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}