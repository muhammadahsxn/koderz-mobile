/// Challenges, game levels and templates: /api/content. No login needed.
library;

import '../models/dashboard.dart';
import '../models/practice.dart';
import 'api_client.dart';

class ContentService {
  const ContentService(this._api);

  final ApiClient _api;

  Future<List<Challenge>> challenges() async => listOf(
    (await _api.get('/content/challenges'))['challenges'],
    Challenge.fromJson,
  );

  /// The challenge, and the id of the next one.
  Future<(Challenge, int?)> challenge(int id) async {
    final json = await _api.get('/content/challenges/$id');
    return (
      Challenge.fromJson(json['challenge'] as Json),
      json['next_id'] as int?,
    );
  }

  Future<List<GameLevel>> levels() async => listOf(
    (await _api.get('/content/game-levels'))['levels'],
    GameLevel.fromJson,
  );

  Future<List<PlaygroundTemplate>> templates() async => listOf(
    (await _api.get('/content/templates'))['templates'],
    PlaygroundTemplate.fromJson,
  );
}
