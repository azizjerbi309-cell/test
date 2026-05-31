import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import 'admin_dashboard_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : admin_users_screen.dart
// RÔLE    : Page 2 du dashboard admin — Gestion des agriculteurs
//           Données 100% dynamiques depuis MongoDB via ApiService
//           Fonctionnalités :
//           - Liste tous les agriculteurs (GET /api/admin/users)
//           - Recherche en temps réel par nom/prénom/email
//           - Filtre par statut (tous/actifs/inactifs)
//           - Voir profil détaillé (BottomSheet)
//           - Modifier un compte (PUT /api/admin/users/:id)
//           - Activer/Désactiver (PUT /api/admin/users/:id/toggle)
//           - Supprimer définitivement (DELETE /api/admin/users/:id)
//           - Pull to refresh pour actualiser
// ═══════════════════════════════════════════════════════════════════════

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {

  // ── Variables d'état ──────────────────────────────────────────────────
  bool          _isLoading    = true;   // true = affiche le spinner de chargement
  String?       _errorMessage;          // Message d'erreur si appel API échoue
  List<dynamic> _users        = [];     // Liste des agriculteurs depuis MongoDB
  String        _searchQuery  = '';     // Texte tapé dans la barre de recherche
  String        _filterStatut = 'tous'; // Filtre actif : 'tous' | 'actif' | 'inactif'

  @override
  void initState() {
    super.initState();
    _loadUsers(); // Charge les utilisateurs dès l'ouverture de la page
  }

  // ── Charge les utilisateurs depuis le backend Node.js ─────────────────
  // Appelle GET /api/admin/users défini dans adminRoutes.js
  // Nécessite un token JWT admin dans le header Authorization
  Future<void> _loadUsers() async {
    setState(() {
      _isLoading    = true;  // Active le spinner
      _errorMessage = null;  // Réinitialise l'erreur précédente
    });
    try {
      final data = await ApiService.getAdminUsers();
      setState(() {
        // Le backend retourne { users: [...] } ou { agriculteurs: [...] }
        // On essaie les deux clés pour compatibilité
        _users     = data['users'] ?? data['agriculteurs'] ?? [];
        _isLoading = false; // Désactive le spinner
      });
    } catch (e) {
      // Affiche l'erreur et permet de réessayer
      setState(() {
        _errorMessage = 'Impossible de charger les agriculteurs.\nVérifiez votre connexion.';
        _isLoading    = false;
      });
    }
  }

  // ── Active ou désactive un compte agriculteur ─────────────────────────
  // Appelle PUT /api/admin/users/:id/toggle défini dans adminRoutes.js
  // Utilise la mise à jour optimiste pour une UX fluide
  Future<void> _toggleUser(String userId, String prenom, bool isActuel) async {
    try {
      await ApiService.toggleUserStatus(userId);
      // Mise à jour locale immédiate sans recharger toute la liste
      setState(() {
        final index = _users.indexWhere((u) => u['_id'] == userId);
        if (index >= 0) {
          _users[index]['isActive'] = !isActuel; // Inverse le statut
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            isActuel ? '🚫 Compte de $prenom désactivé'
                     : '✅ Compte de $prenom activé',
            style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: isActuel ? kAdminDanger : kAdminSuccess,
          duration: const Duration(seconds: 2)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('❌ Erreur : ${e.toString()}',
            style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: kAdminDanger));
      }
    }
  }

  // ── Supprime définitivement un compte agriculteur ─────────────────────
  // Appelle DELETE /api/admin/users/:id défini dans adminRoutes.js
  // Affiche un dialog de confirmation avant de supprimer (irréversible)
  Future<void> _deleteUser(String userId, String prenom, String nom) async {
    // Dialog de confirmation — évite les suppressions accidentelles
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Supprimer le compte ?', style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold, color: kAdminDanger)),
        content: Text(
          'Voulez-vous vraiment supprimer le compte de $prenom $nom ?\n\n'
          '⚠️ Cette action est irréversible et supprimera aussi ses parcelles.',
          style: GoogleFonts.poppins(fontSize: 13, color: kAdminTextLight)),
        actions: [
          // Bouton Annuler — ferme le dialog sans rien faire
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: GoogleFonts.poppins(
              color: kAdminTextLight))),
          // Bouton Supprimer — confirme la suppression
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kAdminDanger,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
            child: Text('Supprimer', style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600))),
        ]));

    if (confirm != true) return; // L'admin a annulé — ne fait rien

    try {
      await ApiService.deleteAdminUser(userId);
      // Supprime localement sans recharger toute la liste
      setState(() => _users.removeWhere((u) => u['_id'] == userId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('🗑️ Compte de $prenom $nom supprimé',
            style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: kAdminDanger,
          duration: const Duration(seconds: 2)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('❌ Erreur : ${e.toString()}',
            style: GoogleFonts.poppins(color: Colors.white)),
          backgroundColor: kAdminDanger));
      }
    }
  }

  // ── Ouvre le formulaire de modification d'un agriculteur ──────────────
  // Affiche un AlertDialog avec les champs pré-remplis depuis MongoDB
  // Appelle PUT /api/admin/users/:id après confirmation
  void _showEditForm(Map<String, dynamic> user) {
    final String userId = user['_id']?.toString() ?? '';

    // Contrôleurs pré-remplis avec les données actuelles de MongoDB
    final nomCtrl    = TextEditingController(text: user['nom']?.toString()       ?? '');
    final prenomCtrl = TextEditingController(text: user['prenom']?.toString()    ?? '');
    final emailCtrl  = TextEditingController(text: user['email']?.toString()     ?? '');
    final telCtrl    = TextEditingController(text: user['telephone']?.toString() ?? '');
    final regionCtrl = TextEditingController(
      text: (user['region'] ?? user['localisation']?['region'])?.toString() ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(children: [
          const Text('✏️', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Text('Modifier le profil', style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold, color: kAdminText, fontSize: 15)),
        ]),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Champ Prénom
            _editField(prenomCtrl, 'Prénom', Icons.person_outline),
            const SizedBox(height: 10),
            // Champ Nom
            _editField(nomCtrl, 'Nom', Icons.person_outline),
            const SizedBox(height: 10),
            // Champ Email
            _editField(emailCtrl, 'Email', Icons.email_outlined,
              type: TextInputType.emailAddress),
            const SizedBox(height: 10),
            // Champ Téléphone
            _editField(telCtrl, 'Téléphone', Icons.phone_outlined,
              type: TextInputType.phone),
            const SizedBox(height: 10),
            // Champ Région
            _editField(regionCtrl, 'Région', Icons.location_on_outlined),
          ])),
        actions: [
          // Bouton Annuler
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Annuler', style: GoogleFonts.poppins(
              color: kAdminTextLight))),
          // Bouton Enregistrer — appelle l'API de modification
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx); // Ferme le dialog d'abord
              await _saveEdit(userId, {
                'nom':       nomCtrl.text.trim(),
                'prenom':    prenomCtrl.text.trim(),
                'email':     emailCtrl.text.trim(),
                'telephone': telCtrl.text.trim(),
                'region':    regionCtrl.text.trim(),
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: kAdminSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
            child: Text('💾 Enregistrer', style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600))),
        ]));
  }

  // ── Champ de saisie réutilisable pour le formulaire de modification ────
  // Paramètre type = type de clavier (texte, email, téléphone...)
  Widget _editField(TextEditingController ctrl, String label, IconData icon,
      {TextInputType type = TextInputType.text}) {
    return TextField(
      controller: ctrl,       // Contrôleur qui gère la valeur du champ
      keyboardType: type,     // Type de clavier affiché sur mobile
      style: GoogleFonts.poppins(fontSize: 13, color: kAdminText),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: kAdminTextLight, fontSize: 12),
        prefixIcon: Icon(icon, size: 18, color: kAdminAccent),
        filled: true,
        fillColor: kAdminBackground, // Fond vert très pâle
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: kAdminBorder)), // Bordure verte pâle
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: kAdminAccent, width: 2)), // Vert vif quand actif
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12, vertical: 10)));
  }

  // ── Sauvegarde la modification via l'API backend ──────────────────────
  // Appelle PUT /api/admin/users/:id avec les nouvelles données
  // Met à jour localement sans recharger toute la liste (UX fluide)
  // ── Sauvegarde la modification via l'API backend ──────────────────────
// Appelle PUT /api/admin/users/:id avec les nouvelles données
// Met à jour localement sans recharger toute la liste (UX fluide)
Future<void> _saveEdit(String userId, Map<String, dynamic> data) async {
  try {
    await ApiService.updateAdminUser(userId, data);

    // Mise à jour locale — on recast explicitement en Map<String, dynamic>
    // pour éviter l'erreur LinkedMap<dynamic, dynamic>
    setState(() {
      final index = _users.indexWhere((u) => u['_id'] == userId);
      if (index >= 0) {
        // Map.from() force la conversion en Map<String, dynamic>
        final updated = Map<String, dynamic>.from(_users[index]);
        // Met à jour seulement les champs modifiés
        data.forEach((key, value) {
          updated[key] = value;
        });
        _users[index] = updated;
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ Profil modifié avec succès',
          style: GoogleFonts.poppins(color: Colors.white)),
        backgroundColor: kAdminSuccess,
        duration: const Duration(seconds: 2)));
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('❌ Erreur : ${e.toString()}',
          style: GoogleFonts.poppins(color: Colors.white)),
        backgroundColor: kAdminDanger));
    }
  }
}

  // ── Getter filteredUsers — recalculé à chaque setState ────────────────
  // Filtre la liste selon la recherche ET le statut sélectionné
  List<dynamic> get _filteredUsers {
    return _users.where((u) {
      // Filtre par texte — cherche dans nom, prénom et email
      final query      = _searchQuery.toLowerCase();
      final matchQuery = query.isEmpty ||
          (u['nom']    ?? '').toLowerCase().contains(query) ||
          (u['prenom'] ?? '').toLowerCase().contains(query) ||
          (u['email']  ?? '').toLowerCase().contains(query);

      // Filtre par statut du compte (actif ou inactif)
      final isActive    = u['isActive'] ?? true;
      final matchStatut = _filterStatut == 'tous' ||
          (_filterStatut == 'actif'   && isActive) ||
          (_filterStatut == 'inactif' && !isActive);

      // L'utilisateur doit correspondre aux DEUX filtres
      return matchQuery && matchStatut;
    }).toList();
  }

  // ── Compteurs dynamiques calculés depuis la liste _users ──────────────
  int get _nbActifs   => _users.where((u) => u['isActive'] == true).length;
  int get _nbInactifs => _users.where((u) => u['isActive'] != true).length;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _buildHeader(),  // En-tête vert avec stats + recherche + filtres
      Expanded(child: _isLoading
          ? _buildLoading()         // Spinner pendant le chargement
          : _errorMessage != null
              ? _buildError()       // Écran d'erreur avec réessayer
              : _buildContent()),   // Liste des agriculteurs filtrée
    ]);
  }

  // ── En-tête avec dégradé vert + stats + recherche + filtres ──────────
  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [kAdminPrimary, kAdminSecondary], // Dégradé vert agriculture
          begin: Alignment.topLeft, end: Alignment.bottomRight)),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Titre + bouton actualiser ─────────────────────────────
        Row(children: [
          const Text('👨‍🌾', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Gestion des agriculteurs', style: GoogleFonts.poppins(
              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            Text('${_users.length} agriculteurs enregistrés',
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.white60)),
          ])),
          // Bouton actualiser — recharge depuis MongoDB
          GestureDetector(
            onTap: _loadUsers,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.refresh, color: Colors.white, size: 18))),
        ]),
        const SizedBox(height: 10),

        // ── Mini stats dynamiques ─────────────────────────────────
        // Affichées seulement si des données sont chargées
        if (!_isLoading && _users.isNotEmpty)
          Row(children: [
            _buildMiniStat('Total',    '${_users.length}', Colors.white),
            const SizedBox(width: 8),
            _buildMiniStat('Actifs',   '$_nbActifs',   kAdminLight),
            const SizedBox(width: 8),
            _buildMiniStat('Inactifs', '$_nbInactifs', Colors.red.shade200),
          ]),
        const SizedBox(height: 10),

        // ── Barre de recherche ────────────────────────────────────
        // onChanged déclenche setState → _filteredUsers se recalcule
        Container(
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10)),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Rechercher par nom, prénom ou email...',
              hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 12),
              prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 17),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10)))),
        const SizedBox(height: 8),

        // ── Chips de filtre par statut ────────────────────────────
        Row(children: [
          _buildFilterChip('tous',    'Tous'),
          const SizedBox(width: 6),
          _buildFilterChip('actif',   'Actifs'),
          const SizedBox(width: 6),
          _buildFilterChip('inactif', 'Inactifs'),
        ]),
      ]));
  }

  // ── Mini statistique dans le header ──────────────────────────────────
  Widget _buildMiniStat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        Text(value, style: GoogleFonts.poppins(
          color: color, fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.poppins(
          color: Colors.white60, fontSize: 10)),
      ]));
  }

  // ── Chip de filtre — AnimatedContainer pour transition fluide ─────────
  Widget _buildFilterChip(String value, String label) {
    final isSelected = _filterStatut == value;
    return GestureDetector(
      onTap: () => setState(() => _filterStatut = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          // Fond blanc si sélectionné, transparent sinon
          color: isSelected ? Colors.white : Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: GoogleFonts.poppins(
          fontSize: 11, fontWeight: FontWeight.w600,
          color: isSelected ? kAdminSecondary : Colors.white70))));
  }

  // ── Spinner de chargement ─────────────────────────────────────────────
  Widget _buildLoading() {
    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center, children: [
      CircularProgressIndicator(color: kAdminAccent),
      const SizedBox(height: 12),
      Text('Chargement des agriculteurs...',
        style: GoogleFonts.poppins(color: kAdminTextLight, fontSize: 13)),
    ]));
  }

  // ── Écran d'erreur avec bouton réessayer ──────────────────────────────
  Widget _buildError() {
    return Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🌵', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text(_errorMessage!, style: GoogleFonts.poppins(
          color: kAdminTextLight, fontSize: 13), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _loadUsers, // Réessaie le chargement
          icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
          label: Text('Réessayer',
            style: GoogleFonts.poppins(color: Colors.white)),
          style: ElevatedButton.styleFrom(backgroundColor: kAdminSecondary)),
      ])));
  }

  // ── Contenu principal — liste filtrée des agriculteurs ────────────────
  Widget _buildContent() {
    final filtered = _filteredUsers; // Récupère la liste après filtrage

    // Aucun résultat trouvé
    if (filtered.isEmpty) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('🔍', style: TextStyle(fontSize: 40)),
        const SizedBox(height: 12),
        Text(
          _searchQuery.isNotEmpty
              ? 'Aucun résultat pour "$_searchQuery"'
              : 'Aucun agriculteur trouvé',
          style: GoogleFonts.poppins(color: kAdminTextLight, fontSize: 13)),
      ]));
    }

    // RefreshIndicator = tire vers le bas pour recharger depuis MongoDB
    return RefreshIndicator(
      onRefresh: _loadUsers,
      color: kAdminAccent,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: filtered.length,
        itemBuilder: (context, index) =>
            _buildUserCard(filtered[index], index)));
  }

  // ── Card d'un agriculteur avec 4 boutons d'action ─────────────────────
  Widget _buildUserCard(Map<String, dynamic> user, int index) {
    // Extraction sécurisée — .toString() évite les erreurs si le type est int
    final bool   isActive = user['isActive'] ?? true;
    final String userId   = user['_id']?.toString()    ?? '';
    final String prenom   = user['prenom']?.toString() ?? '';
    final String nom      = user['nom']?.toString()    ?? '';
    final String email    = user['email']?.toString()  ?? '';
    final String role     = user['role']?.toString()   ?? 'agriculteur';

    // Initiales pour l'avatar (ex: "EK" pour Eya Khamlia)
    final String initiales =
        '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'
        .toUpperCase();

    // Formate createdAt MongoDB (ISO 8601) → date lisible DD/MM/YYYY
    String dateInscription = '--';
    try {
      final d = DateTime.parse(user['createdAt'] ?? '');
      dateInscription = '${d.day}/${d.month}/${d.year}';
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kAdminCard, // Fond blanc
        borderRadius: BorderRadius.circular(14),
        // Bordure rouge si compte inactif — alerte visuelle pour l'admin
        border: Border.all(
          color: isActive ? kAdminBorder : kAdminDanger.withOpacity(0.25)),
        boxShadow: [BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 8, offset: const Offset(0, 3))]),
      child: Column(children: [

        // ── Ligne principale : avatar + infos + badge statut ──────
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            // Avatar avec initiales — couleur selon statut du compte
            CircleAvatar(
              backgroundColor: isActive
                  ? kAdminAccent.withOpacity(0.2)  // Vert si actif
                  : Colors.grey.shade200,            // Gris si inactif
              radius: 24,
              child: Text(initiales, style: GoogleFonts.poppins(
                color: isActive ? kAdminSecondary : Colors.grey,
                fontWeight: FontWeight.bold, fontSize: 14))),
            const SizedBox(width: 12),
            // Informations textuelles de l'agriculteur
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Nom complet
              Text('$prenom $nom', style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, fontSize: 13, color: kAdminText)),
              // Email
              Text(email, style: GoogleFonts.poppins(
                fontSize: 11, color: kAdminTextLight),
                overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Row(children: [
                // Icône + date d'inscription
                Icon(Icons.calendar_today_outlined,
                  size: 10, color: kAdminTextLight),
                const SizedBox(width: 3),
                Text('Inscrit le $dateInscription',
                  style: GoogleFonts.poppins(
                    fontSize: 9, color: kAdminTextLight)),
                const SizedBox(width: 8),
                // Badge rôle (agriculteur / admin)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: kAdminAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6)),
                  child: Text(role, style: GoogleFonts.poppins(
                    fontSize: 8, color: kAdminSecondary,
                    fontWeight: FontWeight.w600))),
              ]),
            ])),
            // Badge statut actif/inactif
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isActive
                    ? kAdminSuccess.withOpacity(0.1)
                    : kAdminDanger.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20)),
              child: Text(isActive ? '● Actif' : '○ Inactif',
                style: GoogleFonts.poppins(
                  fontSize: 10, fontWeight: FontWeight.w600,
                  color: isActive ? kAdminSuccess : kAdminDanger))),
          ])),

        // ── Séparateur + 4 boutons d'action ───────────────────────
        Divider(height: 1, color: kAdminBorder),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            // Bouton 1 : Voir le profil détaillé
            _actionBtn(
              icon:  Icons.visibility_outlined,
              label: 'Profil',
              color: kAdminAccent,
              onTap: () => _showProfile(user)),
            const SizedBox(width: 6),
            // Bouton 2 : Modifier les informations
            _actionBtn(
              icon:  Icons.edit_outlined,
              label: 'Modifier',
              color: kAdminSecondary,
              onTap: () => _showEditForm(user)),
            const SizedBox(width: 6),
            // Bouton 3 : Activer ou désactiver le compte
            _actionBtn(
              icon:  isActive ? Icons.block_outlined : Icons.check_circle_outline,
              label: isActive ? 'Désactiver' : 'Activer',
              color: isActive ? kAdminWarning : kAdminSuccess,
              onTap: () => _toggleUser(userId, prenom, isActive)),
            const SizedBox(width: 6),
            // Bouton 4 : Supprimer définitivement le compte
            _actionBtn(
              icon:  Icons.delete_outline,
              label: 'Supprimer',
              color: kAdminDanger,
              onTap: () => _deleteUser(userId, prenom, nom)),
          ])),
      ]),
    ).animate()
     .fadeIn(delay: Duration(milliseconds: 60 * index)) // Apparition décalée
     .slideY(begin: 0.1); // Légère glisse depuis le bas
  }

  // ── Bouton d'action compact et réutilisable ───────────────────────────
  // Utilisé pour les 4 boutons de chaque card agriculteur
  Widget _actionBtn({
    required IconData    icon,    // Icône Material à afficher
    required String      label,   // Texte sous l'icône
    required Color       color,   // Couleur du bouton (vert, orange, rouge...)
    required VoidCallback onTap,  // Fonction appelée au clic
  }) {
    return Expanded( // Expanded = prend une part égale de la largeur disponible
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color:  color.withOpacity(0.08),   // Fond coloré très transparent
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.2))), // Bordure colorée
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(label, style: GoogleFonts.poppins(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
          ]))));
  }

  // ── BottomSheet — Profil détaillé de l'agriculteur ───────────────────
  // showModalBottomSheet = panneau qui monte depuis le bas de l'écran
  void _showProfile(Map<String, dynamic> user) {
    // Extraction sécurisée avec .toString() pour éviter les erreurs de type
    final bool   isActive  = user['isActive']  ?? true;
    final String prenom    = user['prenom']?.toString()    ?? '';
    final String nom       = user['nom']?.toString()       ?? '';
    final String email     = user['email']?.toString()     ?? '';
    final String telephone = user['telephone']?.toString() ?? '--';
    // Région peut être dans 'region' ou 'localisation.region' selon le schéma
    final String region    = user['region']?.toString() ??
        user['localisation']?['region']?.toString() ?? '--';

    // Formate la date d'inscription MongoDB
    String dateInscription = '--';
    try {
      final d = DateTime.parse(user['createdAt'] ?? '');
      dateInscription = '${d.day}/${d.month}/${d.year}';
    } catch (_) {}

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Permet d'ajuster la hauteur au contenu
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Barre de poignée décorative (indique que le panneau est glissable)
          Container(width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          // Grand avatar avec initiales
          CircleAvatar(
            backgroundColor: kAdminAccent.withOpacity(0.2), radius: 32,
            child: Text(
              '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}'
              .toUpperCase(),
              style: GoogleFonts.poppins(
                color: kAdminSecondary, fontWeight: FontWeight.bold,
                fontSize: 22))),
          const SizedBox(height: 10),
          // Nom complet
          Text('$prenom $nom', style: GoogleFonts.poppins(
            fontSize: 17, fontWeight: FontWeight.bold, color: kAdminText)),
          // Email
          Text(email, style: GoogleFonts.poppins(
            fontSize: 12, color: kAdminTextLight)),
          const SizedBox(height: 12),
          // Badge statut coloré
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: isActive
                  ? kAdminSuccess.withOpacity(0.1)
                  : kAdminDanger.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20)),
            child: Text(isActive ? '● Compte actif' : '○ Compte inactif',
              style: GoogleFonts.poppins(
                color: isActive ? kAdminSuccess : kAdminDanger,
                fontWeight: FontWeight.w600, fontSize: 12))),
          const SizedBox(height: 16),
          Divider(color: kAdminBorder),
          const SizedBox(height: 10),
          // Lignes d'informations détaillées depuis MongoDB
          _profileRow('📅', 'Date d\'inscription', dateInscription),
          _profileRow('📍', 'Région',              region),
          _profileRow('📞', 'Téléphone',           telephone),
          _profileRow('🎭', 'Rôle',                user['role']?.toString() ?? 'agriculteur'),
          const SizedBox(height: 20),
        ])));
  }

  // ── Ligne d'information dans le BottomSheet ───────────────────────────
  // Affiche : emoji | label | valeur
  Widget _profileRow(String emoji, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 10),
        Text('$label : ', style: GoogleFonts.poppins(
          fontSize: 12, color: kAdminTextLight)),
        Expanded(child: Text(value, style: GoogleFonts.poppins(
          fontSize: 12, fontWeight: FontWeight.w600, color: kAdminText),
          overflow: TextOverflow.ellipsis)), // Coupe le texte si trop long
      ]));
  }
}