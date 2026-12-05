import 'package:flutter/foundation.dart';

class AppSession extends ChangeNotifier {
  AppSession({this._token, this.email});
  String? _token;
  String? email;
  String? get token => _token;

  void open(String token, String email) {
    _token = token;
    this.email = email;
    notifyListeners();
  }

  void close() {
    if (_token == null) return;
    _token = null;
    email = null;
    notifyListeners();
  }
}
