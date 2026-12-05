import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSession extends ChangeNotifier {
  AppSession({this._token, this.email, this._preferences});

  static const _storageKey = 'auth.session';
  final SharedPreferences? _preferences;
  String? _token;
  String? email;
  DateTime? _expiresAt;
  Timer? _expiryTimer;

  static Future<AppSession> load() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } on Exception {
      return AppSession();
    }
    final session = AppSession(preferences: preferences);
    try {
      final stored = preferences.getString(_storageKey);
      if (stored == null) return session;
      final data = jsonDecode(stored);
      if (data case {
        'token': final String token,
        'email': final String email,
        'expiresAt': final int milliseconds,
      }) {
        final expiry = DateTime.fromMillisecondsSinceEpoch(milliseconds);
        if (token.isNotEmpty && expiry.isAfter(DateTime.now())) {
          session._token = token;
          session.email = email;
          session._setExpiry(expiry);
          return session;
        }
      }
    } on FormatException {
      // Clear malformed session data below.
    } on TypeError {
      // Clear values saved with an incompatible format.
    } on ArgumentError {
      // Clear an invalid expiry timestamp.
    }
    await session._persist(null);
    return session;
  }

  String? get token {
    final expiry = _expiresAt;
    return expiry != null && !expiry.isAfter(DateTime.now()) ? null : _token;
  }

  void open(String token, String email, Duration lifetime) {
    final expiry = DateTime.now().add(lifetime);
    _token = token;
    this.email = email;
    _setExpiry(expiry);
    unawaited(
      _persist(
        jsonEncode({
          'token': token,
          'email': email,
          'expiresAt': expiry.millisecondsSinceEpoch,
        }),
      ),
    );
    notifyListeners();
  }

  void close() {
    if (_token == null) return;
    _expiryTimer?.cancel();
    _expiresAt = null;
    _token = null;
    email = null;
    unawaited(_persist(null));
    notifyListeners();
  }

  void _setExpiry(DateTime expiry) {
    _expiryTimer?.cancel();
    _expiresAt = expiry;
    _expiryTimer = Timer(expiry.difference(DateTime.now()), close);
  }

  Future<void> _persist(String? value) async {
    final preferences = _preferences;
    if (preferences == null) return;
    try {
      if (value == null) {
        await preferences.remove(_storageKey);
      } else {
        await preferences.setString(_storageKey, value);
      }
    } on Exception {
      // Keep the current session usable when browser storage is unavailable.
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }
}
