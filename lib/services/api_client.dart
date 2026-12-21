/// One helper for every call to the Koderz server, like core/api.js on the
/// website. It adds the login token and turns error answers into an
/// ApiException with a readable message.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.status});

  final String message;

  /// HTTP status, or null when the server could not be reached.
  final int? status;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.getToken,
    required this.onUnauthorized,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;

  /// Gives a token that is still valid, or null when nobody is logged in.
  final Future<String?> Function() getToken;

  /// Called when the server refuses the token (401).
  final Future<void> Function(String message) onUnauthorized;

  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) => _send('GET', path);

  Future<Map<String, dynamic>> post(String path, [Object? body]) =>
      _send('POST', path, body);

  Future<Map<String, dynamic>> put(String path, [Object? body]) =>
      _send('PUT', path, body);

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Object? body,
  ]) async {
    final token = await getToken();

    final request = http.Request(method, Uri.parse('$baseUrl/api$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body is Uint8List) {
      request.headers['Content-Type'] = 'image/jpeg';
      request.bodyBytes = body;
    } else if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
    } catch (error) {
      debugPrint('$method $path failed: $error');
      throw const ApiException(
        'Cannot reach the Koderz server. Is it running?',
      );
    }

    final json = _readJson(response);
    final status = response.statusCode;
    if (status >= 200 && status < 300) return json;

    final message = json['message'] as String? ?? 'Request failed ($status).';
    if (status == 401) await onUnauthorized(message);
    throw ApiException(message, status: status);
  }

  /// An answer that is not a JSON object (such as an HTML error page) counts as
  /// empty, so that the status decides what happens.
  Map<String, dynamic> _readJson(http.Response response) {
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      return json is Map<String, dynamic> ? json : {};
    } on FormatException {
      return {};
    }
  }
}
