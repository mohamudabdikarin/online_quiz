import '../../../core/network/api_service.dart';

class StudentRemoteDataSource {
  final ApiService _apiService;

  StudentRemoteDataSource(this._apiService);

  Future<Map<String, dynamic>> enterExam(String roomCode, String studentId) async {
    final response = await _apiService.post('/student/enter', data: {
      'room_code': roomCode,
      'student_id': studentId,
    });
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> startExam(dynamic quizId, dynamic studentDbId) async {
    final response = await _apiService.post('/student/start', data: {
      'quiz_id': quizId,
      'student_db_id': studentDbId,
    });
    return Map<String, dynamic>.from(response.data);
  }

  Future<List<dynamic>> getQuestions(dynamic quizId) async {
    final response = await _apiService.get('/student/exam/$quizId/questions');
    if (response.data is List) {
      final List<dynamic> rawList = response.data;
      return rawList.map((q) {
        final Map<String, dynamic> qMap = Map<String, dynamic>.from(q as Map);
        qMap['id'] = qMap['id'] ?? qMap['_id'];
        return qMap;
      }).toList();
    } else if (response.data is Map && response.data['success'] == true) {
      final List<dynamic> rawList = response.data['data'] ?? [];
      return rawList.map((q) {
        final Map<String, dynamic> qMap = Map<String, dynamic>.from(q as Map);
        qMap['id'] = qMap['id'] ?? qMap['_id'];
        return qMap;
      }).toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> submitAnswer({
    required dynamic resultId,
    required dynamic questionId,
    required dynamic answer,
    required int timeTaken,
  }) async {
    final response = await _apiService.post('/student/answer', data: {
      'result_id': resultId,
      'question_id': questionId,
      'answer': answer,
      'time_taken': timeTaken,
    });
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> getAttemptStatus(dynamic resultId) async {
    final response = await _apiService.get('/student/results/$resultId/status_check');
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> getQuizStatus(dynamic quizId) async {
    final response = await _apiService.get('/student/quiz/$quizId/status');
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> updateResultStatus(dynamic resultId, String status) async {
    final response = await _apiService.post('/student/results/$resultId/status', data: {
      'status': status,
    });
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> getResult(dynamic resultId) async {
    final response = await _apiService.get('/student/results/$resultId');
    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> finishExam(dynamic resultId, {bool isTimeout = false}) async {
    final response = await _apiService.post('/student/finish', data: {
      'result_id': resultId,
      'is_timeout': isTimeout,
    });
    return Map<String, dynamic>.from(response.data);
  }
}
