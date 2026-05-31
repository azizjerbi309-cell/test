import 'package:flutter/material.dart'; // Package Flutter principal
import 'package:flutter_animate/flutter_animate.dart'; // Animations
import 'package:flutter_map/flutter_map.dart'; // Package carte interactive
import 'package:google_fonts/google_fonts.dart'; // Police Poppins
import 'package:latlong2/latlong.dart'; // Coordonnées GPS (latitude, longitude)
//import 'package:latlong2/latlong2.dart' show LatLng;
import '../../services/api_service.dart'; // Service API backend
import 'admin_dashboard_screen.dart'; // Couleurs admin

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : admin_map_screen.dart
// RÔLE    : Carte interactive des régions tunisiennes
//           Affiche la densité d'agriculteurs et de parcelles par région
// PACKAGE : flutter_map (OpenStreetMap — gratuit, pas besoin de clé API)
// DONNÉES : Récupérées depuis GET /api/admin/regions
// ═══════════════════════════════════════════════════════════════════════

class AdminMapScreen extends StatefulWidget {
  const AdminMapScreen({super.key});

  @override
  State<AdminMapScreen> createState() => _AdminMapScreenState();
}

class _AdminMapScreenState extends State<AdminMapScreen> {
  // ── Variables d'état ─────────────────────────────────────────────────
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _agriculteursByRegion = []; // Nb agriculteurs par région
  List<dynamic> _parcellesByRegion = [];    // Nb parcelles par région
  String _viewMode = 'agriculteurs';        // 'agriculteurs' ou 'parcelles'

  // Contrôleur de la carte (permet de se déplacer/zoomer programmatiquement)
  final MapController _mapController = MapController();

  // ── Coordonnées GPS des principales régions tunisiennes ───────────────
  // Ces coordonnées pointent au centre de chaque gouvernorat
  // LatLng(latitude, longitude) — la Tunisie est entre 30°N-37°N et 8°E-11°E
  final Map<String, LatLng> _regionsCoords = {
    'Tunis':          LatLng(36.8189, 10.1658),
    'Ariana':         LatLng(36.8625, 10.1956),
    'Ben Arous':      LatLng(36.7533, 10.2282),
    'Manouba':        LatLng(36.8100, 10.0969),
    'Nabeul':         LatLng(36.4513, 10.7375),
    'Zaghouan':       LatLng(36.4029, 10.1429),
    'Bizerte':        LatLng(37.2744, 9.8739),
    'Béja':           LatLng(36.7256, 9.1817),
    'Jendouba':       LatLng(36.5011, 8.7803),
    'Kef':            LatLng(36.1826, 8.7149),
    'Siliana':        LatLng(36.0849, 9.3708),
    'Sousse':         LatLng(35.8256, 10.6369),
    'Monastir':       LatLng(35.7643, 10.8113),
    'Mahdia':         LatLng(35.5047, 11.0622),
    'Sfax':           LatLng(34.7400, 10.7600),
    'Kairouan':       LatLng(35.6781, 10.0964),
    'Kasserine':      LatLng(35.1722, 8.8306),
    'Sidi Bouzid':    LatLng(35.0382, 9.4849),
    'Gabès':          LatLng(33.8814, 10.0982),
    'Médenine':       LatLng(33.3549, 10.5055),
    'Tataouine':      LatLng(32.9211, 10.4509),
    'Gafsa':          LatLng(34.4250, 8.7842),
    'Tozeur':         LatLng(33.9197, 8.1335),
    'Kebili':         LatLng(33.7042, 8.9693),
  };

  @override
  void initState() {
    super.initState();
    _loadRegionsData(); // Charge les données par région depuis le backend
  }

  // Charge les statistiques par région depuis le backend
  Future<void> _loadRegionsData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Appel API : GET /api/admin/regions
      // Retourne { agriculteursByRegion: [...], parcellesByRegion: [...] }
      final result = await ApiService.getAdminRegions();
      setState(() {
        _agriculteursByRegion = result['agriculteursByRegion'] ?? [];
        _parcellesByRegion = result['parcellesByRegion'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Impossible de charger les données régionales.';
        _isLoading = false;
      });
    }
  }

  // Retourne le nombre d'agriculteurs ou parcelles pour une région donnée
  int _getCountForRegion(String region) {
    // Sélectionne la bonne liste selon le mode d'affichage actif
    final list = _viewMode == 'agriculteurs'
        ? _agriculteursByRegion
        : _parcellesByRegion;

    // Cherche la région dans la liste
    // firstWhere = retourne le premier élément qui correspond à la condition
    // orElse = retourne une valeur par défaut si rien n'est trouvé
    final item = list.firstWhere(
      (r) => (r['_id'] ?? '').toLowerCase() == region.toLowerCase(),
      orElse: () => {'count': 0},
    );

    return item['count'] ?? 0;
  }

  // Détermine la couleur du marqueur selon le nombre d'agriculteurs/parcelles
  // Plus il y en a, plus le marqueur est intense
  Color _getMarkerColor(int count) {
    if (count == 0)    return Colors.grey.shade300; // Gris = aucun
    if (count < 5)     return kAdminAccent.withOpacity(0.5); // Bleu clair = peu
    if (count < 15)    return kAdminSecondary; // Bleu = moyen
    if (count < 30)    return kAdminPrimary;   // Bleu foncé = beaucoup
    return const Color(0xFF0F2354);            // Bleu très foncé = très dense
  }

  // Détermine la taille du marqueur selon le nombre
  // Les régions avec plus d'activité ont des marqueurs plus grands
  double _getMarkerSize(int count) {
    if (count == 0)  return 20.0;
    if (count < 5)   return 28.0;
    if (count < 15)  return 38.0;
    if (count < 30)  return 48.0;
    return 58.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kAdminBackground,
      appBar: AppBar(
        backgroundColor: kAdminPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const Icon(Icons.map_outlined, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text('Carte des régions',
              style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        actions: [
          // Bouton recharger les données
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _loadRegionsData,
            tooltip: 'Recharger',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          // Cas 1 : Chargement
          ? const Center(child: CircularProgressIndicator(color: kAdminSecondary))
          : _errorMessage != null
              // Cas 2 : Erreur
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off_outlined, size: 60, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(_errorMessage!,
                        style: GoogleFonts.poppins(color: Colors.grey.shade500)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadRegionsData,
                        style: ElevatedButton.styleFrom(backgroundColor: kAdminSecondary),
                        child: Text('Réessayer',
                          style: GoogleFonts.poppins(color: Colors.white)),
                      ),
                    ],
                  ),
                )
              // Cas 3 : Affiche la carte
              : Column(
                  children: [
                    // ── Sélecteur de mode (Agriculteurs / Parcelles) ──────
                    Container(
                      color: kAdminPrimary,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        children: [
                          // Bouton Agriculteurs
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _viewMode = 'agriculteurs'),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: _viewMode == 'agriculteurs'
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white38),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.people_outline,
                                      size: 16,
                                      color: _viewMode == 'agriculteurs'
                                          ? kAdminPrimary
                                          : Colors.white70),
                                    const SizedBox(width: 6),
                                    Text('Agriculteurs',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _viewMode == 'agriculteurs'
                                            ? kAdminPrimary
                                            : Colors.white70)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Bouton Parcelles
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _viewMode = 'parcelles'),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: _viewMode == 'parcelles'
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white38),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.landscape_outlined,
                                      size: 16,
                                      color: _viewMode == 'parcelles'
                                          ? kAdminPrimary
                                          : Colors.white70),
                                    const SizedBox(width: 6),
                                    Text('Parcelles',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _viewMode == 'parcelles'
                                            ? kAdminPrimary
                                            : Colors.white70)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── CARTE INTERACTIVE ────────────────────────────────
                    Expanded(
                      flex: 3, // La carte prend 3/4 de l'espace
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          // Centre de la Tunisie
                          initialCenter: LatLng(34.0, 9.0),
                          initialZoom: 6.0, // Zoom initial pour voir toute la Tunisie
                          minZoom: 5.0,     // Zoom minimum (pas trop dézoomé)
                          maxZoom: 12.0,    // Zoom maximum (pas trop zoomé)
                        ),
                        children: [
                          // ── Couche tuiles OpenStreetMap ──────────────
                          // TileLayer = fond de carte téléchargé depuis internet
                          // OpenStreetMap est gratuit et ne nécessite pas de clé API
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            // {z} = niveau de zoom, {x} et {y} = coordonnées de la tuile
                            userAgentPackageName: 'com.agritn.smart',
                          ),

                          // ── Couche marqueurs ─────────────────────────
                          // MarkerLayer = affiche des marqueurs sur la carte
                          MarkerLayer(
                            markers: _regionsCoords.entries.map((entry) {
                              final region = entry.key;   // Nom de la région
                              final coords = entry.value; // Coordonnées GPS
                              final count = _getCountForRegion(region);
                              final color = _getMarkerColor(count);
                              final size = _getMarkerSize(count);

                              // Crée un marqueur pour chaque région
                              return Marker(
                                point: coords, // Position GPS du marqueur
                                width: size,   // Largeur du marqueur (varie selon count)
                                height: size,  // Hauteur du marqueur
                                child: GestureDetector(
                                  // Au clic sur un marqueur → affiche le détail
                                  onTap: () => _showRegionDetail(region, count),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle, // Forme circulaire
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: color.withOpacity(0.4),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: count > 0
                                          // Affiche le nombre si > 0
                                          ? Text(
                                              '$count',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: size * 0.3,
                                                // Taille de texte proportionnelle au marqueur
                                                fontWeight: FontWeight.bold,
                                              ),
                                            )
                                          // Affiche un point si = 0
                                          : Container(
                                              width: 6, height: 6,
                                              decoration: const BoxDecoration(
                                                color: Colors.grey,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                    // ── LÉGENDE ──────────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                      color: kAdminCard,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Légende — densité par région',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: kAdminPrimary,
                            )),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildLegendItem(Colors.grey.shade300, 'Aucun'),
                              _buildLegendItem(
                                kAdminAccent.withOpacity(0.5), '1-4'),
                              _buildLegendItem(kAdminSecondary, '5-14'),
                              _buildLegendItem(kAdminPrimary, '15-29'),
                              _buildLegendItem(
                                const Color(0xFF0F2354), '30+'),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── CLASSEMENT TOP RÉGIONS ────────────────────────────
                    Expanded(
                      flex: 2, // Le classement prend 2/4 de l'espace
                      child: Container(
                        color: kAdminBackground,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: Text(
                                'Top régions — ${_viewMode == 'agriculteurs' ? 'Agriculteurs' : 'Parcelles'}',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: kAdminPrimary,
                                )),
                            ),
                            Expanded(
                              child: _buildTopRegionsList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  // ── Widget : Liste du classement des régions ──────────────────────────
  Widget _buildTopRegionsList() {
    // Sélectionne la liste selon le mode actif
    final list = _viewMode == 'agriculteurs'
        ? _agriculteursByRegion
        : _parcellesByRegion;

    if (list.isEmpty) {
      return Center(
        child: Text('Aucune donnée disponible',
          style: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 13)),
      );
    }

    // Affiche les 5 premières régions
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: list.length > 5 ? 5 : list.length, // Max 5 régions
      itemBuilder: (context, index) {
        final item = list[index];
        final region = item['_id'] ?? 'Inconnue';
        final count = item['count'] ?? 0;

        // Calcule le pourcentage par rapport au premier (le plus grand)
        final maxCount = (list[0]['count'] ?? 1) as int;
        final pct = count / maxCount; // Entre 0.0 et 1.0

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: kAdminCard,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              // Rang (1er, 2ème, 3ème...)
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: index == 0
                      ? const Color(0xFFFFD700) // Or pour le 1er
                      : index == 1
                          ? const Color(0xFFC0C0C0) // Argent pour le 2ème
                          : index == 2
                              ? const Color(0xFFCD7F32) // Bronze pour le 3ème
                              : kAdminBackground,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text('${index + 1}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: index < 3 ? Colors.white : Colors.grey,
                    )),
                ),
              ),
              const SizedBox(width: 10),
              // Nom de la région + barre de progression
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(region,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: kAdminPrimary,
                          )),
                        Text('$count',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: kAdminSecondary,
                          )),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Barre de progression proportionnelle
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: pct,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          kAdminSecondary),
                        minHeight: 5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: Duration(milliseconds: 80 * index));
      },
    );
  }

  // Affiche le détail d'une région dans un BottomSheet
  void _showRegionDetail(String region, int count) {
    // Cherche les données complètes de la région dans les deux listes
    final agriculteurs = _agriculteursByRegion
        .firstWhere((r) => (r['_id'] ?? '') == region,
            orElse: () => {'count': 0})['count'] ?? 0;
    final parcelles = _parcellesByRegion
        .firstWhere((r) => (r['_id'] ?? '') == region,
            orElse: () => {'count': 0})['count'] ?? 0;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Barre de poignée
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
            )),
            const SizedBox(height: 16),
            // Icône + nom de la région
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kAdminSecondary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.location_on, color: kAdminSecondary, size: 24),
                ),
                const SizedBox(width: 12),
                Text(region,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kAdminPrimary,
                  )),
              ],
            ),
            const SizedBox(height: 20),
            // Stats de la région
            Row(
              children: [
                Expanded(
                  child: _buildRegionStatCard(
                    icon: Icons.people_outline,
                    label: 'Agriculteurs',
                    value: '$agriculteurs',
                    color: kAdminSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildRegionStatCard(
                    icon: Icons.landscape_outlined,
                    label: 'Parcelles',
                    value: '$parcelles',
                    color: kAdminSuccess,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Bouton centrer la carte sur cette région
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx); // Ferme le BottomSheet
                  // Déplace la carte vers la région sélectionnée
                  final coords = _regionsCoords[region];
                  if (coords != null) {
                    _mapController.move(coords, 9.0); // Zoom sur la région
                  }
                },
                icon: const Icon(Icons.center_focus_strong, color: Colors.white),
                label: Text('Centrer sur $region',
                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAdminSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Widget : Carte stat dans le BottomSheet région ────────────────────
  Widget _buildRegionStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(value,
            style: GoogleFonts.poppins(
              fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(label,
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  // ── Widget : Item de la légende ───────────────────────────────────────
  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 16, height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300, width: 0.5),
          ),
        ),
        const SizedBox(width: 4),
        Text(label,
          style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600)),
      ],
    );
  }
}