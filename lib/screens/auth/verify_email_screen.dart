import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../admin/admin_dashboard_screen.dart';
import 'iot_choice_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  final String language;

  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.language = 'FR',
  });

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  late String _lang;
  bool _isLoading = false;
  String? _errorMessage;

  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(6, (_) => FocusNode());

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  @override
  void dispose() {
    for (var c in _controllers) c.dispose();
    for (var f in _focusNodes) f.dispose();
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verifierCode() async {
    if (_code.length < 6) {
      setState(() => _errorMessage =
          _t('Entrez les 6 chiffres du code', 'أدخل الرمز المكون من 6 أرقام'));
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('📤 Envoi code: $_code pour email: ${widget.email}');

      final result = await ApiService.verifierEmail(
        email: widget.email,
        code: _code,
      );

      print('📥 Résultat: $result');

      if (result['success'] == true) {
        if (mounted) {
          final role = result['data']['user']['role'];
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => role == 'admin'
                  ? const AdminDashboardScreen()
                  : IoTChoiceScreen(language: _lang),
            ),
            (route) => false,
          );
        }
      } else {
        setState(() {
          _errorMessage = result['message'] ??
              _t('Code incorrect', 'رمز غير صحيح');
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Exception: $e');
      setState(() {
        _errorMessage = _t(
            'Erreur de connexion au serveur', 'خطأ في الاتصال بالخادم');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A3A0A), Color(0xFF2D5016)],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height -
                      MediaQuery.of(context).padding.top -
                      MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  children: [
                    // ── EN-TÊTE ────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 16),
                      child: Column(
                        children: [
                          Container(
                            width: 70, height: 70,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.mark_email_unread_outlined,
                              color: Colors.white, size: 35),
                          ).animate().scale(duration: 600.ms),
                          const SizedBox(height: 10),
                          Text(
                            _t('Vérifiez votre email',
                                'تحقق من بريدك الإلكتروني'),
                            style: GoogleFonts.poppins(
                              color: Colors.white, fontSize: 20,
                              fontWeight: FontWeight.bold),
                          ).animate().fadeIn(delay: 200.ms),
                          const SizedBox(height: 4),
                          Text(
                            _t('Code envoyé à', 'تم إرسال الرمز إلى'),
                            style: GoogleFonts.poppins(
                              color: Colors.white70, fontSize: 12),
                          ),
                          Text(
                            widget.email,
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFC8A96E),
                              fontSize: 13, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // ── ZONE SAISIE ────────────────────────────────
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF5F0E8),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(40),
                          topRight: Radius.circular(40),
                        ),
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const SizedBox(height: 16),
                          Text(
                            _t('Entrez le code de vérification',
                                'أدخل رمز التحقق'),
                            style: GoogleFonts.poppins(
                              fontSize: 17, fontWeight: FontWeight.bold,
                              color: const Color(0xFF2D5016)),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _t('⏱️ Le code expire dans 10 minutes',
                                '⏱️ ينتهي الرمز خلال 10 دقائق'),
                            style: GoogleFonts.poppins(
                              fontSize: 11, color: Colors.grey.shade500),
                          ),
                          const SizedBox(height: 24),

                          // ── 6 CASES OTP ──────────────────────────
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(6, (index) {
                              return SizedBox(
                                width: 44, height: 54,
                                child: TextFormField(
                                  controller: _controllers[index],
                                  focusNode: _focusNodes[index],
                                  keyboardType: TextInputType.number,
                                  maxLength: 1,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2D5016)),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFC8A96E),
                                        width: 1.5)),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF2D5016),
                                        width: 2.5)),
                                  ),
                                  onChanged: (value) {
                                    if (value.isNotEmpty && index < 5) {
                                      _focusNodes[index + 1].requestFocus();
                                    }
                                    if (value.isEmpty && index > 0) {
                                      _focusNodes[index - 1].requestFocus();
                                    }
                                    setState(() {});
                                  },
                                ),
                              );
                            }),
                          ).animate().fadeIn(delay: 300.ms),

                          // ── MESSAGE ERREUR ────────────────────────
                          if (_errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: Colors.red.shade200),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.error_outline,
                                    color: Colors.red, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(_errorMessage!,
                                      style: GoogleFonts.poppins(
                                        color: Colors.red, fontSize: 13)),
                                  ),
                                ]),
                              ),
                            ).animate().fadeIn().shake(),

                          const SizedBox(height: 24),

                          // ── BOUTON VÉRIFIER ───────────────────────
                          SizedBox(
                            width: double.infinity, height: 54,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _verifierCode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2D5016),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                                elevation: 4,
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(
                                      color: Color(0xFFC8A96E))
                                  : Text(
                                      _t('✅ Vérifier le code',
                                          '✅ تحقق من الرمز'),
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white)),
                            ),
                          ).animate().fadeIn(delay: 400.ms),

                          const SizedBox(height: 16),

                          // ── RENVOYER ──────────────────────────────
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _t('Pas reçu le code ? ',
                                    'لم تستلم الرمز ؟ '),
                                style: GoogleFonts.poppins(
                                  color: Colors.grey.shade600,
                                  fontSize: 13)),
                              GestureDetector(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(_t(
                                        '📧 Réinscrivez-vous pour un nouveau code',
                                        '📧 سجل مجدداً للحصول على رمز جديد')),
                                      backgroundColor:
                                          const Color(0xFF8B5E3C),
                                    ),
                                  );
                                },
                                child: Text(
                                  _t('Renvoyer', 'إعادة الإرسال'),
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF2D5016),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // ── RETOUR LOGIN ──────────────────────────
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Text(
                              _t('← Retour à la connexion',
                                  '← العودة إلى تسجيل الدخول'),
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF8B5E3C),
                                fontSize: 13,
                                fontWeight: FontWeight.w500)),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}