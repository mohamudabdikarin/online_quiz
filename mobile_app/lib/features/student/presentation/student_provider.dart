import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/student_remote_data_source.dart';
import '../../../core/network/api_service.dart';

class StudentState {
  final bool isLoading;
  final String? error;
  final Map<String, dynamic>? currentQuiz;
  final List<dynamic>? questions;
  final dynamic resultId;
  final Map<dynamic, dynamic> answers;
  final bool isPaused;
  final bool isBlocked;
  final Duration? remainingTime;
  final int? serverOffset; // in milliseconds
  final Map<String, dynamic>? finalResult;

  StudentState({
    this.isLoading = false,
    this.error,
    this.currentQuiz,
    this.questions,
    this.resultId,
    this.answers = const {},
    this.isPaused = false,
    this.isBlocked = false,
    this.remainingTime,
    this.serverOffset,
    this.finalResult,
  });

  StudentState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? currentQuiz,
    List<dynamic>? questions,
    dynamic resultId,
    Map<dynamic, dynamic>? answers,
    bool? isPaused,
    bool? isBlocked,
    Duration? remainingTime,
    int? serverOffset,
    Map<String, dynamic>? finalResult,
  }) {
    return StudentState(
      isLoading: isLoading ?? this.isLoading,
      error: error, // Don't preserve error by default
      currentQuiz: currentQuiz ?? this.currentQuiz,
      questions: questions ?? this.questions,
      resultId: resultId ?? this.resultId,
      answers: answers ?? this.answers,
      isPaused: isPaused ?? this.isPaused,
      isBlocked: isBlocked ?? this.isBlocked,
      remainingTime: remainingTime ?? this.remainingTime,
      serverOffset: serverOffset ?? this.serverOffset,
      finalResult: finalResult ?? this.finalResult,
    );
  }
}

final studentDataSourceProvider = Provider((ref) => StudentRemoteDataSource(ApiService()));

class StudentNotifier extends StateNotifier<StudentState> {
  final StudentRemoteDataSource _dataSource;

  StudentNotifier(this._dataSource) : super(StudentState());

  String _handleError(dynamic e) {
    if (e is DioException) {
      if (e.response != null && e.response!.data is Map) {
        final data = e.response!.data as Map;
        return data['message'] ?? data['error'] ?? 'An error occurred';
      }
      return e.message ?? 'Connection error';
    }
    return e.toString();
  }

  Future<void> enterExam(String roomCode, String studentId) async {
    // Clear previous quiz data before starting a new entry
    state = StudentState(isLoading: true);
    try {
      final response = await _dataSource.enterExam(roomCode, studentId);
      if (response['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          currentQuiz: response['data'],
          resultId: response['data']['result_id'],
        );
        _startPolling();
      } else {
        state = state.copyWith(isLoading: false, error: response['message'] ?? 'Failed to enter exam');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  Future<void> startExam() async {
    if (state.currentQuiz == null) return;
    
    final quizData = state.currentQuiz!;
    final quizId = quizData['quiz_id'];
    final studentDbId = quizData['student_db_id'];
    
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.startExam(quizId, studentDbId);
      if (response['success'] == true) {
        final resultId = response['data']['result_id'];
        final questions = await _dataSource.getQuestions(quizId);
        
        if (questions.isEmpty) {
          state = state.copyWith(
            isLoading: false, 
            error: 'This quiz has no questions yet. Please wait for the instructor to add them.'
          );
          return;
        }

        // Initial timer calculation
        int serverOffset = 0;
        Duration? remaining;
        
        final sStart = response['data']?['start_time'] ?? quizData['start_time'];
        final sServer = response['data']?['server_time'] ?? quizData['server_time'];

        if (sStart != null && sServer != null) {
          final startTime = DateTime.tryParse(sStart.toString());
          final serverTime = DateTime.tryParse(sServer.toString());
          
          if (startTime != null && serverTime != null) {
            serverOffset = serverTime.difference(DateTime.now()).inMilliseconds;
            final totalDuration = Duration(minutes: int.tryParse(quizData['time_limit']?.toString() ?? '30') ?? 30);
            final targetEndTime = startTime.add(totalDuration).subtract(Duration(milliseconds: serverOffset));
            remaining = targetEndTime.difference(DateTime.now());
          }
        }

        state = state.copyWith(
          isLoading: false,
          questions: questions,
          remainingTime: remaining,
          serverOffset: serverOffset,
        );

        // Update status to in_progress locally since we were in waiting room
        await _dataSource.updateResultStatus(resultId, 'in_progress');
        
        // Polling is already running from enterExam
      } else {
        state = state.copyWith(isLoading: false, error: response['message'] ?? 'Failed to start exam');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  void _startPolling() {
    // Implementing a simple periodic sync
    Future.doWhile(() async {
      if (state.resultId == null || state.isBlocked) return false;
      
      await Future.delayed(const Duration(seconds: 5));
      await _syncWithServer();
      return true;
    });
    
    // Timer ticker
    Future.doWhile(() async {
      if (state.resultId == null) return false; // Definitively stop if resultId is cleared

      if (state.isBlocked || state.isPaused) {
        await Future.delayed(const Duration(seconds: 1));
        return true;
      }

      await Future.delayed(const Duration(seconds: 1));
      if (state.remainingTime != null) {
        final newRemaining = state.remainingTime! - const Duration(seconds: 1);
        // Clamp to zero to prevent negative display
        final clampedRemaining = newRemaining.isNegative ? Duration.zero : newRemaining;
        state = state.copyWith(remainingTime: clampedRemaining);
        
        if (clampedRemaining.inSeconds <= 0) {
          finishExam(isTimeout: true);
          return false;
        }
      }
      return true;
    });
  }

  Future<void> _syncWithServer() async {
    if (state.resultId == null) return;
    
    try {
      // 1. Check Attempt Status
      final attemptStatus = await _dataSource.getAttemptStatus(state.resultId!);
      if (attemptStatus['success'] == true) {
        final data = attemptStatus['data'];
        state = state.copyWith(
          isPaused: data['is_paused'] == true || data['is_paused'] == 1,
          isBlocked: data['is_blocked'] == true || data['is_blocked'] == 1,
        );
        
        if (state.isBlocked) {
          // Additional logic for blocked (e.g., clear session)
          return;
        }
      }

      // 2. Check Quiz Status for timer changes
      if (state.currentQuiz != null) {
        final quizStatus = await _dataSource.getQuizStatus(state.currentQuiz!['quiz_id']);
        if (quizStatus['success'] == true) {
          final sQ = quizStatus['data'];
          if (sQ['status'] == 'finished') {
            finishExam(isTimeout: true);
            return;
          }

          if (sQ['status'] == 'started' && state.questions == null && !state.isLoading) {
             // Auto-start when instructor starts
             startExam();
             return;
          }

          if (sQ['start_time'] != null) {
             final tDur = Duration(minutes: int.tryParse(sQ['duration_minutes']?.toString() ?? '30') ?? 30);
             final sT = DateTime.tryParse(sQ['start_time'].toString());
             final sTC = DateTime.tryParse(sQ['server_time'].toString());
             
             if (sT != null && sTC != null) {
               final off = sTC.difference(DateTime.now()).inMilliseconds;
               final targetEndTime = sT.add(tDur).subtract(Duration(milliseconds: off));
               final rem = targetEndTime.difference(DateTime.now());
               
               state = state.copyWith(
                 remainingTime: rem,
                 serverOffset: off,
               );
             }
          }
        }
      }
    } catch (e) {
      // Periodic sync failure can be silent
    }
  }

  Future<void> saveAnswer(dynamic questionId, dynamic answer, int timeTaken) async {
    if (state.resultId == null) return;
    
    final newAnswers = Map<dynamic, dynamic>.from(state.answers);
    newAnswers[questionId] = answer;
    state = state.copyWith(answers: newAnswers);

    try {
      await _dataSource.submitAnswer(
        resultId: state.resultId!,
        questionId: questionId,
        answer: answer,
        timeTaken: timeTaken,
      );
    } catch (e) {
      // Ignore background save errors
    }
  }

  Future<void> fetchResult() async {
    if (state.resultId == null) return;
    state = state.copyWith(isLoading: true);
    try {
      final response = await _dataSource.getResult(state.resultId!);
      if (response['success'] == true) {
        state = state.copyWith(isLoading: false, finalResult: response['data']);
      } else {
        state = state.copyWith(isLoading: false, error: response['message']);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  Future<void> finishExam({bool isTimeout = false}) async {
    final resultId = state.resultId;
    if (resultId == null) return;
    
    state = state.copyWith(isLoading: true);
    try {
      await _dataSource.finishExam(resultId, isTimeout: isTimeout);
      final response = await _dataSource.getResult(resultId);
      
      if (response['success'] == true) {
        // CRITICAL: Wipe the entire session state, only keeping the finalResult
        state = StudentState(finalResult: response['data']);
      } else {
        state = state.copyWith(isLoading: false, error: response['message']);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void reset() {
    state = StudentState();
  }
}

final studentProvider = StateNotifierProvider<StudentNotifier, StudentState>((ref) {
  return StudentNotifier(ref.watch(studentDataSourceProvider));
});
