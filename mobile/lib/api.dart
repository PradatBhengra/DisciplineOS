import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Server address, set at build time: --dart-define=API_BASE=https://your-app.onrender.com
const apiBase = String.fromEnvironment('API_BASE');

class ApiException implements Exception {
  ApiException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Talks to the existing DisciplineOS Express API with a Bearer token.
class Api {
  Api({this.baseUrl = apiBase, http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  String? token;
  void Function()? onUnauthorized;

  Future<dynamic> request(String path, {String method = 'GET', Object? body}) async {
    if (baseUrl.isEmpty) throw ApiException('No server address. Build with --dart-define=API_BASE=<url>.');
    final req = http.Request(method, Uri.parse('$baseUrl/api$path'))
      ..headers['Content-Type'] = 'application/json';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) req.body = jsonEncode(body);

    final http.Response res;
    try {
      // Long timeout: the free Render server can take ~50s to wake up
      res = await http.Response.fromStream(await _client.send(req).timeout(const Duration(seconds: 75)));
    } on TimeoutException {
      throw ApiException('The server took too long to answer. Try again.');
    } on Exception {
      throw ApiException('Could not reach the server. Check your internet connection.');
    }

    dynamic data;
    try {
      data = res.body.isEmpty ? null : jsonDecode(res.body);
    } on FormatException {
      data = null;
    }
    if (res.statusCode == 401 && !path.startsWith('/auth/')) {
      onUnauthorized?.call();
      throw ApiException('Your session expired. Please log in again.', 401);
    }
    if (res.statusCode >= 400) {
      final msg = data is Map && data['message'] is String ? data['message'] as String : 'Request failed (${res.statusCode})';
      throw ApiException(msg, res.statusCode);
    }
    return data;
  }

  Future<Session> login(String email, String password) async =>
      Session.fromJson(await request('/auth/login', method: 'POST', body: {'email': email, 'password': password}));

  Future<Session> register(String name, String email, String password) async => Session.fromJson(
      await request('/auth/register', method: 'POST', body: {'name': name, 'email': email, 'password': password}));

  Future<AppData> bootstrap() async => AppData.fromJson(await request('/data') as Map<String, dynamic>);

  Future<Map<String, dynamic>> create(String resource, Map<String, dynamic> body) async =>
      await request('/$resource', method: 'POST', body: body) as Map<String, dynamic>;

  Future<Map<String, dynamic>> update(String resource, String id, Map<String, dynamic> body) async =>
      await request('/$resource/$id', method: 'PUT', body: body) as Map<String, dynamic>;

  Future<void> delete(String resource, String id) => request('/$resource/$id', method: 'DELETE');

  Future<void> setHabitCheck(String habitId, String weekKey, String day, bool checked) => request(
      '/habits/$habitId/checks',
      method: 'PUT',
      body: {'weekKey': weekKey, 'day': day, 'checked': checked});

  Future<Attendance> markAttendance(String id, String status) async => Attendance.fromJson(
      await request('/attendance/$id/mark', method: 'PATCH', body: {'status': status}) as Map<String, dynamic>);
}
