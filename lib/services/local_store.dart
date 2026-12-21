/// Small things that are kept on this device only: code, projects, settings.
/// The website uses localStorage for this.
library;

import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  const LocalStore._(this._data);

  static Future<LocalStore> open() async =>
      LocalStore._(await SharedPreferences.getInstance());

  final SharedPreferences _data;

  String? read(String key) => _data.getString(key);

  void write(String key, String value) => _data.setString(key, value).ignore();

  void remove(String key) => _data.remove(key).ignore();
}
