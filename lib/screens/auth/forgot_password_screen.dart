import 'package:flutter/material.dart'; // Package Flutter principal
import 'package:flutter_animate/flutter_animate.dart'; // Animations
import 'package:google_fonts/google_fonts.dart'; // Police Poppins
import '../../services/api_service.dart'; // Service API backend

// ═══════════════════════════════════════════════════════════════════════
// FICHIER : forgot_password_screen.dart
// RÔLE    : Gère la réinitialisation du mot de passe en 2 étapes :
//   ÉTAPE 1 : L'utilisateur entre son email → reçoit un token par email
//   ÉTAPE 2 : L'utilisateur entre le token + nouveau mot de passe
// ═══════════════════════════════════════════════════════════════════════

class ForgotPasswordScreen extends StatefulWidget {
  final String language;
  const ForgotPasswordScreen({super.key, this.language = 'FR'});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}


class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // Clés de formulaire — une par étape
  final _formKey1 = GlobalKey<FormState>(); // Étape 1 : email
  final _formKey2 = GlobalKey<FormState>(); // Étape 2 : token + nouveau mot de passe

  // Contrôleurs des champs texte
  final _emailController = TextEditingController();       // Champ email
  final _tokenController = TextEditingController();       // Champ token reçu par email
  final _newPasswordController = TextEditingController(); // Champ nouveau mot de passe
  final _confirmPasswordController = TextEditingController(); // Confirmation mot de passe

  bool _isLoading = false;        // true = spinner actif
  bool _emailSent = false;        // true = email envoyé → affiche étape 2
  bool _resetSuccess = false;     // true = mot de passe réinitialisé → affiche succès
  bool _obscurePassword = true;   // true = mot de passe masqué
  bool _obscureConfirm = true;    // true = confirmation masquée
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
    _tokenController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ── ÉTAPE 1 : Envoyer l'email de réinitialisation ─────────────────────
  Future<void> _envoyerEmail() async {
    if (!_formKey1.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final result = await ApiService.forgotPassword(
      email: _emailController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      // Email envoyé → passe à l'étape 2 (saisie du token)
      setState(() => _emailSent = true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? _t('Erreur', 'خطأ')),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  // ── ÉTAPE 2 : Réinitialiser le mot de passe avec le token ─────────────
  Future<void> _reinitialiserMotDePasse() async {
    if (!_formKey2.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final result = await ApiService.resetPassword(
        token: _tokenController.text.trim(),     // Token copié depuis l'email
        motDePasse: _newPasswordController.text, // Nouveau mot de passe
      );

      setState(() => _isLoading = false);

      if (result['success'] == true) {
        // Succès → affiche la vue finale
        setState(() => _resetSuccess = true);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(result['message'] ?? _t('Erreur', 'خطأ')),
            backgroundColor: Colors.red,
          ));
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Erreur de connexion', 'خطأ في الاتصال')),
          backgroundColor: Colors.red,
        ));
      }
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
              colors: [Color(0xFF1A3A0A), Color(0xFF2D5016)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // ── En-tête ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                      ),
                      Expanded(
                        child: Text(
                          _t('Mot de passe oublié', 'نسيت كلمة المرور'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 20,
                            fontWeight: FontWeight.bold),
                        ),
                      ),
                      Row(children: [
                        _langButton('FR'),
                        const SizedBox(width: 8),
                        _langButton('AR'),
                      ]),
                    ],
                  ),
                ),

                // ── Contenu selon l'étape ─────────────────────────────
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
                      child: _resetSuccess
                          ? _buildSuccessView()    // Étape 3 : succès
                          : _emailSent
                              ? _buildTokenView()  // Étape 2 : saisie token
                              : _buildEmailView(), // Étape 1 : saisie email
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

  // ── ÉTAPE 1 : Formulaire email ────────────────────────────────────────
  Widget _buildEmailView() {
    return Form(
      key: _formKey1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 30),
          // Icône cadenas
          Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2D5016),
              boxShadow: [BoxShadow(
                color: const Color(0xFF2D5016).withOpacity(0.3),
                blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: const Icon(Icons.lock_reset, size: 50, color: Color(0xFFC8A96E)),
          ).animate().fadeIn(duration: 600.ms).scale(),
          const SizedBox(height: 24),

          Text(
            _t('Réinitialiser le mot de passe', 'إعادة تعيين كلمة المرور'),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 22, fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016)),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),

          Text(
            _t(
              'Entrez votre email — vous recevrez un code de réinitialisation',
              'أدخل بريدك الإلكتروني — ستتلقى رمز إعادة التعيين',
            ),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF8B5E3C)),
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 32),

          // Champ email
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: GoogleFonts.poppins(color: const Color(0xFF2D5016)),
            decoration: _buildInputDecoration(
              label: _t('Email', 'البريد الإلكتروني'),
              icon: Icons.email_outlined,
            ),
            validator: (v) => v!.isEmpty
                ? _t('Entrez votre email', 'أدخل بريدك الإلكتروني') : null,
          ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.2),
          const SizedBox(height: 28),

          // Bouton envoyer
          _buildButton(
            label: _t('📧 Envoyer le code', '📧 إرسال الرمز'),
            onTap: _isLoading ? null : _envoyerEmail,
          ).animate().fadeIn(delay: 500.ms),
          const SizedBox(height: 20),

          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Text(
              _t('← Retour à la connexion', '← العودة إلى تسجيل الدخول'),
              style: GoogleFonts.poppins(
                color: const Color(0xFF2D5016), fontWeight: FontWeight.bold),
            ),
          ).animate().fadeIn(delay: 600.ms),
        ],
      ),
    );
  }

  // ── ÉTAPE 2 : Formulaire token + nouveau mot de passe ─────────────────
  Widget _buildTokenView() {
    return Form(
      key: _formKey2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),

          // Icône email reçu
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF6B8F3E).withOpacity(0.1),
            ),
            child: const Icon(Icons.mark_email_read_outlined,
              size: 50, color: Color(0xFF6B8F3E)),
          ).animate().scale(duration: 600.ms),
          const SizedBox(height: 16),

          Text(
            _t('Email envoyé ! ✅', 'تم إرسال البريد ! ✅'),
            style: GoogleFonts.poppins(
              fontSize: 20, fontWeight: FontWeight.bold,
              color: const Color(0xFF2D5016)),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),

          // Instructions claires
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF2D5016).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF2D5016).withOpacity(0.2)),
            ),
            child: Text(
              _t(
                '📧 Vérifiez votre email ${_emailController.text}\nCopiez le code reçu et collez-le ci-dessous.',
                '📧 تحقق من بريدك ${_emailController.text}\nانسخ الرمز المستلم والصقه أدناه.',
              ),
              style: GoogleFonts.poppins(
                fontSize: 12, color: const Color(0xFF2D5016), height: 1.6),
              textAlign: TextAlign.center,
            ),
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 24),

          // Champ token
          TextFormField(
            controller: _tokenController,
            // maxLines: 3 car le token est long (JWT)
            maxLines: 3,
            style: GoogleFonts.poppins(
              color: const Color(0xFF2D5016), fontSize: 11),
            decoration: _buildInputDecoration(
              label: _t('Collez le code reçu par email', 'الصق الرمز المستلم بالبريد'),
              icon: Icons.vpn_key_outlined,
            ),
            validator: (v) => v!.isEmpty
                ? _t('Collez le code reçu', 'الصق الرمز المستلم') : null,
          ).animate().fadeIn(delay: 400.ms),
          const SizedBox(height: 16),

          // Nouveau mot de passe
          TextFormField(
            controller: _newPasswordController,
            obscureText: _obscurePassword,
            style: GoogleFonts.poppins(color: const Color(0xFF2D5016)),
            decoration: _buildInputDecoration(
              label: _t('Nouveau mot de passe', 'كلمة المرور الجديدة'),
              icon: Icons.lock_outlined,
            ).copyWith(
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF6B8F3E)),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) {
              if (v!.isEmpty) return _t('Champ obligatoire', 'حقل إلزامي');
              if (v.length < 8) return _t('Minimum 8 caractères', 'الحد الأدنى 8 أحرف');
              if (!RegExp(r'[A-Z]').hasMatch(v)) return _t('Au moins 1 majuscule', 'حرف كبير واحد على الأقل');
              if (!RegExp(r'[0-9]').hasMatch(v)) return _t('Au moins 1 chiffre', 'رقم واحد على الأقل');
              return null;
            },
          ).animate().fadeIn(delay: 500.ms),
          const SizedBox(height: 16),

          // Confirmation mot de passe
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirm,
            style: GoogleFonts.poppins(color: const Color(0xFF2D5016)),
            decoration: _buildInputDecoration(
              label: _t('Confirmer le mot de passe', 'تأكيد كلمة المرور'),
              icon: Icons.lock_outlined,
            ).copyWith(
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF6B8F3E)),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) {
              if (v!.isEmpty) return _t('Champ obligatoire', 'حقل إلزامي');
              if (v != _newPasswordController.text) {
                return _t('Mots de passe différents', 'كلمات المرور غير متطابقة');
              }
              return null;
            },
          ).animate().fadeIn(delay: 600.ms),
          const SizedBox(height: 28),

          // Bouton réinitialiser
          _buildButton(
            label: _t('🔐 Réinitialiser le mot de passe', '🔐 إعادة تعيين كلمة المرور'),
            onTap: _isLoading ? null : _reinitialiserMotDePasse,
          ).animate().fadeIn(delay: 700.ms),
        ],
      ),
    );
  }

  // ── ÉTAPE 3 : Vue succès ──────────────────────────────────────────────
  Widget _buildSuccessView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 60),
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF6B8F3E).withOpacity(0.1),
          ),
          child: const Icon(Icons.check_circle_outline,
            size: 60, color: Color(0xFF6B8F3E)),
        ).animate().fadeIn(duration: 600.ms).scale(),
        const SizedBox(height: 24),

        Text(
          _t('Mot de passe modifié ! 🎉', 'تم تغيير كلمة المرور ! 🎉'),
          style: GoogleFonts.poppins(
            fontSize: 22, fontWeight: FontWeight.bold,
            color: const Color(0xFF2D5016)),
        ).animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 12),

        Text(
          _t(
            'Votre mot de passe a été réinitialisé avec succès.\nVous pouvez maintenant vous connecter.',
            'تم إعادة تعيين كلمة مرورك بنجاح.\nيمكنك الآن تسجيل الدخول.',
          ),
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(fontSize: 14, color: const Color(0xFF8B5E3C)),
        ).animate().fadeIn(delay: 300.ms),
        const SizedBox(height: 40),

        _buildButton(
          label: _t('Se connecter', 'تسجيل الدخول'),
          onTap: () => Navigator.pop(context),
        ).animate().fadeIn(delay: 400.ms),
      ],
    );
  }

  // ── Widget bouton réutilisable ─────────────────────────────────────────
  Widget _buildButton({required String label, required VoidCallback? onTap}) {
    return SizedBox(
      width: double.infinity, height: 54,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2D5016),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Color(0xFFC8A96E))
            : Text(label, style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }

  // ── InputDecoration réutilisable ──────────────────────────────────────
  InputDecoration _buildInputDecoration({
    required String label, required IconData icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.poppins(color: const Color(0xFF6B8F3E)),
      prefixIcon: Icon(icon, color: const Color(0xFF6B8F3E)),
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
        child: Text(lang, style: GoogleFonts.poppins(
          color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}