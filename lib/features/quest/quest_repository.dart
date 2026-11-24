
import '../../core/api_client.dart';

class QuestRepository {
  final ApiClient _api = ApiClient();

  final String token;

  QuestRepository(this.token);

  Future<Map<String, dynamic>> getQuestions(String code) async {
    return await _api.get(
      '/quest/$code/questions',
      token,
    );
  }

  Future<Map<String, dynamic>> sendAnswer(
    int questionId,
    String selectedOption,
  ) async {
    return await _api.post(
      '/quest/answer',
      {
        'question_id': questionId,
        'selected_option': selectedOption,
      },
      token: token,
    );
  }
}
