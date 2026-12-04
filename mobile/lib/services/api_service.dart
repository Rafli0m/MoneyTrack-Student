import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // For Android emulator, 10.0.2.2 maps to the host machine's localhost
  // For web (e.g. Edge), localhost is the same host.
  String _baseUrl = kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api';
  String? _token;

  String get baseUrl => _baseUrl;
  bool get isAuthenticated => _token != null;
  String? get token => _token;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final defaultUrl = kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api';
    _baseUrl = prefs.getString('api_base_url') ?? defaultUrl;
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', url);
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<void> _clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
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

  // --- Auth API ---

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/login'),
      headers: _headers(),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      await _saveToken(data['token']);
      return data;
    } else {
      throw Exception(data['message'] ?? 'Email atau password salah.');
    }
  }

  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/register'),
      headers: _headers(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 201 || response.statusCode == 200) {
      await _saveToken(data['token']);
      return data;
    } else {
      throw Exception(data['message'] ?? 'Gagal melakukan registrasi.');
    }
  }

  Future<void> logout() async {
    try {
      await http.post(
        Uri.parse('$_baseUrl/logout'),
        headers: _headers(),
      );
    } catch (_) {
      // Ignore network errors on logout
    } finally {
      await _clearToken();
    }
  }

  Future<Map<String, dynamic>> getUser() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user'),
      headers: _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      if (response.statusCode == 401) {
        await _clearToken();
      }
      throw Exception('Gagal memuat data user.');
    }
  }

  // --- Dashboard API ---

  Future<Map<String, dynamic>> getDashboard(String trend) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/dashboard?trend=$trend'),
      headers: _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      if (response.statusCode == 401) {
        await _clearToken();
      }
      throw Exception('Gagal memuat dashboard.');
    }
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
    final response = await http.get(uri, headers: _headers());

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal memuat daftar transaksi.');
    }
  }

  Future<Map<String, dynamic>> createTransaction({
    required int categoryId,
    required String tanggal,
    required double nominal,
    required String tipe,
    String? keterangan,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/transactions'),
      headers: _headers(),
      body: jsonEncode({
        'category_id': categoryId,
        'tanggal': tanggal,
        'nominal': nominal,
        'tipe': tipe,
        'keterangan': keterangan ?? '',
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal membuat transaksi.');
    }
  }

  Future<Map<String, dynamic>> updateTransaction(
    int id, {
    required int categoryId,
    required String tanggal,
    required double nominal,
    required String tipe,
    String? keterangan,
  }) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/transactions/$id'),
      headers: _headers(),
      body: jsonEncode({
        'category_id': categoryId,
        'tanggal': tanggal,
        'nominal': nominal,
        'tipe': tipe,
        'keterangan': keterangan ?? '',
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal memperbarui transaksi.');
    }
  }

  Future<void> deleteTransaction(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/transactions/$id'),
      headers: _headers(),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal menghapus transaksi.');
    }
  }

  // --- Categories API ---

  Future<List<dynamic>> getCategories() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/categories'),
      headers: _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal memuat kategori.');
    }
  }

  Future<Map<String, dynamic>> createCategory({
    required String namaKategori,
    String? icon,
    String? color,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/categories'),
      headers: _headers(),
      body: jsonEncode({
        'nama_kategori': namaKategori,
        'icon': icon ?? 'piggy-bank',
        'color': color ?? '#FFD93D',
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal membuat kategori.');
    }
  }

  Future<Map<String, dynamic>> updateCategory(
    int id, {
    required String namaKategori,
    String? icon,
    String? color,
  }) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/categories/$id'),
      headers: _headers(),
      body: jsonEncode({
        'nama_kategori': namaKategori,
        'icon': icon ?? 'piggy-bank',
        'color': color ?? '#FFD93D',
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal memperbarui kategori.');
    }
  }

  Future<void> deleteCategory(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/categories/$id'),
      headers: _headers(),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal menghapus kategori.');
    }
  }

  // --- Saving Goals API ---

  Future<List<dynamic>> getSavingGoals() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/saving-goals'),
      headers: _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal memuat target tabungan.');
    }
  }

  Future<Map<String, dynamic>> createSavingGoal({
    required String namaGoal,
    required double targetNominal,
    double terkumpulNominal = 0,
    required String targetTanggal,
    String? keterangan,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/saving-goals'),
      headers: _headers(),
      body: jsonEncode({
        'nama_goal': namaGoal,
        'target_nominal': targetNominal,
        'terkumpul_nominal': terkumpulNominal,
        'target_tanggal': targetTanggal,
        'keterangan': keterangan ?? '',
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal membuat target tabungan.');
    }
  }

  Future<Map<String, dynamic>> updateSavingGoal(
    int id, {
    required String namaGoal,
    required double targetNominal,
    required double terkumpulNominal,
    required String targetTanggal,
    String? keterangan,
    String? status,
  }) async {
    final body = {
      'nama_goal': namaGoal,
      'target_nominal': targetNominal,
      'terkumpul_nominal': terkumpulNominal,
      'target_tanggal': targetTanggal,
      'keterangan': keterangan ?? '',
    };
    if (status != null) {
      body['status'] = status;
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/saving-goals/$id'),
      headers: _headers(),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal memperbarui target tabungan.');
    }
  }

  Future<void> deleteSavingGoal(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/saving-goals/$id'),
      headers: _headers(),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal menghapus target tabungan.');
    }
  }

  Future<Map<String, dynamic>> addFunds(int id, double nominal) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/saving-goals/$id/add-funds'),
      headers: _headers(),
      body: jsonEncode({'nominal': nominal}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal menambahkan dana tabungan.');
    }
  }

  Future<Map<String, dynamic>> withdrawFunds(int id, double nominal) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/saving-goals/$id/withdraw-funds'),
      headers: _headers(),
      body: jsonEncode({'nominal': nominal}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal menarik dana tabungan.');
    }
  }

  // --- Settings & Profile API ---

  Future<Map<String, dynamic>> getSettings() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/settings'),
      headers: _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal memuat pengaturan.');
    }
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

    final response = await http.put(
      Uri.parse('$_baseUrl/settings'),
      headers: _headers(),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal memperbarui pengaturan.');
    }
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

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Gagal memperbarui profil.');
      }
    } else {
      final response = await http.put(
        Uri.parse('$_baseUrl/profile'),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'email': email,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Gagal memperbarui profil.');
      }
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/profile/password'),
      headers: _headers(),
      body: jsonEncode({
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': newPassword,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal mengubah password.');
    }
  }
}
