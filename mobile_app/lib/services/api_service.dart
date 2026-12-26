import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);
  @override
  String toString() => message;
}

class ApiService {
  String baseUrl;
  String? token;

  ApiService({required this.baseUrl, this.token});

  String _cleanUrl(String path) {
    final trimmed = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return '$trimmed$path';
  }

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  dynamic _handleResponse(http.Response res) {
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }
    final detail = (body is Map && body['detail'] != null)
        ? body['detail'].toString()
        : 'تعذر الاتصال بالسيرفر (${res.statusCode})';
    throw ApiException(detail, res.statusCode);
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await http
        .post(
          Uri.parse(_cleanUrl('/api/auth/login')),
          headers: _headers(),
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 12));
    return Map<String, dynamic>.from(_handleResponse(res));
  }

  Future<dynamic> get(String path) async {
    final res = await http
        .get(Uri.parse(_cleanUrl(path)), headers: _headers())
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .post(
          Uri.parse(_cleanUrl(path)),
          headers: _headers(),
          body: jsonEncode(body ?? {}),
        )
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final res = await http
        .put(
          Uri.parse(_cleanUrl(path)),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  String wsUrl() {
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '$scheme://${uri.host}$port/ws/live?token=${Uri.encodeComponent(token ?? '')}';
  }
}
