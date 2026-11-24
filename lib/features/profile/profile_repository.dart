
import '../../../core/api_client.dart';

class ProfileRepository {
  final ApiClient _api = ApiClient();

  Future<Map<String, dynamic>> getProfile(String token) async {
    return await _api.get('/profile', token);
  }
}
