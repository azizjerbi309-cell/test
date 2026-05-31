import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : agent_ia_screen.dart
// RÔLE    : Interface chat avec l'agent IA agricole (Groq/LLaMA 3)
// ═══════════════════════════════════════════════════════════════════════

class AgentIAScreen extends StatefulWidget {
  final String language;
  const AgentIAScreen({super.key, this.language = 'FR'});

  @override
  State<AgentIAScreen> createState() => _AgentIAScreenState();
}

class _AgentIAScreenState extends State<AgentIAScreen> {
  late String _lang;
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isThinking = false;
  bool _showSidebar = true;

  List<Map<String, String>> _messagesActifs = [];
  List<Map<String, dynamic>> _historique = [];
  String? _conversationActiveId;

  final List<String> _suggestions = [
    '🍂 Mes feuilles jaunissent',
    '💧 Ma plante flétrit malgré l\'arrosage',
    '🐛 J\'ai des insectes sur mes plantes',
    '🍅 Mes tomates ont des taches',
    '🌵 Mon cactus ne pousse plus',
    '🌾 Mon blé pousse mal',
    '🌹 Mes roses perdent leurs pétales',
    '🌱 Mes semis ne germent pas',
  ];

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
    _initialiser();
  }

  Future<void> _initialiser() async {
    final prefs = await SharedPreferences.getInstance();
    final historiqueStr = prefs.getString('agent_historique');

    if (historiqueStr != null) {
      final historique = List<Map<String, dynamic>>.from(
        jsonDecode(historiqueStr).map((e) => Map<String, dynamic>.from(e))
      );
      setState(() => _historique = historique);

      if (historique.isNotEmpty) {
        _chargerConversation(historique.first);
        return;
      }
    }

    _nouvelleConversation();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  Future<void> _sauvegarderHistorique() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agent_historique', jsonEncode(_historique));
  }

  void _nouvelleConversation() {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    setState(() {
      _conversationActiveId = id;
      _messagesActifs = [];
    });

    _ajouterMessageAgent(
      _lang == 'FR'
          ? 'Bonjour ! 🌿 Je suis votre assistant agricole.\n\nDécrivez votre problème et je vous guiderai vers une solution !'
          : 'مرحباً ! 🌿 أنا مساعدك الزراعي.\n\nصف مشكلتك وسأرشدك نحو الحل !',
      sauvegarder: false,
    );
  }

  void _chargerConversation(Map<String, dynamic> conversation) {
    setState(() {
      _conversationActiveId = conversation['id'];
      _messagesActifs = List<Map<String, String>>.from(
        (conversation['messages'] as List).map(
          (m) => Map<String, String>.from(m)
        )
      );
    });
    _scrollToBottom();
  }

  void _supprimerConversation(String id) {
    setState(() {
      _historique.removeWhere((c) => c['id'] == id);
      if (_conversationActiveId == id) {
        _nouvelleConversation();
      }
    });
    _sauvegarderHistorique();
  }

  void _ajouterMessageAgent(String text, {bool sauvegarder = true}) {
    setState(() {
      _messagesActifs.add({'role': 'agent', 'text': text});
    });
    if (sauvegarder) _sauvegarderConversationActive();
    _scrollToBottom();
  }

  void _sauvegarderConversationActive() {
    if (_conversationActiveId == null) return;

    String titre = _t('Nouvelle conversation', 'محادثة جديدة');
    final premierMessageUser = _messagesActifs
        .where((m) => m['role'] == 'user')
        .firstOrNull;
    if (premierMessageUser != null) {
      titre = premierMessageUser['text']!.length > 40
          ? '${premierMessageUser['text']!.substring(0, 40)}...'
          : premierMessageUser['text']!;
    }

    final index = _historique.indexWhere(
      (c) => c['id'] == _conversationActiveId);

    if (index >= 0) {
      _historique[index] = {
        'id': _conversationActiveId!,
        'titre': titre,
        'date': DateTime.now().toIso8601String(),
        'messages': _messagesActifs,
      };
    } else {
      _historique.insert(0, {
        'id': _conversationActiveId!,
        'titre': titre,
        'date': DateTime.now().toIso8601String(),
        'messages': _messagesActifs,
      });
    }

    setState(() {});
    _sauvegarderHistorique();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── ENVOIE LE MESSAGE À L'API IA (Groq via /api/ia/agent) ─────────────
  Future<void> _envoyerMessage(String texte) async {
    if (texte.trim().isEmpty) return;

    setState(() {
      _messagesActifs.add({'role': 'user', 'text': texte.trim()});
      _isThinking = true;
      _inputController.clear();
    });
    _scrollToBottom();

    try {
      final headers = await ApiService.getHeaders();

      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/ia/agent'), // ← CORRIGÉ : /ia/agent
        headers: headers,
        body: jsonEncode({
          'message': texte.trim(),
          'historique': _messagesActifs.map((m) => {
            'role': m['role'],
            'text': m['text'],
          }).toList(),
        }),
      ).timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);
      setState(() => _isThinking = false);

      if (response.statusCode == 200 && data['success'] == true) {
        _ajouterMessageAgent(data['reponse']);
      } else {
        _ajouterMessageAgent(_t(
          '⚠️ Erreur: ${data['message'] ?? response.statusCode}',
          '⚠️ خطأ: ${data['message'] ?? response.statusCode}',
        ));
      }
    } catch (e) {
      setState(() => _isThinking = false);
      _ajouterMessageAgent(_t(
        '⚠️ Impossible de contacter le serveur. Vérifiez votre connexion.',
        '⚠️ تعذر الاتصال بالخادم. تحقق من اتصالك.',
      ));
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inDays == 0) return _t('Aujourd\'hui', 'اليوم');
      if (diff.inDays == 1) return _t('Hier', 'أمس');
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        body: Row(
          children: [
            if (_showSidebar) _buildSidebar(),
            Expanded(child: _buildChatZone()),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: Color(0xFF1A3A0A),
        border: Border(
          right: BorderSide(color: Color(0xFF2D5016), width: 1),
        ),
      ),
      child: Column(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.smart_toy_outlined,
                        color: Color(0xFFC8A96E), size: 22),
                      const SizedBox(width: 8),
                      Text(
                        _t('Assistant IA', 'المساعد الذكي'),
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.menu_open,
                          color: Colors.white54, size: 20),
                        onPressed: () => setState(() => _showSidebar = false),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _nouvelleConversation,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFF4A7C2F)),
                        borderRadius: BorderRadius.circular(10),
                        color: const Color(0xFF2D5016).withOpacity(0.3),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add, color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            _t('Nouvelle conversation', 'محادثة جديدة'),
                            style: GoogleFonts.poppins(
                              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _historique.isEmpty
                ? Center(
                    child: Text(
                      _t('Aucune conversation', 'لا توجد محادثات'),
                      style: GoogleFonts.poppins(color: Colors.white30, fontSize: 12),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    itemCount: _historique.length,
                    itemBuilder: (context, index) {
                      final conv = _historique[index];
                      final isActive = conv['id'] == _conversationActiveId;
                      return _buildConversationItem(conv, isActive);
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Row(
                children: [
                  const Icon(Icons.arrow_back_ios, color: Colors.white54, size: 16),
                  const SizedBox(width: 6),
                  Text(_t('Retour', 'رجوع'),
                    style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationItem(Map<String, dynamic> conv, bool isActive) {
    return GestureDetector(
      onTap: () => _chargerConversation(conv),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF2D5016) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.chat_bubble_outline, color: Colors.white54, size: 14),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conv['titre'] ?? _t('Conversation', 'محادثة'),
                    style: GoogleFonts.poppins(
                      color: isActive ? Colors.white : Colors.white70,
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    _formatDate(conv['date'] ?? ''),
                    style: GoogleFonts.poppins(color: Colors.white30, fontSize: 10)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _supprimerConversation(conv['id']),
              child: const Icon(Icons.close, color: Colors.white24, size: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildChatZone() {
    return Column(
      children: [
        Container(
          color: const Color(0xFF2D5016),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  if (!_showSidebar)
                    IconButton(
                      icon: const Icon(Icons.menu, color: Colors.white),
                      onPressed: () => setState(() => _showSidebar = true),
                    ),
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B8F3E),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 20),
                  ).animate(onPlay: (c) => c.repeat(reverse: true))
                   .scale(begin: const Offset(0.95, 0.95), end: const Offset(1.05, 1.05), duration: 1500.ms),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t('Assistant Agricole 🌿', 'المساعد الزراعي 🌿'),
                        style: GoogleFonts.poppins(
                          color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(
                        _t('Propulsé par Groq / LLaMA 3', 'مدعوم بـ Groq / LLaMA 3'),
                        style: GoogleFonts.poppins(color: Colors.white60, fontSize: 10)),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: Colors.white),
                    onPressed: _nouvelleConversation,
                    tooltip: _t('Nouvelle conversation', 'محادثة جديدة'),
                  ),
                  _langButton('FR'),
                  const SizedBox(width: 4),
                  _langButton('AR'),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _messagesActifs.isEmpty
              ? _buildEcranAccueil()
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: _messagesActifs.length + (_isThinking ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messagesActifs.length && _isThinking) {
                      return _buildThinkingIndicator();
                    }
                    return _buildMessage(_messagesActifs[index], index);
                  },
                ),
        ),
        if (_messagesActifs.length <= 2)
          Container(
            height: 44,
            color: Colors.white,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _suggestions.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => _envoyerMessage(_suggestions[index]),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D5016).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF2D5016).withOpacity(0.3)),
                    ),
                    child: Text(_suggestions[index],
                      style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF2D5016))),
                  ),
                );
              },
            ),
          ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F0E8),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _inputController,
                    style: GoogleFonts.poppins(fontSize: 13),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _envoyerMessage,
                    decoration: InputDecoration(
                      hintText: _t('Posez votre question agricole...', 'اطرح سؤالك الزراعي...'),
                      hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400, fontSize: 12),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _envoyerMessage(_inputController.text),
                child: Container(
                  width: 46, height: 46,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2D5016), Color(0xFF6B8F3E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEcranAccueil() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF2D5016).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy_outlined, color: Color(0xFF2D5016), size: 40),
          ).animate().scale(duration: 600.ms),
          const SizedBox(height: 16),
          Text(
            _t('Comment puis-je vous aider ?', 'كيف يمكنني مساعدتك ؟'),
            style: GoogleFonts.poppins(
              fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),
          Text(
            _t('Posez une question sur vos cultures ou votre jardin',
              'اطرح سؤالاً عن محاصيلك أو حديقتك'),
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  Widget _buildMessage(Map<String, String> message, int index) {
    final isUser = message['role'] == 'user';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF2D5016),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser ? const Color(0xFF2D5016) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
              ),
              child: Text(
                message['text'] ?? '',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: isUser ? Colors.white : const Color(0xFF2D5016),
                  height: 1.5,
                ),
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFFC8A96E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1);
  }

  Widget _buildThinkingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF2D5016),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) =>
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: 8, height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2D5016), shape: BoxShape.circle),
                )
                .animate(onPlay: (c) => c.repeat())
                .fadeIn(delay: Duration(milliseconds: 200 * i))
                .then()
                .fadeOut()
              ),
            ),
          ),
        ],
      ),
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
          border: Border.all(color: const Color(0xFFC8A96E)),
        ),
        child: Text(lang,
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
      ),
    );
  }
}