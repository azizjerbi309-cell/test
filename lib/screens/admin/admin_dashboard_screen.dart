import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../auth/login_screen.dart';
import 'admin_home_screen.dart';
import 'admin_users_screen.dart';
import 'admin_parcelles_screen.dart';
import 'Agent ia screen.dart';
import 'admin_map_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : admin_dashboard_screen.dart
// RÔLE    : Structure de navigation principale du dashboard admin
//           Palette verte agricole — orientée décisions agricoles
//           Sidebar togglable (bouton menu) + layout responsive
// ═══════════════════════════════════════════════════════════════════════

// ── Palette verte agricole tunisienne ────────────────────────────────
// Inspirée des champs et oliviers tunisiens — lisible pour le jury
const Color kAdminPrimary    = Color(0xFF1B5E20); // Vert foncé — oliviers
const Color kAdminSecondary  = Color(0xFF2E7D32); // Vert agriculture
const Color kAdminAccent     = Color(0xFF66BB6A); // Vert clair — feuilles
const Color kAdminLight      = Color(0xFFA5D6A7); // Vert très clair — pâturage
const Color kAdminBackground = Color(0xFFF1F8E9); // Fond vert très pâle
const Color kAdminCard       = Colors.white;       // Blanc pur — cartes
const Color kAdminSuccess    = Color(0xFF388E3C); // Vert succès
const Color kAdminWarning    = Color(0xFFF57F17); // Ambre — alertes culture
const Color kAdminDanger     = Color(0xFFC62828); // Rouge — maladie critique
const Color kAdminText       = Color(0xFF1B2027); // Texte principal
const Color kAdminTextLight  = Color(0xFF607D8B); // Texte secondaire
const Color kAdminBorder     = Color(0xFFDCEDC8); // Bordure verte pâle

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  int    _selectedIndex = 0;
  String _adminName     = 'Admin';
  bool   _sidebarOpen   = true; // Sidebar togglable comme Claude.ai

  // Animation pour ouvrir/fermer la sidebar en douceur
  late AnimationController _sidebarController;
  late Animation<double>    _sidebarAnim;

  // ── Les 5 pages du dashboard ──────────────────────────────────────────
  final List<Widget> _pages = [
  const AdminHomeScreen(),
  const AdminUsersScreen(),
  const AdminParcellesScreen(),
  const AgentIAScreen(),
  const AdminMapScreen(),
];
  // ── Labels et icônes du menu — orientés agriculture ───────────────────
  final List<Map<String, dynamic>> _menuItems = [
    {'icon': Icons.dashboard_outlined,   'iconActive': Icons.dashboard,        'label': 'Tableau de bord'},
    {'icon': Icons.people_outline,       'iconActive': Icons.people,            'label': 'Agriculteurs'},
    {'icon': Icons.grass_outlined,       'iconActive': Icons.grass,             'label': 'Parcelles'},
    {'icon': Icons.psychology_outlined,  'iconActive': Icons.psychology,        'label': 'Assistant IA'},
    {'icon': Icons.map_outlined,         'iconActive': Icons.map,               'label': 'Carte'},
  ];

  @override
  void initState() {
    super.initState();
    _loadAdminInfo();
    _sidebarController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 280));
    _sidebarAnim = CurvedAnimation(
      parent: _sidebarController, curve: Curves.easeInOut);
    _sidebarController.forward();
  }

  @override
  void dispose() {
    _sidebarController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminInfo() async {
    final user = await ApiService.getUser();
    if (user != null && mounted) {
      setState(() =>
        _adminName = '${user['prenom'] ?? ''} ${user['nom'] ?? ''}'.trim());
    }
  }

  // ── Toggle sidebar ouvert/fermé ───────────────────────────────────────
  void _toggleSidebar() {
    setState(() => _sidebarOpen = !_sidebarOpen);
    _sidebarOpen
        ? _sidebarController.forward()
        : _sidebarController.reverse();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Déconnexion', style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold, color: kAdminText)),
        content: Text('Voulez-vous vraiment vous déconnecter ?',
          style: GoogleFonts.poppins(fontSize: 13, color: kAdminTextLight)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Annuler', style: GoogleFonts.poppins(
              color: kAdminTextLight))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kAdminDanger,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
            child: Text('Déconnecter', style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600))),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.deleteToken();
      if (mounted) {
        Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width > 800;
    return isWide ? _buildWideLayout() : _buildNarrowLayout();
  }

// ── LAYOUT MOBILE ────────────────────────────────────────────────────
Widget _buildNarrowLayout() {
  return Scaffold(
    backgroundColor: kAdminBackground,
    appBar: _buildAppBar(),
    // La clé ValueKey force Flutter à recréer le widget quand l'index change
    // Sans ça, Flutter réutilise le widget existant sans le recharger
    body: KeyedSubtree(
      key: ValueKey(_selectedIndex),
      child: _pages[_selectedIndex]),
    bottomNavigationBar: _buildBottomNav(),
  );
}

// ── LAYOUT WEB/TABLETTE ───────────────────────────────────────────────
Widget _buildWideLayout() {
  return Scaffold(
    backgroundColor: kAdminBackground,
    body: Row(children: [
      AnimatedBuilder(
        animation: _sidebarAnim,
        builder: (context, child) => SizedBox(
          width: _sidebarAnim.value * 240,
          child: _sidebarAnim.value > 0.05
              ? ClipRect(child: child)
              : const SizedBox.shrink()),
        child: _buildSidebar()),
      Expanded(child: Column(children: [
        _buildTopBar(),
        // ValueKey(_selectedIndex) = recrée le widget à chaque changement d'onglet
        // Cela force le initState() + _loadData() à se réexécuter
        Expanded(child: KeyedSubtree(
          key: ValueKey(_selectedIndex),
          child: _pages[_selectedIndex])),
      ])),
    ]),
  );
}

  // ── BARRE SUPÉRIEURE avec bouton toggle sidebar ───────────────────────
  Widget _buildTopBar() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: kAdminBorder))),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        // Bouton toggle — icône change selon état
        IconButton(
          onPressed: _toggleSidebar,
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              _sidebarOpen ? Icons.menu_open_rounded : Icons.menu_rounded,
              key: ValueKey(_sidebarOpen),
              color: kAdminSecondary, size: 22)),
          tooltip: _sidebarOpen ? 'Réduire le menu' : 'Afficher le menu'),
        const SizedBox(width: 4),
        // Titre de la page active
        Text(_menuItems[_selectedIndex]['label'] as String,
          style: GoogleFonts.poppins(
            fontSize: 15, fontWeight: FontWeight.bold, color: kAdminText)),
        const Spacer(),
        // Badge admin connecté
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: kAdminAccent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kAdminAccent.withOpacity(0.3))),
          child: Row(children: [
            CircleAvatar(backgroundColor: kAdminSecondary, radius: 11,
              child: Text(
                _adminName.isNotEmpty ? _adminName[0].toUpperCase() : 'A',
                style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 10,
                  fontWeight: FontWeight.bold))),
            const SizedBox(width: 8),
            Text(_adminName, style: GoogleFonts.poppins(
              fontSize: 12, fontWeight: FontWeight.w600, color: kAdminText)),
          ])),
        IconButton(
          onPressed: _logout,
          icon: Icon(Icons.logout_outlined, color: kAdminTextLight, size: 18),
          tooltip: 'Déconnexion'),
      ]),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kAdminSecondary, elevation: 0,
      title: Row(children: [
        const Text('🌿', style: TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Agri TN Smart', style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          Text('Tableau de bord admin', style: GoogleFonts.poppins(
            color: Colors.white60, fontSize: 9)),
        ]),
      ]),
      actions: [
        CircleAvatar(backgroundColor: kAdminPrimary, radius: 14,
          child: Text(_adminName.isNotEmpty ? _adminName[0].toUpperCase() : 'A',
            style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
        IconButton(icon: Icon(Icons.logout_outlined,
          color: Colors.white70, size: 18), onPressed: _logout),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: (i) => setState(() => _selectedIndex = i),
      type: BottomNavigationBarType.fixed,
      backgroundColor: kAdminSecondary,
      selectedItemColor: Colors.white,
      unselectedItemColor: Colors.white54,
      selectedLabelStyle: GoogleFonts.poppins(
        fontSize: 10, fontWeight: FontWeight.w600),
      unselectedLabelStyle: GoogleFonts.poppins(fontSize: 10),
      items: _menuItems.map((item) => BottomNavigationBarItem(
        icon: Icon(item['icon'] as IconData),
        activeIcon: Icon(item['iconActive'] as IconData),
        label: item['label'] as String,
      )).toList(),
    );
  }

  // ── SIDEBAR VERTE AGRICOLE ────────────────────────────────────────────
  Widget _buildSidebar() {
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: kAdminPrimary,
        border: Border(right: BorderSide(
          color: kAdminSecondary.withOpacity(0.3)))),
      child: Column(children: [

        // ── En-tête sidebar ──────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(16, 20, 12, 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(
              color: Colors.white.withOpacity(0.08)))),
          child: Row(children: [
            // Logo vert avec emoji agriculture
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: kAdminAccent,
                borderRadius: BorderRadius.circular(10)),
              child: const Center(child: Text('🌿',
                style: TextStyle(fontSize: 18)))),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Agri TN Smart', style: GoogleFonts.poppins(
                color: Colors.white, fontSize: 12,
                fontWeight: FontWeight.bold)),
              Text('Administration', style: GoogleFonts.poppins(
                color: kAdminLight.withOpacity(0.6), fontSize: 9)),
            ])),
            // Bouton fermer sidebar
            GestureDetector(
              onTap: _toggleSidebar,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(7)),
                child: const Icon(Icons.chevron_left,
                  color: Colors.white38, size: 14))),
          ])),

        // ── Card admin connecté ───────────────────────────────────────
        Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kAdminAccent.withOpacity(0.2))),
            child: Row(children: [
              CircleAvatar(backgroundColor: kAdminAccent, radius: 14,
                child: Text(
                  _adminName.isNotEmpty ? _adminName[0].toUpperCase() : 'A',
                  style: GoogleFonts.poppins(
                    color: Colors.white, fontWeight: FontWeight.bold,
                    fontSize: 11))),
              const SizedBox(width: 8),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_adminName, style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 11,
                  fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
                Text('Administrateur', style: GoogleFonts.poppins(
                  color: kAdminLight.withOpacity(0.7), fontSize: 9)),
              ])),
              // Point vert = en ligne
              Container(width: 6, height: 6,
                decoration: const BoxDecoration(
                  color: kAdminAccent, shape: BoxShape.circle)),
            ])),
        ),

        // ── Séparateur NAVIGATION ─────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
          child: Row(children: [
            Expanded(child: Container(
              height: 1, color: Colors.white.withOpacity(0.07))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('MENU', style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.2), fontSize: 8,
                fontWeight: FontWeight.w700, letterSpacing: 1.5))),
            Expanded(child: Container(
              height: 1, color: Colors.white.withOpacity(0.07))),
          ])),

        // ── Items menu ────────────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            itemCount: _menuItems.length,
            itemBuilder: (context, index) {
              final item       = _menuItems[index];
              final isSelected = _selectedIndex == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedIndex = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(bottom: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? kAdminAccent.withOpacity(0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: isSelected
                        ? Border(left: BorderSide(
                            color: kAdminAccent, width: 3))
                        : null),
                  child: Row(children: [
                    Icon(
                      isSelected
                          ? item['iconActive'] as IconData
                          : item['icon'] as IconData,
                      color: isSelected ? kAdminAccent : Colors.white38,
                      size: 17),
                    const SizedBox(width: 10),
                    Text(item['label'] as String,
                      style: GoogleFonts.poppins(
                        color: isSelected ? Colors.white : Colors.white54,
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w600 : FontWeight.normal)),
                  ])));
            })),

        // ── Déconnexion en bas ────────────────────────────────────────
        Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(
              color: Colors.white.withOpacity(0.07)))),
          child: ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18, vertical: 2),
            leading: const Icon(Icons.logout_outlined,
              color: Colors.white24, size: 16),
            title: Text('Déconnexion', style: GoogleFonts.poppins(
              color: Colors.white24, fontSize: 12)),
            onTap: _logout)),
        const SizedBox(height: 8),
      ]),
    );
  }
}