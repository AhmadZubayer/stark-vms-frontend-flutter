import '../../../core/models/api_model.dart';
import '../../../core/network/api_client.dart';

class AuthRepository {
  AuthRepository(this.api);
  final ApiClient api;

  Future<void> login(String email, String password) async {
    final token =
        await api.request(
              'POST',
              '/api/auth/login',
              body: {'userEmail': email, 'password': password},
              authenticated: false,
            )
            as Json;
    final accessToken = token.text('accessToken');
    final expiresIn = token['expiresIn'];
    if (accessToken.isEmpty || expiresIn is! int || expiresIn <= 0) {
      throw const FormatException('Invalid sign-in response.');
    }
    api.session.open(accessToken, email, Duration(seconds: expiresIn));
  }

  Future<Json> profile() => api.get('/api/auth/me');
}
