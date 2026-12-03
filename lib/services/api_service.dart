// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/user.dart';

class ApiService {
  // ---------------------------------------------------------
  // Singleton — one instance shared across the whole app
  // ---------------------------------------------------------
  ApiService._();
  static final ApiService instance = ApiService._();

  static String get baseUrl => AppConfig.apiBaseUrl;

  String? _token;

  // ---------------------------------------------------------
  // TOKEN MANAGEMENT
  // (persisted with SharedPreferences so login survives app restart)
  // ---------------------------------------------------------
  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
  }

  Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  // ---------------------------------------------------------
  // HEADERS
  // ---------------------------------------------------------
  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // ---------------------------------------------------------
  // LOW-LEVEL HELPERS
  // ---------------------------------------------------------
  Future<dynamic> _handle(http.Response res) async {
    final body = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }
    // Throw so pages can catch and show a message
    final msg = (body is Map && body['error'] != null)
        ? body['error']
        : 'HTTP ${res.statusCode}';
    throw ApiException(msg, res.statusCode);
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl/$path')
        .replace(queryParameters: query);
    final res = await http.get(uri, headers: _headers);
    return _handle(res);
  }

  Future<dynamic> post(String path, Map<String, dynamic> body,
      {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl/$path')
        .replace(queryParameters: query);
    final res =
        await http.post(uri, headers: _headers, body: jsonEncode(body));
    return _handle(res);
  }

  Future<dynamic> put(String path, Map<String, dynamic> body,
      {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl/$path')
        .replace(queryParameters: query);
    final res =
        await http.put(uri, headers: _headers, body: jsonEncode(body));
    return _handle(res);
  }

  Future<dynamic> delete(String path,
      {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl/$path')
        .replace(queryParameters: query);
    final res = await http.delete(uri, headers: _headers);
    return _handle(res);
  }

  // ---------------------------------------------------------
  // AUTH
  // ---------------------------------------------------------
  Future<User> login(String email, String password) async {
  final data = await post(
    'auth.php',
    {'email': email, 'password': password},
    query: {'action': 'login'},
  );
  await saveToken(data['token']);
  return User.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<User> me() async {
  final data = await get('auth.php', query: {'action': 'me'})
      as Map<String, dynamic>;
  return User.fromJson(data);
  }

  Future<void> logout() async {
    try {
      await post('auth.php', {}, query: {'action': 'logout'});
    } catch (_) {
      // ignore network errors on logout
    }
    await clearToken();
  }

  // ---------------------------------------------------------
  // SERVICES
  // ---------------------------------------------------------
  Future<List<dynamic>> getServices() async =>
      await get('services.php') as List<dynamic>;

  Future<void> addService(Map<String, dynamic> data) =>
      post('services.php', data);

  Future<void> updateService(int id, Map<String, dynamic> data) =>
      put('services.php', data, query: {'id': '$id'});

  Future<void> deleteService(int id) =>
      delete('services.php', query: {'id': '$id'});

  // ---------------------------------------------------------
  // COIFFEURS
  // ---------------------------------------------------------
  Future<List<dynamic>> getCoiffeurs({bool? actifOnly}) async =>
      await get('coiffeurs.php',
          query: actifOnly == true ? {'actif': '1'} : null) as List<dynamic>;

  Future<void> addCoiffeur(Map<String, dynamic> data) =>
      post('coiffeurs.php', data);

  Future<void> updateCoiffeur(int id, Map<String, dynamic> data) =>
      put('coiffeurs.php', data, query: {'id': '$id'});

  Future<void> deleteCoiffeur(int id) =>
      delete('coiffeurs.php', query: {'id': '$id'});

  // ---------------------------------------------------------
  // CLIENTS
  // ---------------------------------------------------------
  Future<List<dynamic>> getClients({String? search}) async =>
      await get('clients.php',
          query: search != null && search.isNotEmpty ? {'search': search} : null)
          as List<dynamic>;

  Future<void> addClient(Map<String, dynamic> data) =>
      post('clients.php', data);

  Future<void> updateClient(int id, Map<String, dynamic> data) =>
      put('clients.php', data, query: {'id': '$id'});

  Future<void> deleteClient(int id) =>
      delete('clients.php', query: {'id': '$id'});

  // ---------------------------------------------------------
  // RENDEZ-VOUS
  // ---------------------------------------------------------
  Future<List<dynamic>> getRendezvous(
      {String? statut, String? date, int? coiffeurId}) async {
    final q = <String, String>{};
    if (statut != null) q['statut'] = statut;
    if (date != null) q['date'] = date;
    if (coiffeurId != null) q['coiffeur_id'] = '$coiffeurId';
    return await get('rendezvous.php', query: q.isEmpty ? null : q)
        as List<dynamic>;
  }

  Future<void> addRendezvous(Map<String, dynamic> data) =>
      post('rendezvous.php', data);

  Future<void> updateRendezvous(int id, Map<String, dynamic> data) =>
      put('rendezvous.php', data, query: {'id': '$id'});

  Future<void> deleteRendezvous(int id) =>
      delete('rendezvous.php', query: {'id': '$id'});

  // ---------------------------------------------------------
  // STATS
  // ---------------------------------------------------------
  Future<Map<String, dynamic>> getStats() async =>
      await get('stats.php') as Map<String, dynamic>;
}

// Custom exception so pages can show friendly messages
class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => message;
}