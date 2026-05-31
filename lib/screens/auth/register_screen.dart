import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import 'verify_email_screen.dart';

class RegisterScreen extends StatefulWidget {
  final String language;
  const RegisterScreen({super.key, this.language = 'FR'});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _regionController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  late String _lang;

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _passwordController.dispose();
    _regionController.dispose();
    super.dispose();
  }

 Future<void> _register() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _isLoading = true);

  final result = await ApiService.register(
    nom: _nomController.text.trim(),
    prenom: _prenomController.text.trim(),
    email: _emailController.text.trim(),
    motDePasse: _passwordController.text.trim(),
    telephone: _telephoneController.text.trim(),
    region: _regionController.text.trim(),
    langue: _lang == 'FR' ? 'fr' : 'ar',
  );

  setState(() => _isLoading = false);

  if (!mounted) return;

  if (result['success'] == true) {
    // ✅ Inscription réussie → redirige vers verify_email_screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => VerifyEmailScreen(
          email: _emailController.text.trim(),
          language: _lang,
        ),
      ),
    );
  } else {
    // ❌ Erreur (email déjà utilisé, etc.)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? _t('Erreur inscription', 'خطأ في التسجيل')),
        backgroundColor: Colors.red,
      ),
    );
  }
}
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF1A3A0A),
                Color(0xFF2D5016),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios,
                            color: Colors.white),
                      ),
                      Expanded(
                        child: Text(
                          _t('Créer un compte', 'إنشاء حساب'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          _langButton('FR'),
                          const SizedBox(width: 8),
                          _langButton('AR'),
                        ],
                      ),
                    ],
                  ),
                ),
                // Card principale
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF5F0E8),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(40),
                        topRight: Radius.circular(40),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            Text(
                              _t('Informations personnelles',
                                  'المعلومات الشخصية'),
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF2D5016),
                              ),
                            ).animate().fadeIn(duration: 600.ms),
                            const SizedBox(height: 20),
                            // Nom
                            _buildTextField(
                              controller: _nomController,
                              label: _t('Nom', 'الاسم'),
                              icon: Icons.person_outlined,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _t('Entrez votre nom', 'أدخل اسمك');
                                }
                                return null;
                              },
                            ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.2),
                            const SizedBox(height: 12),
                            // Prénom
                            _buildTextField(
                              controller: _prenomController,
                              label: _t('Prénom', 'اللقب'),
                              icon: Icons.person_outlined,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _t(
                                      'Entrez votre prénom', 'أدخل لقبك');
                                }
                                return null;
                              },
                            ).animate().fadeIn(delay: 200.ms).slideX(begin: -0.2),
                            const SizedBox(height: 12),
                            // Email
                            _buildTextField(
                              controller: _emailController,
                              label: _t('Email', 'البريد الإلكتروني'),
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _t('Entrez votre email',
                                      'أدخل بريدك الإلكتروني');
                                }
                                return null;
                              },
                            ).animate().fadeIn(delay: 300.ms).slideX(begin: -0.2),
                            const SizedBox(height: 12),
                            // Téléphone
                            _buildTextField(
                              controller: _telephoneController,
                              label: _t('Téléphone', 'الهاتف'),
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                            ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.2),
                            const SizedBox(height: 12),
                            // Région
                            _buildTextField(
                              controller: _regionController,
                              label: _t('Région', 'المنطقة'),
                              icon: Icons.location_on_outlined,
                            ).animate().fadeIn(delay: 500.ms).slideX(begin: -0.2),
                            const SizedBox(height: 12),
                            // Mot de passe
                            _buildTextField(
                              controller: _passwordController,
                              label: _t('Mot de passe', 'كلمة المرور'),
                              icon: Icons.lock_outlined,
                              obscureText: _obscurePassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: const Color(0xFF6B8F3E),
                                ),
                                onPressed: () => setState(() =>
                                    _obscurePassword = !_obscurePassword),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return _t('Entrez votre mot de passe',
                                      'أدخل كلمة المرور');
                                }
                                if (value.length < 6) {
                                  return _t('Minimum 6 caractères',
                                      'الحد الأدنى 6 أحرف');
                                }
                                return null;
                              },
                            ).animate().fadeIn(delay: 600.ms).slideX(begin: -0.2),
                            const SizedBox(height: 28),
                            // Bouton créer compte
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _register,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2D5016),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 4,
                                ),
                                child: _isLoading
                                    ? const CircularProgressIndicator(
                                        color: Color(0xFFC8A96E))
                                    : Text(
                                        _t('Créer mon compte', 'إنشاء حسابي'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ).animate().fadeIn(delay: 700.ms),
                            const SizedBox(height: 20),
                            // Lien connexion
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _t('Déjà un compte ? ', 'لديك حساب ؟ '),
                                  style: GoogleFonts.poppins(
                                      color: const Color(0xFF8B5E3C)),
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: Text(
                                    _t('Se connecter', 'تسجيل الدخول'),
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF2D5016),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ).animate().fadeIn(delay: 800.ms),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: GoogleFonts.poppins(color: const Color(0xFF2D5016)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: const Color(0xFF6B8F3E)),
        prefixIcon: Icon(icon, color: const Color(0xFF6B8F3E)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFC8A96E), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2D5016), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
      ),
      validator: validator,
    );
  }

  Widget _langButton(String lang) {
    final isSelected = _lang == lang;
    return GestureDetector(
      onTap: () => setState(() => _lang = lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFC8A96E) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFC8A96E)),
        ),
        child: Text(
          lang,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}