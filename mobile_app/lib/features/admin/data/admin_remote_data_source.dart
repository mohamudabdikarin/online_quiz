import 'package:dio/dio.dart';
import '../../../core/network/api_service.dart';

class AdminRemoteDataSource {
  final ApiService _apiService;

  AdminRemoteDataSource(this._apiService);

  // Stats
  Future<Map<String, dynamic>> getStats({DateTime? startDate, DateTime? endDate}) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['startDate'] = startDate.toIso8601String();
    if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();
    
    final response = await _apiService.get('/admin/stats', queryParameters: queryParams);
    return response.data;
  }

  Future<Map<String, dynamic>> getReports({DateTime? startDate, DateTime? endDate}) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['startDate'] = startDate.toIso8601String();
    if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();

    final response = await _apiService.get('/admin/reports', queryParameters: queryParams);
    return response.data;
  }

  // User Management
  Future<List<dynamic>> getUsers({String? type, bool unassignedOnly = false}) async {
    final queryParams = <String, dynamic>{};
    if (type != null) queryParams['type'] = type;
    if (unassignedOnly) queryParams['unassigned_only'] = 'true';
    
    final response = await _apiService.get('/admin/users', queryParameters: queryParams.isNotEmpty ? queryParams : null);
    if (response.data['success'] == true) {
      return response.data['data'];
    }
    return [];
  }

  Future<Map<String, dynamic>> createUser(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/admin/users', data: data);
      return response.data;
    } on DioException catch (e) {
      if (e.response?.data != null && e.response?.data is Map) {
        return e.response?.data as Map<String, dynamic>;
      }
      return {'success': false, 'message': e.message ?? 'Connection error'};
    }
  }

  Future<Map<String, dynamic>> updateUser(dynamic userId, Map<String, dynamic> data) async {
    try {
      final response = await _apiService.put('/admin/users/$userId', data: data);
      return response.data;
    } on DioException catch (e) {
      if (e.response?.data != null && e.response?.data is Map) {
        return e.response?.data as Map<String, dynamic>;
      }
      return {'success': false, 'message': e.message ?? 'Connection error'};
    }
  }

  Future<Map<String, dynamic>> deleteUser(dynamic userId) async {
    try {
      final response = await _apiService.delete('/admin/users/$userId');
      return response.data;
    } on DioException catch (e) {
      if (e.response?.data != null && e.response?.data is Map) {
        return e.response?.data as Map<String, dynamic>;
      }
      return {'success': false, 'message': e.message ?? 'Connection error'};
    }
  }

  // Class Management
  Future<List<dynamic>> getClasses() async {
    final response = await _apiService.get('/admin/classes');
    if (response.data['success'] == true) {
      return response.data['data'];
    }
    return [];
  }

  Future<Map<String, dynamic>> createClass(Map<String, dynamic> data) async {
    final response = await _apiService.post('/admin/classes', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> updateClass(dynamic classId, Map<String, dynamic> data) async {
    final response = await _apiService.put('/admin/classes/$classId', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> deleteClass(dynamic classId) async {
    final response = await _apiService.delete('/admin/classes/$classId');
    return response.data;
  }

  Future<Map<String, dynamic>> assignTeacher(dynamic classId, dynamic teacherId) async {
    final response = await _apiService.post('/admin/classes/$classId/assign-teacher', data: {'teacher_id': teacherId});
    return response.data;
  }

  Future<Map<String, dynamic>> removeTeacher(dynamic classId, dynamic teacherId) async {
    final response = await _apiService.post('/admin/classes/$classId/remove-teacher', data: {'teacher_id': teacherId});
    return response.data;
  }

  Future<void> assignStudent(String classId, String studentId) async {
    await _apiService.post('/admin/classes/$classId/assign-student', data: {'student_id': studentId});
  }

  Future<void> removeStudent(String classId, String studentId) async {
    await _apiService.post('/admin/classes/$classId/remove-student', data: {'student_id': studentId});
  }

  Future<void> assignSubject(String classId, String subjectId) async {
    await _apiService.post('/admin/classes/$classId/assign-subject', data: {'subject_id': subjectId});
  }

  Future<void> removeSubject(String classId, String subjectId) async {
    await _apiService.post('/admin/classes/$classId/remove-subject', data: {'subject_id': subjectId});
  }



  Future<Map<String, dynamic>> getClassDetails(dynamic classId) async {
    // Add specific timeout for this call to prevent infinite loading
    final response = await _apiService.get('/admin/classes/$classId').timeout(
      const Duration(seconds: 5), 
      onTimeout: () => throw Exception('Connection timed out while fetching class details'),
    );
    return response.data;
  }

  // Subject Management
  Future<List<dynamic>> getSubjects() async {
    final response = await _apiService.get('/admin/subjects');
    if (response.data['success'] == true) {
      return response.data['data'];
    }
    return [];
  }

  Future<Map<String, dynamic>> createSubject(Map<String, dynamic> data) async {
    final response = await _apiService.post('/admin/subjects', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> updateSubject(dynamic subjectId, Map<String, dynamic> data) async {
    final response = await _apiService.put('/admin/subjects/$subjectId', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> deleteSubject(dynamic subjectId) async {
    final response = await _apiService.delete('/admin/subjects/$subjectId');
    return response.data;
  }
}
