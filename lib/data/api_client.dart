import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Thin REST client for the Express/Prisma backend. Holds the session token
/// in memory only — matches this app's existing behaviour of always starting
/// at the login screen (no persisted session across app restarts).
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String? token;

  /// The Android emulator cannot reach the Mac as "localhost" (that is the emulator itself): 10.0.2.2 is the Mac.
  String get baseUrl {
    final url = dotenv.env['API_BASE_URL'] ?? 'http://localhost:4000';
    return !kIsWeb && Platform.isAndroid ? url.replaceFirst('//localhost', '//10.0.2.2') : url;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// Called when the server rejects a signed-in token (HTTP 401): the app signs out and shows the login screen.
  static void Function()? onUnauthorized;

  dynamic _handle(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return jsonDecode(res.body);
    }
    // A wrong password at login is also a 401, but then there is no token yet, so it is not treated as an expired session.
    if (res.statusCode == 401 && token != null) {
      token = null;
      onUnauthorized?.call();
      throw ApiException('Your session expired. Please sign in again.');
    }
    var message = 'Request failed (${res.statusCode})';
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body['error'] != null) message = body['error'].toString();
    } catch (_) {
      // Non-JSON error body — keep the generic message.
    }
    throw ApiException(message);
  }

  Future<dynamic> get(String path) async {
    return _handle(await http.get(Uri.parse('$baseUrl$path'), headers: _headers));
  }

  Future<dynamic> post(String path, Object? body) async {
    return _handle(await http.post(Uri.parse('$baseUrl$path'), headers: _headers, body: jsonEncode(body)));
  }

  Future<dynamic> put(String path, Object? body) async {
    return _handle(await http.put(Uri.parse('$baseUrl$path'), headers: _headers, body: jsonEncode(body)));
  }

  Future<dynamic> delete(String path) async {
    return _handle(await http.delete(Uri.parse('$baseUrl$path'), headers: _headers));
  }
}

/// `GET` response list helper — every list endpoint returns a bare JSON array.
List<Map<String, dynamic>> asList(dynamic json) => (json as List).cast<Map<String, dynamic>>();
