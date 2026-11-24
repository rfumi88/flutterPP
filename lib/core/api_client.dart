
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  static const String baseUrl = 'http://192.168.0.3:8000';

  Future<Map<String, dynamic>> get(String endpoint, String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: {'Authorization': 'Bearer $token'},
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> data, {
    String? token,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> data,
    String token,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );

    return _handleResponse(response);
  }

  // Частичное обновление данных
  Future<Map<String, dynamic>> patch(
    String endpoint,
    Map<String, dynamic> data,
    String token,
  ) async {
    final response = await http.patch(
      Uri.parse('$baseUrl$endpoint'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );

    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> delete(
    String endpoint,
    String token,
  ) async {
    final response = await http.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: {'Authorization': 'Bearer $token'},
    );

    return _handleResponse(response);
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final body = response.body.trim();

    if (body.isEmpty) {
      if (response.statusCode >= 400) {
        throw Exception('Ошибка сервера: ${response.statusCode}');
      }

      return {};
    }

    final dynamic decoded;

    try {
      decoded = jsonDecode(body);
    } catch (_) {
      if (response.statusCode >= 400) {
        throw Exception('Ошибка сервера: ${response.statusCode}');
      }

      return {};
    }

    if (response.statusCode >= 400) {
      if (decoded is Map<String, dynamic>) {
        throw Exception(decoded['detail'] ?? 'Ошибка сервера');
      }

      throw Exception('Ошибка сервера: ${response.statusCode}');
    }

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    return {};
  }
}
