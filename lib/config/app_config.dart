/// Where the Koderz server and Supabase are.
///
/// Nothing secret belongs here. The values can be given when the app starts:
///   flutter run ... --dart-define-from-file=config/local.json
/// Without them the app uses the server on this computer, and asks it for the
/// public Supabase settings (GET /api/config), just like the website.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// The public values that the login needs.
class SupabaseSettings {
  const SupabaseSettings({required this.url, required this.publishableKey});

  final String url;
  final String publishableKey;
}

/// A start-up problem, with a message that can be shown to the user.
class ConfigException implements Exception {
  const ConfigException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AppConfig {
  static const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const _supabaseKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Address of the Express server, without a slash at the end.
  static String get apiBaseUrl {
    if (_apiBaseUrl.isNotEmpty) {
      return _apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    }
    // Inside the Android emulator, "localhost" is the emulator itself.
    // 10.0.2.2 is the computer that it runs on.
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return isAndroid ? 'http://10.0.2.2:5000' : 'http://localhost:5000';
  }

  static Future<SupabaseSettings> loadSupabaseSettings(
    http.Client client,
  ) async {
    if (_supabaseUrl.isNotEmpty && _supabaseKey.isNotEmpty) {
      return const SupabaseSettings(
        url: _supabaseUrl,
        publishableKey: _supabaseKey,
      );
    }

    final http.Response response;
    try {
      response = await client
          .get(Uri.parse('$apiBaseUrl/api/config'))
          .timeout(const Duration(seconds: 15));
    } catch (error) {
      debugPrint('Could not load the settings: $error');
      throw ConfigException('Cannot reach the Koderz server at $apiBaseUrl.');
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return SupabaseSettings(
        url: json['supabaseUrl'] as String,
        publishableKey: json['supabasePublishableKey'] as String,
      );
    } catch (error) {
      debugPrint('Unexpected settings (${response.statusCode}): $error');
      throw const ConfigException(
        'The Koderz server did not send its login settings. Check its .env file.',
      );
    }
  }
}
