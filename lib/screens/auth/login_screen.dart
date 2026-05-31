import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'register_screen.dart';
import '../../services/api_service.dart';
import '../agriculteur/dashboard_screen.dart'; // ← Dashboard directement
import 'forgot_password_screen.dart';
import '../admin/admin_dashboard_screen.dart';

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : login_screen.dart
// RÔLE    : Écran de connexion
//   - Admin → AdminDashboardScreen
//   - Agriculteur → DashboardScreen (mode IoT déjà sauvegardé)
// ═══════════════════════════════════════════════════════════════════════

class LoginScreen extends StatefulWidget {
  final String language;
  const LoginScreen({super.key, this.language = 'FR'});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ── CONNEXION ─────────────────────────────────────────────────────────
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    await ApiService.deleteToken();
    await Future.delayed(const Duration(milliseconds: 100));

    final result = await ApiService.login(
      email: _emailController.text.trim(),
      motDePasse: _passwordController.text.trim(),
    );

    setState(() => _isLoading = false);
    if (!mounted) return;

    if (result['success'] == true) {
      final user = result['data']['user'];
      final role = user['role'];

      // Admin → dashboard admin, Agriculteur → dashboard (mode IoT déjà en mémoire)
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => role == 'admin'
              ? const AdminDashboardScreen()
              : DashboardScreen(language: _lang),
        ),
        (route) => false,
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['message'] ?? _t('Erreur de connexion', 'خطأ في تسجيل الدخول')),
        backgroundColor: Colors.red,
      ),
    );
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
              colors: [Color(0xFF1A3A0A), Color(0xFF2D5016)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _langButton('FR'),
                      const SizedBox(width: 8),
                      _langButton('AR'),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(top: 20),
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
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(height: 20),
                            Container(
  width: 200, height: 200,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    boxShadow: [
      BoxShadow(
        color: const Color.fromARGB(255, 255, 255, 255).withOpacity(0.5),
        blurRadius: 30, spreadRadius: 5),
      BoxShadow(
        color: const Color(0xFFC8A96E).withOpacity(0.2),
        blurRadius: 60, spreadRadius: 10),
    ],
  ),
  child: ClipOval(
    child: Image.asset(
      'assets/images/logo.png',
      fit: BoxFit.cover,
    ),
  ),
).animate().fadeIn(duration: 600.ms).scale(), // ← garde l'animation ✅

                            
                            const SizedBox(height: 16),
                            Text(
                              _t('Bienvenue !', 'مرحباً !'),
                              style: GoogleFonts.poppins(
                                fontSize: 26, fontWeight: FontWeight.bold,
                                color: const Color(0xFF2D5016)),
                            ).animate().fadeIn(delay: 200.ms),
                            Text(
                              _t('Connectez-vous à votre compte', 'سجل دخولك إلى حسابك'),
                              style: GoogleFonts.poppins(
                                fontSize: 14, color: const Color(0xFF8B5E3C)),
                            ).animate().fadeIn(delay: 300.ms),
                            const SizedBox(height: 32),
                            _buildTextField(
                              controller: _emailController,
                              label: _t('Email', 'البريد الإلكتروني'),
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) => v!.isEmpty
                                  ? _t('Entrez votre email', 'أدخل بريدك الإلكتروني') : null,
                            ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.2),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _passwordController,
                              label: _t('Mot de passe', 'كلمة المرور'),
                              icon: Icons.lock_outlined,
                              obscureText: _obscurePassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                  color: const Color(0xFF6B8F3E)),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                              ),
                              validator: (v) => v!.isEmpty
                                  ? _t('Entrez votre mot de passe', 'أدخل كلمة المرور') : null,
                            ).animate().fadeIn(delay: 500.ms).slideX(begin: -0.2),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                onTap: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) =>
                                    ForgotPasswordScreen(language: _lang))),
                                child: Text(
                                  _t('Mot de passe oublié ?', 'نسيت كلمة المرور ؟'),
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF8B5E3C),
                                    fontSize: 13, fontWeight: FontWeight.w500)),
                              ),
                            ).animate().fadeIn(delay: 550.ms),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity, height: 54,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2D5016),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                  elevation: 4,
                                  shadowColor: const Color(0xFF2D5016).withOpacity(0.4)),
                                child: _isLoading
                                    ? const CircularProgressIndicator(
                                        color: Color(0xFFC8A96E))
                                    : Text(
                                        _t('Se connecter', 'تسجيل الدخول'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 16, fontWeight: FontWeight.w600,
                                          letterSpacing: 0.5)),
                              ),
                            ).animate().fadeIn(delay: 600.ms),
                            const SizedBox(height: 20),
                            Row(children: [
                              Expanded(child: Divider(color: Colors.grey.shade300)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(_t('ou', 'أو'),
                                  style: TextStyle(color: Colors.grey.shade500))),
                              Expanded(child: Divider(color: Colors.grey.shade300)),
                            ]),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _t('Pas encore de compte ? ', 'ليس لديك حساب ؟ '),
                                  style: GoogleFonts.poppins(color: const Color(0xFF8B5E3C))),
                                GestureDetector(
                                  onTap: () => Navigator.push(context,
                                    MaterialPageRoute(builder: (_) =>
                                      RegisterScreen(language: _lang))),
                                  child: Text(
                                    _t('Créer un compte', 'إنشاء حساب'),
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFF2D5016),
                                      fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ).animate().fadeIn(delay: 700.ms),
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
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFC8A96E), width: 1)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2D5016), width: 2)),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red, width: 1)),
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
          border: Border.all(color: const Color(0xFFC8A96E))),
        child: Text(lang,
          style: GoogleFonts.poppins(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}