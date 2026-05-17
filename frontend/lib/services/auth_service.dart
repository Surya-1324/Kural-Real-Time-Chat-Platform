import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthService extends ChangeNotifier {
  final ApiService _api;
  final SharedPreferences _prefs;

  int? _userId;
  String? _username;
  String? _token;

  AuthService(this._api, this._prefs) {
    _loadFromPrefs();
  }

  int? get userId   => _userId;
  String? get username => _username;
  bool get isLoggedIn  => _token != null && _userId != null;

  void _loadFromPrefs() {
    _token    = _prefs.getString('token');
    _userId   = _prefs.getInt('userId');
    _username = _prefs.getString('username');
    if (_token != null) _api.setToken(_token!);
  }

  Future<void> login(String email, String password) async {
    final data = await _api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    await _saveSession(data);
  }

  Future<void> register(String username, String email, String password, String displayName) async {
    final data = await _api.post('/auth/register', {
      'username': username,
      'email': email,
      'password': password,
      'displayName': displayName,
    });
    await _saveSession(data);
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    _token    = data['accessToken'];
    _userId   = data['userId'];
    _username = data['username'];

    _api.setToken(_token!);
    await _prefs.setString('token', _token!);
    await _prefs.setInt('userId', _userId!);
    await _prefs.setString('username', _username!);
    notifyListeners();
  }

  Future<void> logout() async {
    _token    = null;
    _userId   = null;
    _username = null;
    _api.clearToken();
    await _prefs.clear();
    notifyListeners();
  }
}
