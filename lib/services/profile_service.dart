/// The user's own account: /api/profile.
library;

import 'dart:typed_data';

import '../models/profile.dart';
import 'api_client.dart';

class ProfileService {
  const ProfileService(this._api);

  final ApiClient _api;

  Future<Profile> fetchMine() async => _read(await _api.get('/profile/me'));

  Future<Profile> rename(String fullName) async =>
      _read(await _api.put('/profile/me', {'full_name': fullName}));

  /// [jpeg] is sent as it is, not as JSON.
  Future<Profile> savePicture(Uint8List jpeg) async =>
      _read(await _api.put('/profile/avatar', jpeg));

  Future<Profile> removePicture() async =>
      _read(await _api.delete('/profile/avatar'));

  Profile _read(Map<String, dynamic> json) =>
      Profile.fromJson(json['profile'] as Map<String, dynamic>);
}
