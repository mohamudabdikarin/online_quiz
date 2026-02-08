import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/teacher_remote_data_source.dart';
import '../../../core/network/api_service.dart';
import '../domain/quiz.dart';
import '../domain/class_model.dart';
import '../../admin/data/report_export_service.dart';

class TeacherState {
  final bool isLoading;
  final String? error;
  final List<Quiz> quizzes;
  final List<ClassModel> classes;
  final Map<String, dynamic>? stats;

  final Map<String, dynamic>? selectedClass;

  TeacherState({
    this.isLoading = false,
    this.error,
    this.quizzes = const [],
    this.classes = const [],
    this.stats,
    this.selectedClass,
  });

  TeacherState copyWith({
    bool? isLoading,
    String? error,
    List<Quiz>? quizzes,
    List<ClassModel>? classes,
    Map<String, dynamic>? stats,
    Map<String, dynamic>? selectedClass,
  }) {
    return TeacherState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      quizzes: quizzes ?? this.quizzes,
      classes: classes ?? this.classes,
      stats: stats ?? this.stats,
      selectedClass: selectedClass ?? this.selectedClass,
    );
  }
}

final teacherDataSourceProvider = Provider((ref) => TeacherRemoteDataSource(ApiService()));

final teacherTabIndexProvider = StateProvider<int>((ref) => 0);

class TeacherNotifier extends StateNotifier<TeacherState> {
  final TeacherRemoteDataSource _dataSource;

  TeacherNotifier(this._dataSource) : super(TeacherState());

  String _handleError(dynamic e) {
    if (e is DioException) {
      final responseData = e.response?.data;
      if (responseData != null) {
        final Map<String, dynamic> data = responseData is Map 
            ? Map<String, dynamic>.from(responseData) 
            : {};
        final error = data['message'] ?? data['error'] ?? 'An error occurred';
        if (data['debug'] != null) {
          return '$error (Debug: ${data['debug']})';
        }
        return error.toString();
      }
      return e.message ?? 'Connection error';
    }
    return e.toString();
  }

  Future<void> fetchDashboard() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dynamic response = await _dataSource.getDashboard();
      if (!mounted) return;
      final Map<String, dynamic> data = response is Map ? Map<String, dynamic>.from(response) : {};
      final stats = data['stats'] as Map<String, dynamic>?;
      
      state = state.copyWith(stats: stats, isLoading: false);
      
      // Also fetch these to ensure the whole state is fresh
      await fetchQuizzes();
      await fetchClasses();
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  Future<dynamic> createQuiz({
    required String title,
    required String description,
    required int duration,
    List<Map<String, dynamic>>? questions,
    List<String>? classIds,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dynamic response = await _dataSource.createQuiz({
        'title': title,
        'description': description,
        'duration_minutes': duration,
        'questions': questions,
        'assigned_classes': classIds,
      });
      
      if (response['success'] == true) {
        final quizId = response['data'] != null ? response['data']['id'] : null;
        await fetchQuizzes();
        if (!mounted) return quizId;
        state = state.copyWith(isLoading: false);
        return quizId;
      } else {
        if (!mounted) return;
        state = state.copyWith(
          isLoading: false, 
          error: response['message']?.toString() ?? 'Failed to create quiz'
        );
        return null;
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return null;
    }
  }

  Future<bool> updateQuiz({
    required dynamic quizId,
    required String title,
    required String description,
    required int duration,
    List<Map<String, dynamic>>? questions,
    List<String>? classIds,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.updateQuiz(quizId, {
        'title': title,
        'description': description,
        'duration_minutes': duration,
        'questions': questions,
        'assigned_classes': classIds,
      });
      if (response['success'] == true) {
        await fetchQuizzes();
        if (!mounted) return true;
        state = state.copyWith(isLoading: false);
        return true;
      }
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, error: response['message']);
      return false;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }

  Future<bool> deleteQuiz(dynamic quizId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.deleteQuiz(quizId);
      if (response['success'] == true) {
        await fetchQuizzes();
        if (!mounted) return true;
        state = state.copyWith(isLoading: false);
        return true;
      }
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, error: response['message']);
      return false;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }

  Future<void> fetchQuizzes() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dynamic data = await _dataSource.getQuizzes();
      if (!mounted) return;
      final quizzes = (data as List?)?.map((q) => Quiz.fromJson(Map<String, dynamic>.from(q))).toList() ?? [];
      state = state.copyWith(quizzes: quizzes, isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  Future<void> toggleQuizStatus(dynamic quizId, String currentStatus) async {
    final newStatus = currentStatus == 'active' ? 'inactive' : 'active';
    await setQuizStatus(quizId, newStatus);
  }

  Future<bool> setQuizStatus(dynamic quizId, String newStatus) async {
    try {
      final response = await _dataSource.setQuizStatus(quizId, newStatus);
      await fetchQuizzes();
      return response != null && response['success'] == true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<List<dynamic>> fetchQuizzesByClass(dynamic classId) async {
    try {
      return await _dataSource.getQuizzesByClass(classId);
    } catch (e) {
      if (!mounted) return [];
      state = state.copyWith(error: _handleError(e));
      return [];
    }
  }

  Future<List<dynamic>> fetchClassQuizResults(dynamic classId, dynamic quizId) async {
    try {
      return await _dataSource.getClassQuizResults(classId, quizId);
    } catch (e) {
      if (!mounted) return [];
      state = state.copyWith(error: _handleError(e));
      return [];
    }
  }

  Future<Map<String, dynamic>?> fetchStudentResultDetails(dynamic resultId) async {
    try {
      final dynamic response = await _dataSource.getStudentResultDetails(resultId);
      if (response != null && response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return null;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(error: _handleError(e));
      return null;
    }
  }

  Future<List<dynamic>> fetchResults(dynamic quizId) async {
    try {
      return await _dataSource.getQuizResults(quizId);
    } catch (e) {
      if (!mounted) return [];
      state = state.copyWith(error: e.toString());
      return [];
    }
  }

  Future<void> controlAttempt(dynamic resultId, String action) async {
    try {
      await _dataSource.controlAttempt(resultId, action);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(error: e.toString());
    }
  }

  Future<Map<String, dynamic>?> fetchLiveProgress(dynamic quizId) async {
    try {
      final dynamic response = await _dataSource.getLiveProgress(quizId);
      if (response != null && response['success'] == true) {
        return Map<String, dynamic>.from(response['data']);
      }
      return null;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  Future<void> adjustTime(dynamic quizId, int minutes) async {
    try {
      await _dataSource.adjustTime(quizId, minutes);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(error: e.toString());
    }
  }

  Future<bool> addQuestion(dynamic quizId, Map<String, dynamic> questionData) async {
    try {
      final response = await _dataSource.addQuestion(quizId, questionData);
      return response['success'] == true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(error: _handleError(e));
      return false;
    }
  }

  Future<List<dynamic>> fetchQuestions(dynamic quizId) async {
    try {
      return await _dataSource.getQuestions(quizId);
    } catch (e) {
      if (!mounted) return [];
      state = state.copyWith(error: _handleError(e));
      return [];
    }
  }

  Future<bool> updateQuestion(dynamic questionId, Map<String, dynamic> data) async {
    try {
      final response = await _dataSource.updateQuestion(questionId, data);
      return response['success'] == true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(error: _handleError(e));
      return false;
    }
  }

  Future<bool> deleteQuestion(dynamic questionId) async {
    try {
      final response = await _dataSource.deleteQuestion(questionId);
      return response['success'] == true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(error: _handleError(e));
      return false;
    }
  }

  Future<List<ClassModel>> fetchClasses() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dynamic data = await _dataSource.getClasses();
      if (!mounted) return [];
      final classes = (data as List?)?.map((c) => ClassModel.fromJson(Map<String, dynamic>.from(c))).toList() ?? [];
      state = state.copyWith(classes: classes, isLoading: false);
      return classes;
    } catch (e) {
      if (!mounted) return [];
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return [];
    }
  }

  Future<dynamic> createClass(String name, String section, String academicYear) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.createClass({
        'name': name,
        'section': section,
        'academic_year': academicYear,
      });
      if (response['success'] == true) {
        await fetchClasses();
        return response['data']['class_id'];
      }
      state = state.copyWith(isLoading: false, error: response['message'] ?? 'Failed to create class');
      return null;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return null;
    }
  }

  Future<bool> uploadRoster(dynamic classId, List<List<dynamic>> csvData) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Map CSV to expected format: [['student_id', 'Student Name'], ...]
      final students = csvData
          .skip(1) // Skip header
          .where((row) => row.length >= 2) // Ensure at least ID and Name
          .map((row) => {
                'student_id': row[0].toString().trim(),
                'name': row[1].toString().trim(),
              })
          .toList();

      final response = await _dataSource.uploadStudents(classId, {'students': students});
      if (!mounted) return response['success'] == true;
      state = state.copyWith(isLoading: false);
      return response['success'] == true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }

  Future<void> fetchClassDetails(dynamic classId) async {
    state = state.copyWith(isLoading: true, error: null, selectedClass: null);
    try {
      final dynamic data = await _dataSource.getTeacherClassDetails(classId);
      if (!mounted) return;
      if (data != null) {
        state = state.copyWith(isLoading: false, selectedClass: Map<String, dynamic>.from(data));
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  void clearSelectedClass() {
    state = state.copyWith(selectedClass: null);
  }

  Future<bool> submitGrades(dynamic resultId, Map<String, dynamic> grades) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.gradeResult(resultId, grades);
      if (response['success'] == true) {
        await fetchQuizzes(); // Refresh counts in hub
        state = state.copyWith(isLoading: false);
        return true;
      }
      state = state.copyWith(isLoading: false, error: response['message'] ?? 'Failed to submit grades');
      return false;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }

  Future<void> exportGradebook(dynamic classId, String className) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final dynamic data = await _dataSource.getClassGradebook(classId);
      if (data != null && data['rows'] != null) {
        final List<dynamic> columns = data['columns'] as List;
        final List<dynamic> rowsData = data['rows'] as List;

        List<List<dynamic>> csvRows = [columns];
        for (var row in rowsData) {
          final Map<String, dynamic> rowMap = Map<String, dynamic>.from(row);
          List<dynamic> csvRow = [];
          for (var col in columns) {
            String key = col.toString();
            if (key == 'Student ID') {
              key = 'student_id';
            } else if (key == 'Name') {
              key = 'name';
            } else if (key == 'Average Score') {
              key = 'average_score';
            }
            
            var value = rowMap[key] ?? '-';
            // Use invisible zero-width space to force Excel to treat scores as text
            if (value is String && value.contains('/')) {
              value = '\u200B$value';
            }
            
            csvRow.add(value);
          }
          csvRows.add(csvRow);
        }

        await ReportExportService.exportToCsv(
          fileName: '${className.replaceAll(' ', '_')}_Gradebook',
          rows: csvRows,
        );
      }
      state = state.copyWith(isLoading: false);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }
}

final teacherProvider = StateNotifierProvider<TeacherNotifier, TeacherState>((ref) {
  return TeacherNotifier(ref.watch(teacherDataSourceProvider));
});
