import 'package:flutter/material.dart'; // Package Flutter principal — contient tous les widgets de base
import 'package:flutter_animate/flutter_animate.dart'; // Package pour les animations (fadeIn, slideY...)
import 'package:google_fonts/google_fonts.dart'; // Package pour la police Poppins

// RecommandationsScreen = l'écran des recommandations détaillées
// StatefulWidget car l'écran a des animations et peut changer de langue
class RecommandationsScreen extends StatefulWidget {
  final String language; // La langue choisie : 'FR' ou 'AR'
  const RecommandationsScreen({super.key, this.language = 'FR'}); // FR par défaut

  @override
  State<RecommandationsScreen> createState() => _RecommandationsScreenState();
}

// _RecommandationsScreenState contient toute la logique de l'écran
// TickerProviderStateMixin est nécessaire pour les animations
class _RecommandationsScreenState extends State<RecommandationsScreen>
    with TickerProviderStateMixin {
  late String _lang; // Langue active ('FR' ou 'AR')
  late AnimationController _bounceController; // Contrôleur pour l'animation rebond de l'emoji
  late Animation<double> _bounceAnimation; // L'animation rebond elle-même

  @override
  void initState() {
    // initState est appelé une seule fois quand l'écran s'ouvre
    super.initState();
    _lang = widget.language; // Récupère la langue depuis l'écran précédent

    // Crée l'animation rebond pour l'emoji (🚿 ou 🌟) dans la bannière
    // duration 800ms = un aller-retour prend 0.8 seconde
    _bounceController = AnimationController(
      vsync: this, // 'this' synchronise l'animation avec l'écran
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true); // repeat = répète, reverse = fait l'aller-retour

    // L'emoji se déplace entre -8 pixels (haut) et +8 pixels (bas)
    // CurvedAnimation.easeInOut = démarre doucement, accélère, puis ralentit
    _bounceAnimation = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    // dispose est appelé quand l'écran est fermé
    // IMPORTANT : libérer le contrôleur pour éviter les fuites mémoire
    _bounceController.dispose();
    super.dispose();
  }

  // Fonction utilitaire bilingue : retourne fr si langue FR, ar si langue AR
  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  // Liste complète des recommandations avec tous leurs détails
  // Chaque recommandation est une Map (dictionnaire) avec plusieurs clés
  final List<Map<String, dynamic>> _recommandations = [
    {
      'emoji': '💧', // Emoji principal affiché sur la card
      'emojiAnimation': '🚿', // Emoji animé dans la bannière
      'titre_fr': 'Augmenter l\'irrigation', // Titre en français
      'titre_ar': 'زيادة الري', // Titre en arabe
      'urgence': 'critique', // Niveau d'urgence : critique / moyen / info
      // Explication du pourquoi en français
      'pourquoi_fr': 'L\'humidité de votre sol est à 38%, ce qui est en dessous du niveau minimum recommandé de 50% pour les oliviers.',
      // Explication du pourquoi en arabe
      'pourquoi_ar': 'رطوبة تربتك 38%، وهي أقل من الحد الأدنى الموصى به 50% للزيتون.',
      // Étapes à suivre en français (\n = saut de ligne)
      'quoi_faire_fr': '1. 💧 Arrosez votre parcelle dès aujourd\'hui\n2. ⏰ Arrosez tôt le matin (6h-8h) pour éviter l\'évaporation\n3. 📏 Donnez environ 30 litres d\'eau par arbre\n4. 🔄 Répétez dans 3 jours si l\'humidité reste basse',
      // Étapes à suivre en arabe
      'quoi_faire_ar': '1. 💧 اسقِ قطعتك اليوم\n2. ⏰ اسقِ في الصباح الباكر (6-8 صباحاً)\n3. 📏 أعطِ حوالي 30 لتر لكل شجرة\n4. 🔄 كرر بعد 3 أيام إذا بقيت الرطوبة منخفضة',
      'benefice_fr': 'En arrosant maintenant, vous éviterez le stress hydrique et protégerez votre récolte ! 🌟',
      'benefice_ar': 'بالسقي الآن، ستتجنب الإجهاد المائي وتحمي محصولك! 🌟',
      'color': const Color(0xFF1565C0), // Bleu = eau = irrigation
    },
    {
      'emoji': '🌱',
      'emojiAnimation': '✨',
      'titre_fr': 'Ajouter un engrais azoté',
      'titre_ar': 'إضافة سماد نيتروجيني',
      'urgence': 'moyen',
      'pourquoi_fr': 'Les données montrent une possible carence en azote dans votre sol. Les feuilles pâles et la croissance lente sont des signes de manque d\'azote.',
      'pourquoi_ar': 'البيانات تظهر نقصاً محتملاً في النيتروجين في تربتك. الأوراق الشاحبة والنمو البطيء علامات على نقص النيتروجين.',
      'quoi_faire_fr': '1. 🛒 Achetez un engrais NPK (azote-phosphore-potassium)\n2. 📅 Appliquez au début du printemps\n3. 💦 Arrosez après l\'application pour activer l\'engrais\n4. ⚠️ Ne pas dépasser la dose recommandée sur l\'emballage',
      'quoi_faire_ar': '1. 🛒 اشترِ سماداً NPK\n2. 📅 طبّق في بداية الربيع\n3. 💦 اسقِ بعد التطبيق لتفعيل السماد\n4. ⚠️ لا تتجاوز الجرعة الموصى بها',
      'benefice_fr': 'L\'engrais azoté booste la croissance et donne des feuilles plus vertes et plus résistantes ! 💚',
      'benefice_ar': 'السماد النيتروجيني يعزز النمو ويعطي أوراقاً أكثر خضرة ومقاومة! 💚',
      'color': const Color(0xFF6B8F3E), // Vert = plante = engrais
    },
    {
      'emoji': '🌡',
      'emojiAnimation': '❄️',
      'titre_fr': 'Surveiller la température',
      'titre_ar': 'مراقبة درجة الحرارة',
      'urgence': 'info',
      'pourquoi_fr': 'La température actuelle est de 27°C. Elle est encore acceptable, mais si elle dépasse 35°C, cela peut affecter la pollinisation et brûler les feuilles.',
      'pourquoi_ar': 'درجة الحرارة الحالية 27°C. لا تزال مقبولة، لكن إذا تجاوزت 35°C، يمكن أن تؤثر على التلقيح وتحرق الأوراق.',
      'quoi_faire_fr': '1. 🌤 Surveillez la météo chaque matin\n2. 🌊 En cas de forte chaleur, augmentez l\'irrigation\n3. 🌿 Installez des filets d\'ombrage si disponibles\n4. 📱 Activez les alertes météo sur votre téléphone',
      'quoi_faire_ar': '1. 🌤 راقب الطقس كل صباح\n2. 🌊 عند الحر الشديد، زد الري\n3. 🌿 ضع شبكات تظليل إن توفرت\n4. 📱 فعّل تنبيهات الطقس على هاتفك',
      'benefice_fr': 'En surveillant la température, vous pouvez agir à temps et sauver votre récolte ! 🌾',
      'benefice_ar': 'بمراقبة درجة الحرارة، يمكنك التصرف في الوقت المناسب وإنقاذ محصولك! 🌾',
      'color': const Color(0xFFFF8C00), // Orange = chaleur = température
    },
  ];

  @override
  Widget build(BuildContext context) {
    // build() reconstruit l'interface chaque fois que setState() est appelé
    return Directionality(
      // Directionality gère le sens de lecture : RTL pour l'arabe, LTR pour le français
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8), // Fond beige terre
        appBar: AppBar(
          backgroundColor: const Color(0xFF2D5016), // Barre verte en haut
          elevation: 0, // Pas d'ombre sous l'AppBar
          leading: IconButton(
            // Bouton flèche retour à gauche
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context), // Ferme cet écran et retourne au Dashboard
          ),
          title: Text(
            _t('🌿 Recommandations', '🌿 التوصيات'),
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          actions: [
            // Boutons FR/AR à droite dans l'AppBar
            _langButton('FR'),
            const SizedBox(width: 4),
            _langButton('AR'),
            const SizedBox(width: 8),
          ],
        ),
        body: SingleChildScrollView(
          // SingleChildScrollView = permet de faire défiler tout le contenu verticalement
          padding: const EdgeInsets.all(16), // Marge de 16 pixels tout autour
          child: Column(
            children: [
              _buildEncouragementBanner(), // 1️⃣ Bannière colorée avec emoji animé
              const SizedBox(height: 20),
              // 2️⃣ Génère une card pour chaque recommandation de la liste
              // asMap().entries donne accès à l'index ET la valeur en même temps
              ..._recommandations.asMap().entries.map((entry) {
                final index = entry.key; // Index (0, 1, 2) pour décaler les animations
                final rec = entry.value; // Les données de la recommandation
                return _buildRecommandationCard(rec, index);
              }),
              const SizedBox(height: 30), // Espace en bas
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // WIDGET : Bannière d'encouragement avec emoji animé
  // ═══════════════════════════════════════════════════════
  Widget _buildEncouragementBanner() {
    // Pour l'instant simulé à true — plus tard sera basé sur les vraies données du sol
    const bool irrigationUrgente = true; // true = humidité basse → bannière bleue urgence

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          // Si irrigation urgente : dégradé bleu, sinon : dégradé vert
          colors: irrigationUrgente
              ? [const Color(0xFF1565C0), const Color(0xFF42A5F5)] // Bleu foncé → bleu clair
              : [const Color(0xFF2D5016), const Color(0xFF6B8F3E)], // Vert foncé → vert olive
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24), // Coins très arrondis
        boxShadow: [
          BoxShadow(
            // Ombre de la même couleur que le fond (bleu ou vert)
            color: (irrigationUrgente
                    ? const Color(0xFF1565C0)
                    : const Color(0xFF2D5016))
                .withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8), // Décalée vers le bas
          ),
        ],
      ),
      child: Row(
        children: [
          // GAUCHE : Titre + Message
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Titre selon l'urgence
                  irrigationUrgente
                      ? _t('⚠️ Action requise !', '⚠️ إجراء مطلوب !')
                      : _t('✅ Tout va bien !', '✅ كل شيء على ما يرام !'),
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ).animate().fadeIn(duration: 600.ms), // Apparaît progressivement
                const SizedBox(height: 6),
                Text(
                  // Message selon l'urgence
                  irrigationUrgente
                      ? _t(
                          'Votre parcelle a besoin d\'eau aujourd\'hui. Agissez vite pour protéger votre récolte ! 💪',
                          'قطعتك تحتاج ماءً اليوم. تصرف بسرعة لحماية محصولك! 💪',
                        )
                      : _t(
                          'Vos cultures sont en bonne santé. Continuez comme ça ! 🌟',
                          'محاصيلك بصحة جيدة. استمر هكذا! 🌟',
                        ),
                  style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
                ).animate().fadeIn(delay: 200.ms),
              ],
            ),
          ),
          // DROITE : Grand emoji qui rebondit de haut en bas
          AnimatedBuilder(
            // AnimatedBuilder reconstruit ce widget à chaque frame de l'animation
            animation: _bounceAnimation,
            builder: (context, child) => Transform.translate(
              // Transform.translate déplace le widget sans changer sa taille
              offset: Offset(0, _bounceAnimation.value), // Déplacement vertical (-8 à +8 pixels)
              child: Text(
                irrigationUrgente ? '🚿' : '🌟', // Emoji arrosoir si urgence, étoile si tout va bien
                style: const TextStyle(fontSize: 50), // Grand emoji visible
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.2); // Glisse depuis le haut à l'ouverture
  }

  // ═══════════════════════════════════════════════════════
  // WIDGET : Card recommandation expandable (s'ouvre/se ferme)
  // ═══════════════════════════════════════════════════════
  Widget _buildRecommandationCard(Map<String, dynamic> rec, int index) {
    final urgence = rec['urgence'] as String; // Récupère le niveau d'urgence
    final color = rec['color'] as Color; // Récupère la couleur thème

    // Détermine la couleur et le texte du badge urgence selon le niveau
    Color urgenceColor;
    String urgenceLabel;
    switch (urgence) {
      case 'critique':
        urgenceColor = Colors.red.shade400; // Rouge = urgent
        urgenceLabel = _t('🔴 Urgent', '🔴 عاجل');
        break;
      case 'moyen':
        urgenceColor = Colors.orange.shade400; // Orange = modéré
        urgenceLabel = _t('🟡 Modéré', '🟡 متوسط');
        break;
      default: // 'info'
        urgenceColor = Colors.blue.shade400; // Bleu = information
        urgenceLabel = _t('🔵 Info', '🔵 معلومة');
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16), // Espace de 16px entre les cards
      decoration: BoxDecoration(
        color: Colors.white, // Fond blanc
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)), // Bordure colorée légère
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 5)),
        ],
      ),
      child: Theme(
        // Theme.copyWith supprime la ligne de séparation grise par défaut d'ExpansionTile
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          // ExpansionTile = widget qui s'ouvre/se ferme comme un accordéon
          initiallyExpanded: index == 0, // La première card (index 0) est ouverte par défaut
          title: Row(
            children: [
              // Icône emoji dans un carré coloré arrondi
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1), // Fond très légèrement coloré
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(rec['emoji'] as String, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre en français ou arabe selon la langue active
                    Text(
                      _lang == 'FR'
                          ? rec['titre_fr'] as String
                          : rec['titre_ar'] as String,
                      style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: color),
                    ),
                    // Badge urgence (🔴 Urgent / 🟡 Modéré / 🔵 Info)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: urgenceColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        urgenceLabel,
                        style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: urgenceColor),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Contenu qui apparaît quand la card est ouverte
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), // Marge gauche/droite/bas = 16/16/20
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section 1 : Pourquoi cette recommandation ?
                  _buildDetailSection(
                    emoji: '🤔',
                    titre: _t('Pourquoi cette recommandation ?', 'لماذا هذه التوصية ؟'),
                    contenu: _lang == 'FR'
                        ? rec['pourquoi_fr'] as String
                        : rec['pourquoi_ar'] as String,
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  // Section 2 : Que faire concrètement ?
                  _buildDetailSection(
                    emoji: '✅',
                    titre: _t('Que faire concrètement ?', 'ماذا تفعل بالضبط ؟'),
                    contenu: _lang == 'FR'
                        ? rec['quoi_faire_fr'] as String
                        : rec['quoi_faire_ar'] as String,
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  // Section 3 : Bénéfice (encadré vert avec étoile)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B8F3E).withOpacity(0.08), // Fond vert très léger
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF6B8F3E).withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        const Text('🌟', style: TextStyle(fontSize: 20)), // Étoile à gauche
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _lang == 'FR'
                                ? rec['benefice_fr'] as String
                                : rec['benefice_ar'] as String,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: const Color(0xFF6B8F3E), // Texte vert
                              fontWeight: FontWeight.w500,
                              fontStyle: FontStyle.italic, // Italique pour le message bénéfice
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate()
        .fadeIn(delay: Duration(milliseconds: 200 + index * 150)) // Chaque card apparaît 150ms après la précédente
        .slideY(begin: 0.2); // Glisse depuis le bas
  }

  // ═══════════════════════════════════════════════════════
  // WIDGET : Section de détail (Pourquoi / Quoi faire)
  // Réutilisé 2 fois par recommandation
  // ═══════════════════════════════════════════════════════
  Widget _buildDetailSection({
    required String emoji, // L'emoji du titre (🤔 ou ✅)
    required String titre, // Le titre de la section
    required String contenu, // Le texte explicatif
    required Color color, // La couleur thème de la recommandation
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ligne titre avec emoji
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            Text(
              titre,
              style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Encadré avec le texte du contenu
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.05), // Fond très légèrement coloré selon la thème
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            contenu,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey.shade700, // Texte gris foncé facile à lire
              height: 1.7, // Interligne généreux = texte aéré = plus facile à lire pour les agriculteurs
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════
  // WIDGET : Bouton de sélection de langue (FR ou AR)
  // ═══════════════════════════════════════════════════════
  Widget _langButton(String lang) {
    final isSelected = _lang == lang; // true si c'est la langue actuellement sélectionnée
    return GestureDetector(
      onTap: () => setState(() => _lang = lang), // Change la langue et reconstruit l'écran
      child: AnimatedContainer(
        // AnimatedContainer anime automatiquement les changements de propriétés
        duration: const Duration(milliseconds: 300), // Transition de 300ms
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          // Fond beige si sélectionné, transparent sinon
          color: isSelected ? const Color(0xFFC8A96E) : Colors.transparent,
          borderRadius: BorderRadius.circular(20), // Forme pilule
          border: Border.all(color: const Color(0xFFC8A96E)), // Bordure beige toujours visible
        ),
        child: Text(
          lang, // Affiche 'FR' ou 'AR'
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
        ),
      ),
    );
  }
}