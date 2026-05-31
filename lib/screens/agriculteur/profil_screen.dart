import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../auth/login_screen.dart';
import '../auth/iot_choice_screen.dart';
import '../auth/forgot_password_screen.dart';

class ProfilScreen extends StatefulWidget {
  final String language;
  const ProfilScreen({super.key, this.language = 'FR'});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late String _lang;
  Map<String, dynamic>? _user;
  bool _isLoading = true;
  bool _isUploadingPhoto = false;
  Uint8List? _photoBytesWeb;
  final ImagePicker _picker = ImagePicker();
  bool _modeIoT = false;
  String _modeIrrigation = 'aucun';

  @override
  void initState() {
    super.initState();
    _lang = widget.language;
    _loadUser();
    _rechargerDepuisBackend();
    _loadModeIrrigation();
  }

  String _t(String fr, String ar) => _lang == 'FR' ? fr : ar;

  Future<void> _loadModeIrrigation() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() {
      _modeIoT = prefs.getBool('mode_iot') ?? false;
      _modeIrrigation = prefs.getString('mode_irrigation') ?? 'aucun';
    });
  }

  Future<void> _loadUser() async {
    setState(() => _isLoading = true);
    final user = await ApiService.getUser();
    setState(() { _user = user; _isLoading = false; });
  }

  Future<void> _rechargerDepuisBackend() async {
    try {
      final headers = await ApiService.getHeaders();
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/auth/profil'), headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await ApiService.saveUser(data);
        if (mounted) setState(() => _user = data);
      }
    } catch (e) {
      print('⚠️ Erreur rechargement profil: $e');
    }
  }

  Future<void> _choisirPhoto(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source, imageQuality: 80, maxWidth: 800);
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      setState(() => _photoBytesWeb = bytes);
      await _uploadPhotoWeb(photo);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Erreur lors du choix de la photo', 'خطأ في اختيار الصورة')),
        backgroundColor: Colors.red));
    }
  }

  Future<void> _uploadPhotoWeb(XFile photo) async {
    setState(() => _isUploadingPhoto = true);
    try {
      final token = await ApiService.getToken();
      final request = http.MultipartRequest(
        'PUT', Uri.parse('${ApiService.baseUrl}/auth/profil/photo'));
      request.headers['Authorization'] = 'Bearer $token';
      final bytes = await photo.readAsBytes();
      request.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: photo.name));
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final data = jsonDecode(responseBody);
      if (response.statusCode == 200) {
        if (_user != null) _user!['imageprofile'] = data['imageprofile'];
        if (_user != null) await ApiService.saveUser(_user!);
        setState(() => _photoBytesWeb = null);
        await _rechargerDepuisBackend();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('✅ Photo mise à jour !', '✅ تم تحديث الصورة !')),
          backgroundColor: const Color(0xFF2D5016)));
      } else {
        throw Exception(data['message'] ?? 'Erreur upload');
      }
    } catch (e) {
      setState(() => _photoBytesWeb = null);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('❌ Erreur upload: $e', '❌ خطأ في الرفع: $e')),
        backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            Text(_t('Choisir une photo', 'اختر صورة'),
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016))),
            const SizedBox(height: 20),
            ListTile(
              onTap: () { Navigator.pop(ctx); _choisirPhoto(ImageSource.camera); },
              leading: Container(padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF2D5016).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.camera_alt_outlined, color: Color(0xFF2D5016))),
              title: Text(_t('Prendre une photo', 'التقاط صورة'),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500))),
            ListTile(
              onTap: () { Navigator.pop(ctx); _choisirPhoto(ImageSource.gallery); },
              leading: Container(padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF6B8F3E).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.photo_library_outlined, color: Color(0xFF6B8F3E))),
              title: Text(_t('Choisir depuis la galerie', 'اختر من المعرض'),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500))),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await ApiService.deleteToken();
    if (mounted) Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (context) => LoginScreen(language: _lang)),
      (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _lang == 'AR' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F0E8),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF2D5016)))
            : SingleChildScrollView(
                child: Column(children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildInfoSection(),
                  const SizedBox(height: 16),
                  _buildSettingsSection(),
                  const SizedBox(height: 16),
                  _buildLogoutButton(),
                  const SizedBox(height: 30),
                ]),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 60, bottom: 30, left: 20, right: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF1A3A0A), Color(0xFF2D5016)]),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40))),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20))),
          Row(children: [_langButton('FR'), const SizedBox(width: 8), _langButton('AR')]),
        ]),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _showPhotoOptions,
          child: Stack(children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: const Color(0xFFC8A96E),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))]),
              child: ClipOval(
                child: _isUploadingPhoto
                    ? const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                    : _photoBytesWeb != null
                        ? Image.memory(_photoBytesWeb!, fit: BoxFit.cover)
                        : _user?['imageprofile'] != null && (_user!['imageprofile'] as String).isNotEmpty
                            ? Image.network(_user!['imageprofile'], fit: BoxFit.cover,
                                headers: const {'Cache-Control': 'no-cache'},
                                errorBuilder: (ctx, err, stack) => Center(
                                  child: Text(_user!['nom'][0].toUpperCase(),
                                    style: GoogleFonts.poppins(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white))))
                            : Center(child: Text(
                                _user != null ? _user!['nom'][0].toUpperCase() : 'A',
                                style: GoogleFonts.poppins(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.white))))),
            Positioned(bottom: 0, right: 0,
              child: Container(width: 30, height: 30,
                decoration: BoxDecoration(color: const Color(0xFFC8A96E), shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2)),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 16))),
          ]),
        ).animate().fadeIn(duration: 600.ms).scale(),
        const SizedBox(height: 16),
        Text(_user != null ? '${_user!['prenom']} ${_user!['nom']}' : _t('Agriculteur', 'مزارع'),
          style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white))
          .animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFC8A96E).withOpacity(0.3),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFC8A96E))),
          child: Text(_t('🌿 Agriculteur', '🌿 مزارع'),
            style: GoogleFonts.poppins(color: const Color(0xFFC8A96E), fontSize: 13, fontWeight: FontWeight.w600)))
          .animate().fadeIn(delay: 300.ms),
      ]),
    );
  }

  Widget _buildInfoSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.all(16),
            child: Text(_t('Informations personnelles', 'المعلومات الشخصية'),
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)))),
          const Divider(height: 1),
          _buildInfoTile(icon: Icons.email_outlined, label: _t('Email', 'البريد الإلكتروني'), value: _user?['email'] ?? '--', delay: 400),
          const Divider(height: 1),
          _buildInfoTile(icon: Icons.phone_outlined, label: _t('Téléphone', 'الهاتف'), value: _user?['telephone']?.toString() ?? _t('Non renseigné', 'غير محدد'), delay: 500),
          const Divider(height: 1),
          _buildInfoTile(icon: Icons.location_on_outlined, label: _t('Région', 'المنطقة'), value: _user?['region'] ?? _t('Non renseignée', 'غير محددة'), delay: 600),
          const Divider(height: 1),
          _buildInfoTile(icon: Icons.language_outlined, label: _t('Langue', 'اللغة'), value: _lang == 'FR' ? 'Français' : 'العربية', delay: 700),
        ]),
      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
    );
  }

  Widget _buildSettingsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.all(16),
            child: Text(_t('Paramètres', 'الإعدادات'),
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF2D5016)))),
          const Divider(height: 1),
          _buildSettingsTile(icon: Icons.camera_alt_outlined, label: _t('Changer la photo de profil', 'تغيير صورة الملف الشخصي'), onTap: _showPhotoOptions, delay: 750),
          const Divider(height: 1),
          _buildSettingsTile(icon: Icons.translate_outlined, label: _t('Changer la langue', 'تغيير اللغة'), onTap: () => setState(() => _lang = _lang == 'FR' ? 'AR' : 'FR'), delay: 800),
          const Divider(height: 1),
          _buildSettingsTile(icon: Icons.edit_outlined, label: _t('Modifier le profil', 'تعديل الملف الشخصي'), onTap: () {}, delay: 850),
          const Divider(height: 1),
          _buildSettingsTile(
            icon: Icons.lock_outlined,
            label: _t('Changer le mot de passe', 'تغيير كلمة المرور'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ForgotPasswordScreen(language: _lang))),
            delay: 900),
          const Divider(height: 1),
          _buildSettingsTile(
            icon: Icons.sensors,
            label: _t('Mode capteurs IoT', 'وضع أجهزة IoT'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => IoTChoiceScreen(language: _lang))),
            delay: 950),

          // ── TOGGLE MODE IRRIGATION (visible seulement si IoT activé) ──
          if (_modeIoT) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D5016).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.water_drop_outlined, color: Color(0xFF2D5016), size: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_t('Mode irrigation', 'وضع الري'),
                      style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF2D5016))),
                    Text(
                      _modeIrrigation == 'automatique'
                          ? _t('⚡ Automatique', '⚡ تلقائي')
                          : _t('🖱️ Semi-automatique', '🖱️ شبه تلقائي'),
                      style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade500)),
                  ]),
                ),
                // ── TOGGLE SWITCH ────────────────────────────────────
                Switch(
                  value: _modeIrrigation == 'automatique',
                  activeColor: Colors.deepPurple.shade600,
                  onChanged: (value) async {
                    final prefs = await SharedPreferences.getInstance();
                    final newMode = value ? 'automatique' : 'semi_automatique';
                    await prefs.setString('mode_irrigation', newMode);
                    setState(() => _modeIrrigation = newMode);
                  },
                ),
              ]),
            ).animate().fadeIn(delay: 1000.ms),
          ],
        ]),
      ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity, height: 54,
        child: ElevatedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout, color: Colors.white),
          label: Text(_t('Se déconnecter', 'تسجيل الخروج'),
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade600,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 4),
        ),
      ).animate().fadeIn(delay: 800.ms),
    );
  }

  Widget _buildInfoTile({required IconData icon, required String label, required String value, required int delay}) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0xFF2D5016).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: const Color(0xFF2D5016), size: 20)),
      title: Text(label, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade500)),
      subtitle: Text(value, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF2D5016))),
    ).animate().fadeIn(delay: Duration(milliseconds: delay));
  }

  Widget _buildSettingsTile({required IconData icon, required String label, required VoidCallback onTap, required int delay}) {
    return ListTile(
      onTap: onTap,
      leading: Container(padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0xFF2D5016).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: const Color(0xFF2D5016), size: 20)),
      title: Text(label, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: const Color(0xFF2D5016))),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF6B8F3E)),
    ).animate().fadeIn(delay: Duration(milliseconds: delay));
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
        child: Text(lang, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}