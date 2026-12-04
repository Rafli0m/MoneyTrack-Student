import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb, VoidCallback;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UnauthorizedException implements Exception {
  final String message;
  UnauthorizedException([this.message = 'Sesi berakhir. Silakan login kembali.']);

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static const Duration _timeout = Duration(seconds: 15);
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get _defaultBaseUrl {
    final configured = _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (configured.isNotEmpty) {
      if (!kDebugMode) {
        final uri = Uri.tryParse(configured);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          throw StateError('Release builds require a valid HTTPS API_BASE_URL.');
        }
      }
      return configured;
    }
    if (!kDebugMode) {
      throw StateError(
        'Missing --dart-define=API_BASE_URL=https://... for release build.',
      );
    }
    return kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api';
  }

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
  );

  // Uses --dart-define=API_BASE_URL in release builds; emulator/localhost defaults in dev
  String _baseUrl = _defaultBaseUrl;
  String? _token;
  VoidCallback? onUnauthorized;

  String get baseUrl => _baseUrl;
  bool get isAuthenticated => _token != null;
  String? get token => _token;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    // Load auth token from encrypted Keystore/Keychain storage
    try {
      _token = await _secureStorage.read(key: 'auth_token');
    } catch (_) {
      _token = null;
    }

    // One-time migration from legacy plaintext SharedPreferences
    if (_token == null) {
      final legacyToken = prefs.getString('auth_token');
      if (legacyToken != null && legacyToken.isNotEmpty) {
        _token = legacyToken;
        try {
          await _secureStorage.write(key: 'auth_token', value: legacyToken);
        } catch (_) {}
        await prefs.remove('auth_token');
      }
    }

    // Allow runtime Base URL override only in debug builds; clear any residual override in release
    if (kDebugMode) {
      _baseUrl = prefs.getString('api_base_url') ?? _defaultBaseUrl;
    } else {
      await prefs.remove('api_base_url');
      _baseUrl = _defaultBaseUrl;
    }
  }

  Future<void> setBaseUrl(String url) async {
    if (!kDebugMode) return;
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    _baseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', normalized);
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    try {
      await _secureStorage.write(key: 'auth_token', value: token);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  Future<void> _clearToken() async {
    _token = null;
    try {
      await _secureStorage.delete(key: 'auth_token');
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('moneytrack_saving_streak');
    await prefs.remove('moneytrack_last_saving_date');
  }

  Map<String, String> _headers() {
    final Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  dynamic _safeDecode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  String _extractErrorMessage(http.Response response, String fallback) {
    final decoded = _safeDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      final errors = decoded['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final firstVal = errors.values.first;
        if (firstVal is List && firstVal.isNotEmpty) {
          return firstVal.first.toString();
        }
      }
      if (decoded['message'] is String && (decoded['message'] as String).isNotEmpty) {
        return decoded['message'] as String;
      }
    }
    return '$fallback (HTTP ${response.statusCode})';
  }

  Future<void> _checkUnauthorized(http.Response response) async {
    if (response.statusCode == 401) {
      await _clearToken();
      onUnauthorized?.call();
      throw UnauthorizedException();
    }
  }

  // --- Auth API ---

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/login'),
          headers: _headers(),
          body: jsonEncode({
            'email': email,
            'password': password,
          }),
        )
        .timeout(_timeout);

    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic> && data['token'] is String) {
      await _saveToken(data['token'] as String);
      return data;
    } else {
      throw Exception(_extractErrorMessage(response, 'Email atau password salah.'));
    }
  }

  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/register'),
          headers: _headers(),
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
            'password_confirmation': password,
          }),
        )
        .timeout(_timeout);

    final data = _safeDecode(response.body);
    if ((response.statusCode == 201 || response.statusCode == 200) &&
        data is Map<String, dynamic> &&
        data['token'] is String) {
      await _saveToken(data['token'] as String);
      return data;
    } else {
      throw Exception(_extractErrorMessage(response, 'Gagal melakukan registrasi.'));
    }
  }

  Future<void> logout() async {
    try {
      await http
          .post(
            Uri.parse('$_baseUrl/logout'),
            headers: _headers(),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Ignore network errors on logout
    } finally {
      await _clearToken();
    }
  }

  Future<Map<String, dynamic>> getUser() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/user'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memuat data user.'));
  }

  // --- Dashboard API ---

  Future<Map<String, dynamic>> getDashboard(String trend) async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/dashboard?trend=$trend'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memuat dashboard.'));
  }

  // --- Transactions API ---

  Future<Map<String, dynamic>> getTransactions({
    String? dateFrom,
    String? dateTo,
    int? categoryId,
    String? tipe,
    String? search,
    int page = 1,
    int perPage = 15,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };
    if (dateFrom != null && dateFrom.isNotEmpty) queryParams['date_from'] = dateFrom;
    if (dateTo != null && dateTo.isNotEmpty) queryParams['date_to'] = dateTo;
    if (categoryId != null) queryParams['category_id'] = categoryId.toString();
    if (tipe != null && tipe.isNotEmpty) queryParams['tipe'] = tipe;
    if (search != null && search.isNotEmpty) queryParams['search'] = search;

    final uri = Uri.parse('$_baseUrl/transactions').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers()).timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memuat daftar transaksi.'));
  }

  Future<Map<String, dynamic>> createTransaction({
    required int categoryId,
    required String tanggal,
    required double nominal,
    required String tipe,
    String? keterangan,
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/transactions'),
          headers: _headers(),
          body: jsonEncode({
            'category_id': categoryId,
            'tanggal': tanggal,
            'nominal': nominal,
            'tipe': tipe,
            'keterangan': keterangan ?? '',
          }),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if ((response.statusCode == 201 || response.statusCode == 200) && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal membuat transaksi.'));
  }

  Future<Map<String, dynamic>> updateTransaction(
    int id, {
    required int categoryId,
    required String tanggal,
    required double nominal,
    required String tipe,
    String? keterangan,
  }) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/transactions/$id'),
          headers: _headers(),
          body: jsonEncode({
            'category_id': categoryId,
            'tanggal': tanggal,
            'nominal': nominal,
            'tipe': tipe,
            'keterangan': keterangan ?? '',
          }),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memperbarui transaksi.'));
  }

  Future<void> deleteTransaction(int id) async {
    final response = await http
        .delete(
          Uri.parse('$_baseUrl/transactions/$id'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Gagal menghapus transaksi.'));
    }
  }

  // --- Categories API ---

  Future<List<dynamic>> getCategories() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/categories'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is List<dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memuat kategori.'));
  }

  Future<Map<String, dynamic>> createCategory({
    required String namaKategori,
    String? icon,
    String? color,
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/categories'),
          headers: _headers(),
          body: jsonEncode({
            'nama_kategori': namaKategori,
            'icon': icon ?? 'piggy-bank',
            'color': color ?? '#FFD93D',
          }),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if ((response.statusCode == 201 || response.statusCode == 200) && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal membuat kategori.'));
  }

  Future<Map<String, dynamic>> updateCategory(
    int id, {
    required String namaKategori,
    String? icon,
    String? color,
  }) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/categories/$id'),
          headers: _headers(),
          body: jsonEncode({
            'nama_kategori': namaKategori,
            'icon': icon ?? 'piggy-bank',
            'color': color ?? '#FFD93D',
          }),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memperbarui kategori.'));
  }

  Future<void> deleteCategory(int id) async {
    final response = await http
        .delete(
          Uri.parse('$_baseUrl/categories/$id'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Gagal menghapus kategori.'));
    }
  }

  // --- Saving Goals API ---

  Future<List<dynamic>> getSavingGoals() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/saving-goals'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is List<dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memuat target tabungan.'));
  }

  Future<Map<String, dynamic>> createSavingGoal({
    required String namaGoal,
    required double targetNominal,
    double terkumpulNominal = 0,
    required String targetTanggal,
    String? keterangan,
  }) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/saving-goals'),
          headers: _headers(),
          body: jsonEncode({
            'nama_goal': namaGoal,
            'target_nominal': targetNominal,
            'terkumpul_nominal': terkumpulNominal,
            'target_tanggal': targetTanggal,
            'keterangan': keterangan ?? '',
          }),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if ((response.statusCode == 201 || response.statusCode == 200) && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal membuat target tabungan.'));
  }

  Future<Map<String, dynamic>> updateSavingGoal(
    int id, {
    required String namaGoal,
    required double targetNominal,
    required String targetTanggal,
    String? keterangan,
  }) async {
    final body = {
      'nama_goal': namaGoal,
      'target_nominal': targetNominal,
      'target_tanggal': targetTanggal,
      'keterangan': keterangan ?? '',
    };

    final response = await http
        .put(
          Uri.parse('$_baseUrl/saving-goals/$id'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memperbarui target tabungan.'));
  }

  Future<void> deleteSavingGoal(int id) async {
    final response = await http
        .delete(
          Uri.parse('$_baseUrl/saving-goals/$id'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Gagal menghapus target tabungan.'));
    }
  }

  Future<Map<String, dynamic>> addFunds(int id, double nominal) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/saving-goals/$id/add-funds'),
          headers: _headers(),
          body: jsonEncode({'nominal': nominal}),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal menambahkan dana tabungan.'));
  }

  Future<Map<String, dynamic>> withdrawFunds(int id, double nominal) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/saving-goals/$id/withdraw-funds'),
          headers: _headers(),
          body: jsonEncode({'nominal': nominal}),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal menarik dana tabungan.'));
  }

  // --- Settings & Profile API ---

  Future<Map<String, dynamic>> getSettings() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/settings'),
          headers: _headers(),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memuat pengaturan.'));
  }

  Future<Map<String, dynamic>> updateSettings({
    String? parentName,
    String? parentPhone,
    String? parentEmail,
    double? monthlyBudget,
  }) async {
    final Map<String, dynamic> body = {};
    if (parentName != null) body['parent_name'] = parentName;
    if (parentPhone != null) body['parent_phone'] = parentPhone;
    if (parentEmail != null) body['parent_email'] = parentEmail;
    if (monthlyBudget != null) body['monthly_budget'] = monthlyBudget;

    final response = await http
        .put(
          Uri.parse('$_baseUrl/settings'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    final data = _safeDecode(response.body);
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return data;
    }
    throw Exception(_extractErrorMessage(response, 'Gagal memperbarui pengaturan.'));
  }

  Future<Map<String, dynamic>> updateProfile(String name, String email, {String? imagePath}) async {
    if (imagePath != null) {
      final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl/profile'));
      request.headers.addAll({
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      });
      request.fields['name'] = name;
      request.fields['email'] = email;
      request.fields['_method'] = 'PUT';
      request.files.add(await http.MultipartFile.fromPath('avatar', imagePath));

      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);
      await _checkUnauthorized(response);
      final data = _safeDecode(response.body);

      if (response.statusCode == 200 && data is Map<String, dynamic>) {
        return data;
      }
      throw Exception(_extractErrorMessage(response, 'Gagal memperbarui profil.'));
    } else {
      final response = await http
          .put(
            Uri.parse('$_baseUrl/profile'),
            headers: _headers(),
            body: jsonEncode({
              'name': name,
              'email': email,
            }),
          )
          .timeout(_timeout);

      await _checkUnauthorized(response);
      final data = _safeDecode(response.body);
      if (response.statusCode == 200 && data is Map<String, dynamic>) {
        return data;
      }
      throw Exception(_extractErrorMessage(response, 'Gagal memperbarui profil.'));
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final response = await http
        .put(
          Uri.parse('$_baseUrl/profile/password'),
          headers: _headers(),
          body: jsonEncode({
            'current_password': currentPassword,
            'password': newPassword,
            'password_confirmation': newPassword,
          }),
        )
        .timeout(_timeout);

    await _checkUnauthorized(response);
    if (response.statusCode != 200) {
      throw Exception(_extractErrorMessage(response, 'Gagal mengubah password.'));
    }
  }
}
