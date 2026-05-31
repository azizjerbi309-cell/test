import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:weather/weather.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/api_service.dart';
import 'profil_screen.dart';
import 'parcelles_screen.dart';
import 'donnees_agricoles_screen.dart';
import 'recommandations_screen.dart';
import 'analyse_ia_screen.dart';
import 'agent_ia_screen.dart';
import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';
import 'Irrigation choice screen.dart';
import 'irrigation_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String language;
  const DashboardScreen({super.key, this.language = 'FR'});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {

  void _afficherAlertes() {
    final alerts = [
      if (_weather != null && (_weather!.temperature?.celsius ?? 0) > 30)
        {
          'icon': '⚠️',
          'title': _t('Température élevée', 'درجة حرارة مرتفعة'),
          'message': _t(
            'Température ${_weather!.temperature?.celsius?.toStringAsFixed(0)}°C — Surveillez l\'irrigation.',
            'الحرارة ${_weather!.temperature?.celsius?.toStringAsFixed(0)}°C — راقب الري.'),
          'color': Colors.orange.shade400,
          'niveau': _t('Urgent', 'عاجل'),
        },
      {
        'icon': '🚨',
        'title': _t('Humidité du sol faible', 'رطوبة التربة منخفضة'),
        'message': _t(
          'Humidité à 38% — En dessous du seuil recommandé (50%).',
          'الرطوبة 38% — أقل من الحد الموصى به (50%).'),
        'color': Colors.red.shade400,
        'niveau': _t('Critique', 'حرج'),
      },
      {
        'icon': 'ℹ️',
        'title': _t('Conditions favorables', 'ظروف مواتية'),
        'message': _t(
          'Bon moment pour les travaux agricoles aujourd\'hui.',
          'وقت جيد للأعمال الزراعية اليوم.'),
        'color': Colors.blue.shade400,
        'niveau': _t('Info', 'معلومة'),
      },
    ];

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 30, offset: const Offset(0, 10))]),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2D5016), Color(0xFF4A7C2F)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24), topRight: Radius.circular(24))),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.notifications_active, color: Colors.white, size: 24)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_t('Alertes intelligentes', 'التنبيهات الذكية'),
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(_t('${alerts.length} alerte(s) active(s)', '${alerts.length} تنبيه نشط'),
                          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12)),
                      ])),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.close, color: Colors.white, size: 18))),
                  ]),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: alerts.asMap().entries.map((entry) {
                        final i = entry.key;
                        final alert = entry.value;
                        final color = alert['color'] as Color;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: color.withOpacity(0.25), width: 1.5)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(alert['icon'] as String, style: const TextStyle(fontSize: 26)),
                              const SizedBox(width: 12),
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Expanded(child: Text(alert['title'] as String,
                                      style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.bold, color: color))),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: color.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(20)),
                                      child: Text(alert['niveau'] as String,
                                        style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.bold, color: color))),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text(alert['message'] as String,
                                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600, height: 1.4)),
                                ])),
                            ])).animate()
                              .fadeIn(delay: Duration(milliseconds: 100 * i))
                              .slideY(begin: 0.2);
                      }).toList(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    width: double.infinity, height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2D5016),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: Text(_t('Fermer', 'إغلاق'),
                        style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  late String _lang;
  Map<String, dynamic>? _user;
  bool _modeIoT = false; // ← lu depuis SharedPreferences
  String _modeIrrigation = 'aucun'; // ← AJOUTE
  int _selectedIndex = 0;
  Weather? _weather;
  bool _weatherLoading = true;
  late AnimationController _weatherAnimController;
  late Animation<double> _weatherPulse;
  late AnimationController _bellController;

  final String _weatherApiKey = '1c585046f0496646c50b568aa7f42f09';

  final List<FlSpot> _humiditeData = const [
    FlSpot(0, 45), FlSpot(1, 50), FlSpot(2, 40),
    FlSpot(3, 55), FlSpot(4, 48), FlSpot(5, 42), FlSpot(6, 38),
  ];

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
    _loadUser();
    _loadWeather();
    _loadModeIoT(); // ← charge le weatherIoT sauvegardé
    _weatherAnimController = AnimationController(
      vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
    _weatherPulse = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _weatherAnimController, curve: Curves.easeInOut));
    _bellController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _weatherAnimController.dispose();
    _bellController.dispose();
    super.dispose();
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  Future<void> _loadUser() async {
    final user = await ApiService.getUser();
    setState(() => _user = user);
  }

  // ── Charge le weatherIoT depuis SharedPreferences ─────────────────────
Future<void> _loadModeIoT() async {
  final prefs = await SharedPreferences.getInstance();
  if (mounted) setState(() {
    _modeIoT = prefs.getBool('mode_iot') ?? false;
    _modeIrrigation = prefs.getString('mode_irrigation') ?? 'aucun'; // ← DANS le mounted
  });
}

  Future<void> _loadWeather() async {
    try {
      final wf = WeatherFactory(_weatherApiKey, language: Language.FRENCH);
      final weather = await wf.currentWeatherByCityName('Tunis');
      setState(() { _weather = weather; _weatherLoading = false; });
    } catch (e) {
      setState(() => _weatherLoading = false);
    }
  }
  // FONCTION À AJOUTER dans la classe _DashboardScreenState
void _gererIrrigation() {
  if (_modeIrrigation == 'automatique') {
    // Mode automatique → dialog informatif
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          const Text('⚡', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 8),
          Text(_t('Mode automatique', 'الوضع التلقائي'),
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016))),
        ]),
        content: Text(
          _t(
            'Vous êtes en weatherautomatique — l\'ESP32 irrigue seul.\nVoulez-vous passer en mode semi-automatique ?',
            'أنت في الوضع التلقائي — يقوم ESP32 بالري تلقائياً.\nهل تريد التحويل إلى الوضع شبه التلقائي؟'),
          style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade700)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t('Non', 'لا'),
              style: GoogleFonts.poppins(color: Colors.grey))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => IrrigationChoiceScreen(
                  language: _lang,
                  humiditeActuelle: 38.0,
                  nomParcelle: _t('Ma parcelle', 'قطعتي'),
                ),
              ));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D5016),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(_t('Oui, changer', 'نعم، تغيير'),
              style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  } else if (_modeIrrigation == 'semi_automatique') {
    // Mode semi-automatique → ouvre directement le formulaire d'irrigation
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => AjouterIrrigationScreen(language: _lang),
    ));
  } else {
    // Mode non configuré → commence le choix du mode
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => IrrigationChoiceScreen(
        language: _lang,
        humiditeActuelle: 38.0,
        nomParcelle: _t('Ma parcelle', 'قطعتي'),
      ),
    ));
  }
}

  IconData _getWeatherIcon(String? description) {
    if (description == null) return Icons.wb_sunny_outlined;
    if (description.contains('pluie') || description.contains('rain')) return Icons.water_drop_outlined;
    if (description.contains('nuage') || description.contains('cloud')) return Icons.cloud_outlined;
    if (description.contains('orage') || description.contains('storm')) return Icons.thunderstorm_outlined;
    if (description.contains('neige') || description.contains('snow')) return Icons.ac_unit_outlined;
    return Icons.wb_sunny_outlined;
  }

  List<Color> _getWeatherGradient(String? description) {
    if (description == null) return [const Color(0xFFFF8C00), const Color(0xFFFFD700)];
    if (description.contains('pluie') || description.contains('rain')) return [const Color(0xFF1565C0), const Color(0xFF42A5F5)];
    if (description.contains('nuage') || description.contains('cloud')) return [const Color(0xFF546E7A), const Color(0xFF90A4AE)];
    if (description.contains('orage') || description.contains('storm')) return [const Color(0xFF4A148C), const Color(0xFF7B1FA2)];
    return [const Color(0xFFFF8C00), const Color(0xFFFFD700)];
  }

  String _getDateActuelle() {
    final now = DateTime.now();
    final mois = ['Jan','Fév','Mar','Avr','Mai','Jun','Jul','Aoû','Sep','Oct','Nov','Déc'];
    return '${now.day} ${mois[now.month - 1]} ${now.year}';
  }

  int get _nombreAlertes {
    int count = 2;
    if (_weather != null && (_weather!.temperature?.celsius ?? 0) > 30) count++;
    return count;
  }

  Widget _buildCircularIndicator({
    required String label,
    required double value,
    required double maxValue,
    required Color color,
    required String unit,
  }) {
    final percentage = (value / maxValue).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))]),
      child: Column(children: [
        SizedBox(width: 60, height: 60,
          child: Stack(children: [
            CircularProgressIndicator(
              value: 1.0, strokeWidth: 6,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(color.withOpacity(0.1))),
            CircularProgressIndicator(
              value: percentage, strokeWidth: 6,
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color)),
            Center(child: Text('${value.toStringAsFixed(0)}$unit',
              style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.bold, color: color))),
          ])),
        const SizedBox(height: 8),
        Text(label, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
          textAlign: TextAlign.center),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => AgentIAScreen(language: _lang))),
          backgroundColor: const Color(0xFF2D5016),
          elevation: 6,
          icon: const Icon(Icons.smart_toy_outlined, color: Colors.white),
          label: Text(_t('Assistant IA', 'المساعد الذكي'),
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
        ).animate(onPlay: (c) => c.repeat(reverse: true))
         .scale(begin: const Offset(1.0, 1.0), end: const Offset(1.04, 1.04), duration: 1500.ms),
        body: CustomScrollView(
          slivers: [
            _buildSliverAppBar(),
              

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWeatherCard(),
                    const SizedBox(height: 20),
                    _buildStatsSection(),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity, height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => DonneesAgricolesScreen(language: _lang))),
                        icon: const Icon(Icons.bar_chart, color: Color(0xFF2D5016)),
                        label: Text(_t('📊 Voir les détails des statistiques', '📊 عرض تفاصيل الإحصائيات'),
                          style: GoogleFonts.poppins(color: const Color(0xFF2D5016), fontWeight: FontWeight.w600, fontSize: 13)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF2D5016), width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      ),
                    ).animate().fadeIn(delay: 500.ms),
                    const SizedBox(height: 20),
                    _buildAlertsSection(),
                    const SizedBox(height: 20),
                    _buildRecommendationsSection(),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity, height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => RecommandationsScreen(language: _lang))),
                        icon: const Icon(Icons.lightbulb_outline, color: Colors.white),
                        label: Text(_t('🌿 Voir plus de détails', '🌿 عرض المزيد من التفاصيل'),
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6B8F3E),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 4),
                      ),
                    ).animate().fadeIn(delay: 600.ms),
                    const SizedBox(height: 20),
                    _buildQuickAccessSection(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() => _selectedIndex = index);
            if (index == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => ParcellesScreen(language: _lang)));
            if (index == 2) Navigator.push(context, MaterialPageRoute(builder: (_) => AnalyseIAScreen(language: _lang)));
            if (index == 3) Navigator.push(context,
  MaterialPageRoute(builder: (_) => ProfilScreen(language: _lang)))
  .then((_) async {
    await _loadModeIoT();
  });  
          },
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF2D5016),
          unselectedItemColor: Colors.grey.shade400,
          selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 11),
          unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
          type: BottomNavigationBarType.fixed,
          elevation: 12,
          items: [
            BottomNavigationBarItem(icon: const Icon(Icons.home_outlined), activeIcon: const Icon(Icons.home), label: _t('Accueil', 'الرئيسية')),
            BottomNavigationBarItem(icon: const Icon(Icons.map_outlined), activeIcon: const Icon(Icons.map), label: _t('Parcelles', 'القطع')),
            BottomNavigationBarItem(icon: const Icon(Icons.biotech_outlined), activeIcon: const Icon(Icons.biotech), label: _t('Analyse IA', 'تحليل')),
            BottomNavigationBarItem(icon: const Icon(Icons.person_outline), activeIcon: const Icon(Icons.person), label: _t('Profil', 'الملف')),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 160,
      floating: false,
      pinned: true,
      automaticallyImplyLeading: false,
      backgroundColor: const Color(0xFF2D5016),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8, top: 4),
          child: GestureDetector(
            onTap: () => _afficherAlertes(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedBuilder(
                  animation: _bellController,
                  builder: (context, child) => Transform.rotate(
                    angle: (_bellController.value - 0.5) * 0.4,
                    alignment: Alignment.topCenter,
                    child: child),
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 24)),
                ),
                Positioned(
                  top: 4, right: 4,
                  child: Container(
                    width: 18, height: 18,
                    decoration: BoxDecoration(
                      color: Colors.red.shade500,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5)),
                    child: Center(child: Text('$_nombreAlertes',
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))),
                  ).animate(onPlay: (c) => c.repeat(reverse: true))
                   .scale(begin: const Offset(0.85, 0.85), end: const Offset(1.15, 1.15), duration: 700.ms)),
              ],
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF1A3A0A), Color(0xFF2D5016), Color(0xFF4A7C2F)])),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_t('Bonjour 👋', 'مرحباً 👋'),
                            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14))
                            .animate().fadeIn(duration: 600.ms),
                          Text(
                            _user != null ? '${_user!['prenom']} ${_user!['nom']}' : _t('Agriculteur', 'مزارع'),
                            style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))
                            .animate().fadeIn(delay: 200.ms).slideX(begin: -0.2),
                          Text('📅 ${_getDateActuelle()}',
                            style: GoogleFonts.poppins(color: const Color(0xFFC8A96E), fontSize: 12))
                            .animate().fadeIn(delay: 300.ms),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: _modeIoT ? Colors.green.withOpacity(0.3) : Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _modeIoT ? Colors.green.shade300 : Colors.white30)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_modeIoT ? Icons.sensors : Icons.phone_android, color: Colors.white, size: 12),
                                const SizedBox(width: 4),
                                Text(_modeIoT ? 'Mode capteurs IoT ✅' : 'Mode sans capteurs',
                                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ).animate().fadeIn(delay: 350.ms),
                        ],
                      ),
                      Row(children: [
                        _langButton('FR'),
                        const SizedBox(width: 4),
                        _langButton('AR'),
                        const SizedBox(width: 8),
                        GestureDetector(
                          // .then(_loadUser) = recharge la photo après retour du profil
                          onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => ProfilScreen(language: _lang)))
                            .then((_) async {
                              await _loadUser();
                              await _loadModeIoT();
                                  }),// ← recharge aussi le weatherirrigation
                          child: CircleAvatar(
                            backgroundColor: const Color(0xFFC8A96E),
                            radius: 22,
                            // Affiche la photo si elle existe
                            backgroundImage: _user?['imageprofile'] != null &&
                                (_user!['imageprofile'] as String).isNotEmpty
                                ? NetworkImage(_user!['imageprofile'])
                                : null,
                            child: _user?['imageprofile'] == null ||
                                (_user?['imageprofile'] as String? ?? '').isEmpty
                                ? Text(
                                    _user != null ? _user!['nom'][0].toUpperCase() : 'A',
                                    style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))
                                : null,
                          ),
                        ).animate().fadeIn(delay: 400.ms).scale(),
                      ]),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard() {
    final gradient = _getWeatherGradient(_weather?.weatherDescription);
    return AnimatedBuilder(
      animation: _weatherPulse,
      builder: (context, child) => Transform.scale(
        scale: _weatherPulse.value,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: gradient[0].withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8), spreadRadius: 2)]),
          child: _weatherLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : Column(children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.location_on, color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Text(_t('Tunis, Tunisie', 'تونس، تونس'),
                            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12)),
                        ]),
                        const SizedBox(height: 8),
                        Text(
                          _weather != null ? '${_weather!.temperature?.celsius?.toStringAsFixed(0)}°C' : '--°C',
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 52, fontWeight: FontWeight.bold, height: 1))
                          .animate().fadeIn(duration: 800.ms).scale(),
                        const SizedBox(height: 4),
                        Text(
                          _weather?.weatherDescription ?? _t('Chargement...', 'جار التحميل...'),
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                      ]),
                      Icon(_getWeatherIcon(_weather?.weatherDescription), color: Colors.white, size: 80)
                        .animate(onPlay: (c) => c.repeat())
                        .shimmer(duration: 2000.ms, color: Colors.white30),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(height: 1, color: Colors.white.withOpacity(0.2)),
                  const SizedBox(height: 16),
                  // ── FIX OVERFLOW : Utilise Row avec Expanded ──────────
                  Row(
                    children: [
                      Expanded(child: _buildWeatherDetail(
                        icon: Icons.water_drop_outlined,
                        label: _t('Humidité', 'الرطوبة'),
                        value: _weather != null ? '${_weather!.humidity?.toStringAsFixed(0)}%' : '--%')),
                      Container(width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
                      Expanded(child: _buildWeatherDetail(
                        icon: Icons.air,
                        label: _t('Vent', 'الرياح'),
                        value: _weather != null ? '${(_weather!.windSpeed! * 3.6).toStringAsFixed(0)} km/h' : '-- km/h')),
                      Container(width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
                      Expanded(child: _buildWeatherDetail(
                        icon: Icons.thermostat_outlined,
                        label: _t('Ressenti', 'الإحساس'),
                        value: _weather != null ? '${_weather!.tempFeelsLike?.celsius?.toStringAsFixed(0)}°C' : '--°C')),
                    ],
                  ),
                ]),
        ),
      ),
    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.3);
  }

  // ── FIX OVERFLOW : Expanded + FittedBox ──────────────────────────────
  Widget _buildWeatherDetail({
    required IconData icon, required String label, required String value}) {
    return Column(children: [
      Icon(icon, color: Colors.white70, size: 18),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(value, style: GoogleFonts.poppins(
          color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
      ),
      Text(label, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 9),
        textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
    ]);
  }

  Widget _buildStatsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_t('📊 Statistiques agricoles', '📊 الإحصائيات الزراعية'),
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)))
          .animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_t('Humidité du sol — 7 derniers jours', 'رطوبة التربة — آخر 7 أيام'),
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF2D5016))),
              const SizedBox(height: 16),
              SizedBox(
                height: 150,
                child: LineChart(LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade100, strokeWidth: 1)),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(
                      showTitles: true, reservedSize: 35,
                      getTitlesWidget: (value, meta) => Text('${value.toInt()}%',
                        style: GoogleFonts.poppins(fontSize: 9, color: Colors.grey)))),
                    bottomTitles: AxisTitles(sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final jours = ['L','M','M','J','V','S','D'];
                        if (value.toInt() < jours.length)
                          return Text(jours[value.toInt()], style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey));
                        return const Text('');
                      })),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false))),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: _humiditeData, isCurved: true,
                      color: const Color(0xFF2D5016), barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: true,
                        getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(radius: 4, color: const Color(0xFF2D5016), strokeWidth: 2, strokeColor: Colors.white)),
                      belowBarData: BarAreaData(show: true, color: const Color(0xFF2D5016).withOpacity(0.1))),
                  ],
                )),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _buildCircularIndicator(
            label: _t('Humidité Sol', 'رطوبة التربة'),
            value: 38, maxValue: 100, color: const Color(0xFF1565C0), unit: '%')),
          const SizedBox(width: 12),
          Expanded(child: _buildCircularIndicator(
            label: _t('Température', 'الحرارة'),
            value: _weather?.temperature?.celsius?.toDouble() ?? 24,
            maxValue: 50, color: const Color(0xFFFF8C00), unit: '°C')),
          const SizedBox(width: 12),
          Expanded(child: _buildCircularIndicator(
            label: _t('Vent', 'الرياح'),
            value: _weather?.windSpeed != null ? _weather!.windSpeed! * 3.6 : 10,
            maxValue: 100, color: const Color(0xFF6B8F3E), unit: 'km/h')),
        ]).animate().fadeIn(delay: 400.ms),
      ],
    );
  }

  // ── REMPLACE _buildAlertsSection() PAR CECI ──────────────────────────
  Widget _buildAlertsSection() {
    final alerts = [
      if (_weather != null && (_weather!.temperature?.celsius ?? 0) > 30)
        {
          'icon': '⚠️',
          'title': _t('Température élevée détectée', 'درجة حرارة مرتفعة'),
          'message': _t('Surveillez l\'irrigation de vos cultures.', 'راقب ري محاصيلك.'),
          'color': Colors.orange.shade400,
          'irrigation': false, // ← pas de bouton irrigation
        },
      {
        'icon': '🚨',
        'title': _t('Humidité du sol trop faible', 'رطوبة التربة منخفضة جداً'),
        'message': _t('Action recommandée : irriguer la parcelle.', 'الإجراء الموصى به: ري القطعة.'),
        'color': Colors.red.shade400,
       
        'irrigation': _modeIrrigation == 'semi_automatique',
      },
      {
        'icon': 'ℹ️',
        'title': _t('Conditions favorables aujourd\'hui', 'ظروف مواتية اليوم'),
        'message': _t('Bon moment pour les travaux agricoles.', 'وقت جيد للأعمال الزراعية.'),
        'color': Colors.blue.shade400,
        'irrigation': false,
      },
    ];
 
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_t('🚨 Alertes intelligentes', '🚨 التنبيهات الذكية'),
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold,
            color: const Color(0xFF2D5016)))
          .animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 12),
        ...alerts.asMap().entries.map((entry) {
          final alert = entry.value;
          final isIrrigation = alert['irrigation'] as bool;
          final color = alert['color'] as Color;
 
          return GestureDetector(
            // ← Si alerte irrigation → navigue vers IrrigationChoiceScreen
            onTap: isIrrigation ? _gererIrrigation : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.3), width: 1),
                boxShadow: [BoxShadow(
                  color: color.withOpacity(0.1),
                  blurRadius: 8, offset: const Offset(0, 3))]),
              child: Row(children: [
                Text(alert['icon'] as String, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alert['title'] as String,
                      style: GoogleFonts.poppins(fontSize: 13,
                        fontWeight: FontWeight.bold, color: color)),
                    Text(alert['message'] as String,
                      style: GoogleFonts.poppins(fontSize: 11,
                        color: Colors.grey.shade600)),
                  ])),
                // ← Icône flèche si alerte irrigation
                if (isIrrigation)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _t('Irriguer', 'ري الآن'),
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 10,
                            fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded,
                          color: Colors.white, size: 12),
                      ],
                    ),
                  ),
              ]),
            ),
          ).animate()
           .fadeIn(delay: Duration(milliseconds: 300 + (entry.key * 100)))
           .slideX(begin: 0.2);
        }),
      ],
    );
  }

  // ── REMPLACE _buildRecommendationsSection() PAR CECI ─────────────────
  Widget _buildRecommendationsSection() {
    final recommendations = [
      {
        'icon': '💧',
        'title': _t('Augmenter l\'irrigation', 'زيادة الري'),
        'message': _t('Le niveau d\'humidité est inférieur au seuil recommandé.',
          'مستوى الرطوبة أقل من الحد الموصى به.'),
        'color': const Color(0xFF1565C0),
        'irrigation': true, // ← CLIQUABLE → IrrigationChoiceScreen
        
      },
      {
        'icon': '🌱',
        'title': _t('Ajouter un engrais azoté', 'إضافة سماد نيتروجيني'),
        'message': _t('Une carence nutritive est possible dans vos parcelles.',
          'نقص في التغذية ممكن في قطعك.'),
        'color': const Color(0xFF6B8F3E),
        'irrigation': false,
      },
      {
        'icon': '🌡',
        'title': _t('Surveiller la température', 'مراقبة درجة الحرارة'),
        'message': _t('Les températures élevées peuvent affecter vos cultures.',
          'درجات الحرارة المرتفعة قد تؤثر على محاصيلك.'),
        'color': const Color(0xFFFF8C00),
        'irrigation': false,
      },
    ];
 
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_t('🌿 Recommandations', '🌿 التوصيات'),
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold,
            color: const Color(0xFF2D5016)))
          .animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 12),
        ...recommendations.asMap().entries.map((entry) {
          final rec = entry.value;
          final isIrrigation = rec['irrigation'] as bool;
          final color = rec['color'] as Color;
 
          return GestureDetector(
            // ← Si recommandation irrigation → navigue vers IrrigationChoiceScreen
            onTap: isIrrigation ? _gererIrrigation : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.2)),
                boxShadow: [BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8, offset: const Offset(0, 3))]),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12)),
                  child: Text(rec['icon'] as String,
                    style: const TextStyle(fontSize: 20))),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rec['title'] as String,
                      style: GoogleFonts.poppins(fontSize: 13,
                        fontWeight: FontWeight.bold, color: color)),
                    Text(rec['message'] as String,
                      style: GoogleFonts.poppins(fontSize: 11,
                        color: Colors.grey.shade600)),
                  ])),
                // ← Bouton irriguer si recommandation irrigation
                if (isIrrigation)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _t('Irriguer', 'ري الآن'),
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 10,
                            fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded,
                          color: Colors.white, size: 12),
                      ],
                    ),
                  )
                else
                  Icon(Icons.arrow_forward_ios,
                    size: 14, color: Colors.grey.shade300),
              ]),
            ),
          ).animate()
           .fadeIn(delay: Duration(milliseconds: 300 + (entry.key * 100)))
           .slideX(begin: -0.2);
        }),
      ],
    );
  }
  Widget _buildQuickAccessSection() {
    final List<VoidCallback> onTaps = [
      () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnalyseIAScreen(language: _lang))),
      () => Navigator.push(context, MaterialPageRoute(builder: (_) => ParcellesScreen(language: _lang))),
      () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecommandationsScreen(language: _lang))),
      () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonneesAgricolesScreen(language: _lang))),
    ];

    final List<Map<String, dynamic>> cards = [
      {
        'icon': '📸', 'bgEmojis': ['🌿', '🔬', '🍃', '🌱'],
        'titleFr': 'Analyser une feuille', 'titleAr': 'تحليل ورقة',
        'descFr': 'Analysez l\'état de santé de vos plantes à partir d\'une simple photo. Le système détecte automatiquement les maladies.',
        'descAr': 'حلل صحة نباتاتك من صورة بسيطة.',
        'gradient': [const Color(0xFF4A7C2F), const Color(0xFF8FB84E)],
      },
      {
        'icon': '🗺️', 'bgEmojis': ['🏡', '🌾', '🌍', '🌻'],
        'titleFr': 'Gérer les parcelles', 'titleAr': 'إدارة القطع',
        'descFr': 'Organisez et gérez vos parcelles agricoles. Ajoutez vos terrains et suivez l\'évolution de chaque parcelle.',
        'descAr': 'نظم وأدر قطعك الزراعية.',
        'gradient': [const Color(0xFF1A3A0A), const Color(0xFF4A7C2F)],
      },
      {
        'icon': '🤖', 'bgEmojis': ['💡', '✅', '🌟', '⚡'],
        'titleFr': 'Recommandations', 'titleAr': 'التوصيات',
        'descFr': 'Le système analyse vos données pour générer des recommandations intelligentes sur l\'irrigation et la santé des cultures.',
        'descAr': 'يحلل النظام بياناتك لتوليد توصيات ذكية.',
        'gradient': [const Color(0xFF5C3D2E), const Color(0xFFC8A96E)],
      },
      {
        'icon': '📊', 'bgEmojis': ['📈', '💧', '🌡️', '☀️'],
        'titleFr': 'Données agricoles', 'titleAr': 'البيانات الزراعية',
        'descFr': 'Consultez les données environnementales : humidité, température, luminosité.',
        'descAr': 'اطلع على البيانات البيئية.',
        'gradient': [const Color(0xFF0D47A1), const Color(0xFF42A5F5)],
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_t('⚡ Accès rapide', '⚡ وصول سريع'),
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)))
          .animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.95,
          children: cards.asMap().entries.map((entry) {
            final index = entry.key;
            final card = entry.value;
            return _FlipCard(
              key: ValueKey('flip_$index'),
              icon: card['icon'] as String,
              titleFr: card['titleFr'] as String,
              titleAr: card['titleAr'] as String,
              descFr: card['descFr'] as String,
              descAr: card['descAr'] as String,
              gradient: card['gradient'] as List<Color>,
              bgEmojis: card['bgEmojis'] as List<String>,
              lang: _lang,
              onTap: onTaps[index],
              delay: 300 + (index * 120),
            );
          }).toList(),
        ),
      ],
    );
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
        child: Text(lang, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// WIDGET FLIP CARD
// ═══════════════════════════════════════════════════════════════════════
class _FlipCard extends StatefulWidget {
  final String icon;
  final String titleFr;
  final String titleAr;
  final String descFr;
  final String descAr;
  final List<Color> gradient;
  final List<String> bgEmojis;
  final String lang;
  final VoidCallback onTap;
  final int delay;

  const _FlipCard({
    super.key,
    required this.icon,
    required this.titleFr,
    required this.titleAr,
    required this.descFr,
    required this.descAr,
    required this.gradient,
    required this.bgEmojis,
    required this.lang,
    required this.onTap,
    required this.delay,
  });

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _animation = Tween<double>(begin: 0, end: 3.14159).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    if (_isFlipped) { _controller.reverse(); } else { _controller.forward(); }
    setState(() => _isFlipped = !_isFlipped);
  }

  String get _title => widget.lang == 'FR' ? widget.titleFr : widget.titleAr;
  String get _desc => widget.lang == 'FR' ? widget.descFr : widget.descAr;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) { if (!_isFlipped) _flip(); },
      onExit: (_) { if (_isFlipped) _flip(); },
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () { if (_isFlipped) { widget.onTap(); } else { _flip(); } },
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            final showFront = _animation.value < 1.5708;
            return Transform(
              transform: Matrix4.identity()..setEntry(3, 2, 0.0015)..rotateY(_animation.value),
              alignment: Alignment.center,
              child: showFront
                  ? _buildFrontFace()
                  : Transform(transform: Matrix4.identity()..rotateY(3.14159), alignment: Alignment.center, child: _buildBackFace()),
            );
          },
        ),
      ),
    ).animate()
     .fadeIn(delay: Duration(milliseconds: widget.delay))
     .scale(begin: const Offset(0.85, 0.85), end: const Offset(1.0, 1.0),
            delay: Duration(milliseconds: widget.delay), duration: 400.ms, curve: Curves.easeOutBack);
  }

  Widget _buildFrontFace() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: widget.gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: widget.gradient[0].withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 7))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(children: [
          ...widget.bgEmojis.asMap().entries.map((e) {
            final positions = [const Offset(70, 70), const Offset(10, 10), const Offset(85, 10), const Offset(20, 80)];
            final pos = positions[e.key % positions.length];
            return Positioned(
              left: pos.dx, top: pos.dy,
              child: Text(e.value,
                style: TextStyle(fontSize: 28.0 + e.key * 4, color: Colors.white.withOpacity(0.06 + e.key * 0.01)))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1),
                       duration: Duration(milliseconds: 1500 + e.key * 400)));
          }),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
                  child: Center(child: Text(widget.icon, style: const TextStyle(fontSize: 28))
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1), duration: 1800.ms, curve: Curves.easeInOut))),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_title, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.touch_app_outlined, color: Colors.white38, size: 12),
                    const SizedBox(width: 4),
                    Text(widget.lang == 'FR' ? 'Survolez pour en savoir plus' : 'مرر للمزيد',
                      style: GoogleFonts.poppins(color: Colors.white38, fontSize: 9)),
                  ]),
                ]),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildBackFace() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [widget.gradient[0], widget.gradient[0].withOpacity(0.85)],
          begin: Alignment.topRight, end: Alignment.bottomLeft),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: widget.gradient[0].withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 10))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(children: [
          Positioned(right: -15, bottom: -15,
            child: Text(widget.icon, style: TextStyle(fontSize: 85, color: Colors.white.withOpacity(0.05)))),
          Positioned(top: 0, left: 0, right: 0,
            child: Container(height: 3,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [
                Colors.transparent, Colors.white.withOpacity(0.4), Colors.transparent])))),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(widget.icon, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_title,
                    style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 6),
                Container(height: 1, color: Colors.white.withOpacity(0.2)),
                const SizedBox(height: 8),
                Expanded(child: Text(_desc,
                  style: GoogleFonts.poppins(fontSize: 10, color: Colors.white.withOpacity(0.88), height: 1.5),
                  overflow: TextOverflow.fade)),
                GestureDetector(
                  onTap: widget.onTap,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.35), width: 1)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(widget.lang == 'FR' ? 'Ouvrir' : 'فتح',
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 14),
                      ]),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}