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
    api.session.open(token.text('accessToken'), email);
  }

  Future<Json> profile() => api.get('/api/auth/me');
}
