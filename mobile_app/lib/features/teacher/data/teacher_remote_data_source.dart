import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_service.dart';

class TeacherRemoteDataSource {
  final ApiService _apiService;

  TeacherRemoteDataSource(this._apiService);

  Future<dynamic> getQuizzesByClass(dynamic classId) async {
    final response = await _apiService.get('/classes/$classId/quizzes');
    final data = response.data;
    if (data is Map && data['success'] == true) return data['data'];
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return [];
  }

  Future<dynamic> getClassQuizResults(dynamic classId, dynamic quizId) async {
    final response = await _apiService.get('/classes/$classId/quizzes/$quizId/results');
    final data = response.data;
    if (data is Map && data['success'] == true) return data['data'];
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return [];
  }

  Future<dynamic> getStudentResultDetails(dynamic resultId) async {
    final response = await _apiService.get('/results/$resultId/details');
    final data = response.data;
    if (data is Map && data['success'] == true) return data['data'];
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return data; // Fallback to returning data as is if structure matches direct return or error
  }

  Future<dynamic> getQuizzes() async {
    final response = await _apiService.get('/quizzes');
    final data = response.data;
    if (data is List) return data;
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {
      if (data is Iterable) return data;
    }
    return [];
  }

  Future<dynamic> createQuiz(Map<String, dynamic> data) async {
    final response = await _apiService.post('/quizzes', data: data);
    return response.data;
  }

  Future<dynamic> getQuiz(dynamic quizId) async {
    final response = await _apiService.get('/quizzes/$quizId');
    return response.data;
  }

  Future<dynamic> updateQuiz(dynamic quizId, Map<String, dynamic> data) async {
    final response = await _apiService.put('/quizzes/$quizId', data: data);
    return response.data;
  }

  Future<dynamic> deleteQuiz(dynamic quizId) async {
    final response = await _apiService.delete('/quizzes/$quizId');
    return response.data;
  }

  Future<dynamic> setQuizStatus(dynamic quizId, String status) async {
    final response = await _apiService.post('/quizzes/$quizId/status', data: {'status': status});
    return response.data;
  }

  Future<dynamic> getQuizResults(dynamic quizId) async {
    final response = await _apiService.get('/quizzes/$quizId/results');
    final data = response.data;
    if (data is List) return data;
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return [];
  }

  Future<dynamic> getLiveProgress(dynamic quizId) async {
    final response = await _apiService.get('/quizzes/$quizId/monitoring?t=${DateTime.now().millisecondsSinceEpoch}');
    return response.data;
  }

  Future<dynamic> getDashboard() async {
    final response = await _apiService.get('/dashboard');
    final data = response.data;
    if (data is Map && data['success'] == true) return data['data'];
    return data;
  }

  Future<dynamic> controlAttempt(dynamic resultId, String action) async {
    final response = await _apiService.post('/results/$resultId/control', data: {'action': action});
    return response.data;
  }

  Future<dynamic> adjustTime(dynamic quizId, int minutes) async {
    final response = await _apiService.post('/quizzes/$quizId/adjust-time', data: {'adjustment': minutes});
    return response.data;
  }

  Future<dynamic> addQuestion(dynamic quizId, Map<String, dynamic> data) async {
    final response = await _apiService.post('/quizzes/$quizId/questions', data: data);
    return response.data;
  }

  Future<dynamic> getQuestions(dynamic quizId) async {
    final response = await _apiService.get('/quizzes/$quizId/questions');
    final data = response.data;
    if (data is List) return data;
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return [];
  }

  Future<dynamic> updateQuestion(dynamic questionId, Map<String, dynamic> data) async {
    final response = await _apiService.post('/questions/$questionId', data: data);
    return response.data;
  }

  Future<dynamic> deleteQuestion(dynamic questionId) async {
    final response = await _apiService.delete('/questions/$questionId');
    return response.data;
  }

  Future<dynamic> getClasses() async {
    final response = await _apiService.get('/assigned-classes');
    final data = response.data;
    if (data is List) return data;
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return [];
  }

  Future<dynamic> createClass(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token != null) {
      data['auth_token'] = token; // Add to POST body as well
    }
    final response = await _apiService.post('/classes', data: data);
    return response.data;
  }

  Future<dynamic> uploadStudents(dynamic classId, Map<String, dynamic> data) async {
    final response = await _apiService.post('/classes/$classId/students', data: data);
    return response.data;
  }

  Future<dynamic> setQuizClasses(dynamic teacherId, dynamic quizId, Map<String, dynamic> data) async {
    final response = await _apiService.post('/quizzes/$quizId/classes', data: data);
    return response.data;
  }

  Future<dynamic> getTeacherClassDetails(dynamic classId) async {
    final response = await _apiService.get('/assigned-classes/$classId');
    final data = response.data;
    if (data is Map && data['success'] == true) return data['data'];
    try {
      if (data['success'] == true) return data['data'];
    } catch (_) {}
    return null;
  }

  Future<dynamic> gradeResult(dynamic resultId, Map<String, dynamic> grades) async {
    final response = await _apiService.post('/results/$resultId/grade', data: {'grades': grades});
    return response.data;
  }

  Future<dynamic> getClassGradebook(dynamic classId) async {
    final response = await _apiService.get('/classes/$classId/export');
    final data = response.data;
    if (data is Map && data['success'] == true) return data['data'];
    return null;
  }
}
