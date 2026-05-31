import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.1.15:5000/api';

  // ==================== STOCKAGE LOCAL ====================

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> deleteToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  static Future<void> saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) return jsonDecode(userStr);
    return null;
  }

  static Future<Map<String, String>> getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ==================== AUTH ====================

  static Future<Map<String, dynamic>> register({
    required String nom,
    required String prenom,
    required String email,
    required String motDePasse,
    String? telephone,
    String? region,
    String langue = 'fr',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nom': nom, 'prenom': prenom, 'email': email,
          'motDePasse': motDePasse, 'telephone': telephone,
          'region': region, 'langue': langue, 'role': 'agriculteur',
        }),
      ).timeout(const Duration(seconds: 30));
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        return {'success': true, 'data': data, 'email': data['email']};
      }
      return {'success': false, 'message': data['message']};
    } catch (e) {
      return {'success': false, 'message': 'Erreur de connexion au serveur'};
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String motDePasse,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'motDePasse': motDePasse}),
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await saveToken(data['token']);
        await saveUser(data['user']);
        return {'success': true, 'data': data};
      }
      return {'success': false, 'message': data['message']};
    } catch (e) {
      return {'success': false, 'message': 'Erreur de connexion au serveur'};
    }
  }
  

  // ── VÉRIFICATION EMAIL ────────────────────────────────────────────────
  // Le backend retourne : { message, token, user }
  // PAS { data: { token, user } } — structure plate !
  static Future<Map<String, dynamic>> verifierEmail({
    required String email,
    required String code,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/verify-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'code': code}),
      ).timeout(const Duration(seconds: 10)); // ← TIMEOUT ajouté

      print('🔍 verifierEmail status: ${response.statusCode}');
      print('🔍 verifierEmail body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // ── Le backend retourne { token, user } directement ──────────
        final token = data['token'];
        final user = data['user'];

        if (token != null) await saveToken(token);
        if (user != null) await saveUser(user);

        return {
          'success': true,
          'data': {
            'token': token,
            'user': user,
          }
        };
      }
      return {'success': false, 'message': data['message'] ?? 'Code incorrect'};
    } catch (e) {
      print('❌ verifierEmail error: $e');
      return {'success': false, 'message': 'Erreur de connexion au serveur'};
    }
  }

  static Future<Map<String, dynamic>> forgotPassword({
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return {'success': true, 'message': data['message']};
      return {'success': false, 'message': data['message']};
    } catch (e) {
      return {'success': false, 'message': 'Erreur de connexion au serveur'};
    }
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String motDePasse,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/reset-password/$token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'motDePasse': motDePasse}),
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return {'success': true, 'message': data['message']};
      return {'success': false, 'message': data['message']};
    } catch (e) {
      return {'success': false, 'message': 'Erreur de connexion au serveur'};
    }
  }

  // ==================== PARCELLES ====================

  static Future<Map<String, dynamic>> getMesParcelles() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/parcelles'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur parcelles');
    } catch (e) { throw Exception('Erreur de connexion au serveur'); }
  }

  static Future<Map<String, dynamic>> ajouterParcelle(Map<String, dynamic> data) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(Uri.parse('$baseUrl/parcelles'),
        headers: headers, body: jsonEncode(data));
      final body = jsonDecode(response.body);
      if (response.statusCode == 201) return body;
      throw Exception(body['message'] ?? 'Erreur ajout parcelle');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> modifierParcelle(String id, Map<String, dynamic> data) async {
    try {
      final headers = await getHeaders();
      final response = await http.put(Uri.parse('$baseUrl/parcelles/$id'),
        headers: headers, body: jsonEncode(data));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) return body;
      throw Exception(body['message'] ?? 'Erreur modification parcelle');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<void> supprimerParcelle(String id) async {
    try {
      final headers = await getHeaders();
      final response = await http.delete(Uri.parse('$baseUrl/parcelles/$id'), headers: headers);
      if (response.statusCode != 200) {
        final body = jsonDecode(response.body);
        throw Exception(body['message'] ?? 'Erreur suppression parcelle');
      }
    } catch (e) { throw Exception(e.toString()); }

  }

  // ── IoT Status ────────────────────────────────────────────────
static Future<Map<String, dynamic>> getIoTStatus() async {
  final headers = await getHeaders();
  final response = await http.get(
    Uri.parse('$baseUrl/iot/status'), headers: headers);
  return jsonDecode(response.body);
}

// ── Configurer capteur avec parcelleId ────────────────────────
static Future<Map<String, dynamic>> configurerCapteur({
  required String deviceId, required String parcelleId}) async {
  final headers = await getHeaders();
  final response = await http.post(
    Uri.parse('$baseUrl/iot/configurer'),
    headers: headers,
    body: jsonEncode({
      'deviceId': deviceId, 'parcelleId': parcelleId}));
  return jsonDecode(response.body);
}

  // ==================== IRRIGATION ====================

  static Future<Map<String, dynamic>> getMesIrrigations() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/irrigations'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur irrigations');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> getStatsIrrigations() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/irrigations/stats'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur stats irrigation');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> ajouterIrrigation(Map<String, dynamic> data) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(Uri.parse('$baseUrl/irrigations'),
        headers: headers, body: jsonEncode(data));
      final body = jsonDecode(response.body);
      if (response.statusCode == 201) return body;
      throw Exception(body['message'] ?? 'Erreur ajout irrigation');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> modifierIrrigation(String id, Map<String, dynamic> data) async {
    try {
      final headers = await getHeaders();
      final response = await http.put(Uri.parse('$baseUrl/irrigations/$id'),
        headers: headers, body: jsonEncode(data));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) return body;
      throw Exception(body['message'] ?? 'Erreur modification irrigation');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<void> supprimerIrrigation(String id) async {
    try {
      final headers = await getHeaders();
      final response = await http.delete(Uri.parse('$baseUrl/irrigations/$id'), headers: headers);
      if (response.statusCode != 200) {
        final body = jsonDecode(response.body);
        throw Exception(body['message'] ?? 'Erreur suppression irrigation');
      }
    } catch (e) { throw Exception(e.toString()); }
  }

  // ==================== ADMIN ====================

  static Future<Map<String, dynamic>> getAdminStats() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/admin/stats'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur stats admin');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> getAdminUsers() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/admin/users'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur users admin');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> toggleUserStatus(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/admin/users/$userId/toggle'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur toggle');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> getAdminParcelles() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/admin/parcelles'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur parcelles admin');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> getAdminAnalyses() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/admin/analyses'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur analyses admin');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> envoyerNotificationGroupee({
    required String titre,
    required String message,
    required String type,
    String priorite = 'moyenne',
    String? regionCiblee,
  }) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/admin/notifications'),
        headers: headers,
        body: jsonEncode({
          'titre': titre, 'message': message, 'type': type, 'priorite': priorite,
          if (regionCiblee != null) 'regionCiblee': regionCiblee,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) return data;
      throw Exception(data['message'] ?? 'Erreur notification');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> getAdminRegions() async {
    try {
      final headers = await getHeaders();
      final response = await http.get(Uri.parse('$baseUrl/admin/regions'), headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur régions');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> updateAdminUser(
      String userId, Map<String, dynamic> data) async {
    try {
      final headers = await getHeaders();
      final response = await http.put(
        Uri.parse('$baseUrl/admin/users/$userId'),
        headers: headers,
        body: jsonEncode(data));
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) return body;
      throw Exception(body['message'] ?? 'Erreur modification');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> deleteAdminUser(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/users/$userId'),
        headers: headers);
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) return body;
      throw Exception(body['message'] ?? 'Erreur suppression utilisateur');
    } catch (e) { throw Exception(e.toString()); }
  }

  // ==================== IA AGRICOLE ====================

  static Future<Map<String, dynamic>> analyserPlateforme() async {
    try {
      final headers = await getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/ia/analyse'),
        headers: headers);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur analyse IA');
    } catch (e) { throw Exception(e.toString()); }
  }

  static Future<Map<String, dynamic>> chatAssistant({
    required String question,
    Map<String, dynamic>? contexte,
  }) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/ia/chat'),
        headers: headers,
        body: jsonEncode({
          'question': question,
          if (contexte != null) 'contexte': contexte,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return data;
      throw Exception(data['message'] ?? 'Erreur chat IA');
    } catch (e) { throw Exception(e.toString()); }
  }

} // ← Accolade fermante de la classe ApiService