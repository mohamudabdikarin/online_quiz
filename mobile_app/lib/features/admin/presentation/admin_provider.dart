import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/admin_remote_data_source.dart';
import '../../../core/network/api_service.dart';

class AdminState {
  final bool isInitialLoading;
  final bool isActionLoading;
  final Map<String, dynamic> stats;
  final Map<String, dynamic> reports;
  final List<dynamic> users;
  final List<dynamic> teachers; // Added separate list for teachers
  final List<dynamic> classes;
  final List<dynamic> subjects;
  final Map<String, dynamic>? selectedClass;
  final String? error;

  AdminState({
    this.isInitialLoading = false,
    this.isActionLoading = false,
    this.stats = const {},
    this.reports = const {},
    this.users = const [],
    this.teachers = const [], // Initialize
    this.classes = const [],
    this.subjects = const [],
    this.selectedClass,
    this.error,
  });

  AdminState copyWith({
    bool? isInitialLoading,
    bool? isActionLoading,
    Map<String, dynamic>? stats,
    Map<String, dynamic>? reports,
    List<dynamic>? users,
    List<dynamic>? teachers,
    List<dynamic>? classes,
    List<dynamic>? subjects,
    Map<String, dynamic>? selectedClass,
    bool clearSelectedClass = false,
    String? error,
  }) {
    return AdminState(
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isActionLoading: isActionLoading ?? this.isActionLoading,
      stats: stats ?? this.stats,
      reports: reports ?? this.reports,
      users: users ?? this.users,
      teachers: teachers ?? this.teachers,
      classes: classes ?? this.classes,
      subjects: subjects ?? this.subjects,
      selectedClass: clearSelectedClass ? null : (selectedClass ?? this.selectedClass),
      error: error,
    );
  }
}

final adminDataSourceProvider = Provider((ref) => AdminRemoteDataSource(ApiService()));

class AdminNotifier extends StateNotifier<AdminState> {
  final AdminRemoteDataSource _dataSource;

  AdminNotifier(this._dataSource) : super(AdminState());

  void clearSelectedClass() {
    state = state.copyWith(clearSelectedClass: true, error: null);
  }

  Future<void> fetchStats({DateTime? startDate, DateTime? endDate}) async {
    state = state.copyWith(isInitialLoading: true, error: null);
    try {
      final response = await _dataSource.getStats(startDate: startDate, endDate: endDate);
      if (response['success'] == true) {
        state = state.copyWith(stats: response['data'] ?? {}, isInitialLoading: false);
      } else {
        state = state.copyWith(isInitialLoading: false, error: response['message']);
      }
    } catch (e) {
      state = state.copyWith(isInitialLoading: false, error: e.toString());
    }
  }

  Future<void> fetchReports({DateTime? startDate, DateTime? endDate}) async {
    state = state.copyWith(isInitialLoading: true, error: null);
    try {
      final response = await _dataSource.getReports(startDate: startDate, endDate: endDate);
      if (response['success'] == true) {
        state = state.copyWith(reports: response['data'] ?? {}, isInitialLoading: false);
      } else {
        state = state.copyWith(isInitialLoading: false, error: response['message']);
      }
    } catch (e) {
      state = state.copyWith(isInitialLoading: false, error: e.toString());
    }
  }

  Future<void> fetchUsers({String? type, bool unassignedOnly = false}) async {
    state = state.copyWith(isInitialLoading: true, error: null);
    try {
      final users = await _dataSource.getUsers(type: type, unassignedOnly: unassignedOnly);
      state = state.copyWith(users: users, isInitialLoading: false);
    } catch (e) {
      state = state.copyWith(isInitialLoading: false, error: e.toString());
    }
  }

  Future<void> fetchTeachers() async {
    // Don't set global loading to avoid UI flicker on other tabs
    try {
      final teachers = await _dataSource.getUsers(type: 'Teacher');
      state = state.copyWith(teachers: teachers);
    } catch (e) {
      // Silently fail or log, as this is secondary data
      debugPrint('Error fetching teachers: $e');
    }
  }

  Future<void> fetchClasses() async {
    state = state.copyWith(isInitialLoading: true, error: null);
    try {
      final classes = await _dataSource.getClasses();
      state = state.copyWith(classes: classes, isInitialLoading: false);
    } catch (e) {
      state = state.copyWith(isInitialLoading: false, error: e.toString());
    }
  }

  Future<void> fetchClassDetails(dynamic classId) async {
    debugPrint('🛑 [ADMIN_PROVIDER] fetchClassDetails START for classId: $classId');
    state = state.copyWith(
      isActionLoading: true,
      error: null,
    );
    try {
      debugPrint('🛑 [ADMIN_PROVIDER] Calling _dataSource.getClassDetails($classId)...');
      final response = await _dataSource.getClassDetails(classId);
      debugPrint('🛑 [ADMIN_PROVIDER] Response received: ${response['success']}');
      
      if (response['success'] == true) {
        final data = response['data'] as Map<String, dynamic>;
        final studentsRaw = data['students'];
        final studentsList = studentsRaw is List ? studentsRaw : [];
        
        debugPrint('🛑 [ADMIN_PROVIDER] Mapping success. Name: ${data['name']}, Students: ${studentsList.length}');
        
        state = state.copyWith(
          selectedClass: data,
          isActionLoading: false,
          error: null,
        );
         debugPrint('🛑 [ADMIN_PROVIDER] state updated with selectedClass');
      } else {
        debugPrint('🛑 [ADMIN_PROVIDER] Backend error: ${response['message']}');
        state = state.copyWith(isActionLoading: false, error: response['message']);
      }
    } catch (e, stack) {
      debugPrint('🛑 [ADMIN_PROVIDER] EXCEPTION: $e');
      debugPrint('🛑 [ADMIN_PROVIDER] Stack: $stack');
      state = state.copyWith(isActionLoading: false, error: e.toString());
    } finally {
        debugPrint('🛑 [ADMIN_PROVIDER] fetchClassDetails COMPLETED');
    }
  }

  Future<Map<String, dynamic>?> createUser(Map<String, dynamic> data) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.createUser(data);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchUsers();
        return response['data'] as Map<String, dynamic>?;
      }
      state = state.copyWith(error: response['message']);
      return null;
    } catch (e) {
      String errorMessage = e.toString();
      if (e is DioException && e.response?.data != null && e.response?.data is Map) {
        errorMessage = e.response?.data['message'] ?? errorMessage;
      }
      state = state.copyWith(isActionLoading: false, error: errorMessage);
      return null;
    }
  }

  Future<bool> updateUser(dynamic userId, Map<String, dynamic> data) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.updateUser(userId, data);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchUsers();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      String errorMessage = e.toString();
      if (e is DioException && e.response?.data != null && e.response?.data is Map) {
        errorMessage = e.response?.data['message'] ?? errorMessage;
      }
      state = state.copyWith(isActionLoading: false, error: errorMessage);
      return false;
    }
  }

  Future<bool> deleteUser(dynamic userId) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.deleteUser(userId);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchUsers();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> createClass(Map<String, dynamic> data) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.createClass(data);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchClasses();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updateClass(dynamic classId, Map<String, dynamic> data) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.updateClass(classId, data);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchClassDetails(classId);
        await fetchClasses();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteClass(dynamic classId) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.deleteClass(classId);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchClasses();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> assignTeacher(dynamic classId, dynamic teacherId) async {
    try {
      final response = await _dataSource.assignTeacher(classId, teacherId);
      if (response['success'] == true) {
        await fetchClassDetails(classId);
        await fetchClasses();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> removeTeacher(dynamic classId, dynamic teacherId) async {
    try {
      final response = await _dataSource.removeTeacher(classId, teacherId);
      if (response['success'] == true) {
        await fetchClassDetails(classId);
        await fetchClasses();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> assignStudent(dynamic classId, dynamic studentId) async {
    try {
      await _dataSource.assignStudent(classId, studentId);
      await fetchClassDetails(classId);
      await fetchClasses();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> removeStudent(dynamic classId, dynamic studentId) async {
    try {
      await _dataSource.removeStudent(classId, studentId);
      await fetchClassDetails(classId);
      await fetchClasses();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> assignSubject(dynamic classId, dynamic subjectId) async {
    try {
      await _dataSource.assignSubject(classId.toString(), subjectId.toString());
      await fetchClassDetails(classId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> removeSubject(dynamic classId, dynamic subjectId) async {
    try {
      await _dataSource.removeSubject(classId.toString(), subjectId.toString());
      await fetchClassDetails(classId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  // Subject Management Methods
  Future<void> fetchSubjects() async {
    state = state.copyWith(isInitialLoading: true, error: null);
    try {
      final subjects = await _dataSource.getSubjects();
      state = state.copyWith(subjects: subjects, isInitialLoading: false);
    } catch (e) {
      state = state.copyWith(isInitialLoading: false, error: e.toString());
    }
  }

  Future<bool> createSubject(Map<String, dynamic> data) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.createSubject(data);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchSubjects();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> updateSubject(dynamic subjectId, Map<String, dynamic> data) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.updateSubject(subjectId, data);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchSubjects();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> deleteSubject(dynamic subjectId) async {
    state = state.copyWith(isActionLoading: true, error: null);
    try {
      final response = await _dataSource.deleteSubject(subjectId);
      state = state.copyWith(isActionLoading: false);
      if (response['success'] == true) {
        await fetchSubjects();
        return true;
      }
      state = state.copyWith(error: response['message']);
      return false;
    } catch (e) {
      state = state.copyWith(isActionLoading: false, error: e.toString());
      return false;
    }
  }
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  return AdminNotifier(ref.watch(adminDataSourceProvider));
});
