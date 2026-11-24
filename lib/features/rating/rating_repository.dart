
import '../../core/api_client.dart';

class RatingRepository {
  final ApiClient _api = ApiClient();

  Future<Map<String, dynamic>> getRating(String token) async {
    return await _api.get('/rating', token);
  }
}
