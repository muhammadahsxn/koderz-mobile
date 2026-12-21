/// Remembers the stars of the game and the challenges: always on this device,
/// and in the account when logged in. Item ids look like "game-3" and
/// "challenge-12". See features/practice.js of the website.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

class PracticeService {
  PracticeService(this._api, {required this.userId});

  final ApiClient _api;

  /// Null for a visitor without an account.
  final String? userId;

  final Map<String, int> stars = {};

  /// When each result was saved to the account.
  List<DateTime> times = [];

  bool _isOnline = false;

  String get _key => 'koderz-practice-${userId ?? 'guest'}';

  int starsOf(String id) => stars[id] ?? 0;

  Future<void> load() async {
    stars.clear();
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved != null) {
        stars.addAll((jsonDecode(saved) as Map).cast<String, int>());
      }
    } catch (error) {
      debugPrint('Could not read the saved stars: $error');
    }
    if (userId == null) return;

    try {
      final rows = (await _api.get('/practice'))['progress'] as List;
      _isOnline = true;
      times = [
        for (final row in rows)
          DateTime.parse(row['completed_at'] as String).toLocal(),
      ];
      final online = {
        for (final row in rows) row['item_id'] as String: row['stars'] as int,
      };
      // Anything earned while offline is sent to the account now.
      final offline = {
        for (final MapEntry(:key, :value) in stars.entries)
          if (value > (online[key] ?? 0)) key: value,
      };
      online.forEach((id, count) => stars[id] = max(count, starsOf(id)));
      for (final MapEntry(:key, :value) in offline.entries) {
        try {
          await _send(key, value);
        } on ApiException catch (error) {
          if (error.status != 404) rethrow;
          stars.remove(key); // an admin deleted this level or challenge
        }
      }
      await _store();
    } on ApiException catch (error) {
      debugPrint('Stars are only saved on this device: ${error.message}');
    }
  }

  /// Saves a result if it beats the old one. Throws an ApiException when it
  /// could only be saved on this device.
  Future<void> save(String id, int count) async {
    if (count <= starsOf(id)) return;
    stars[id] = count;
    await _store();
    if (_isOnline) await _send(id, count);
  }

  Future<void> _store() async => (await SharedPreferences.getInstance())
      .setString(_key, jsonEncode(stars));

  Future<void> _send(String id, int count) =>
      _api.put('/practice/$id', {'stars': count});
}
