import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/auth_remote_data_source.dart';
import '../../../core/network/api_service.dart';
import '../domain/user.dart';

// State model for Auth
class AuthState {
  final User? user;
  final bool isLoading;
  final String? error;

  AuthState({this.user, this.isLoading = false, this.error});

  AuthState copyWith({User? user, bool? isLoading, String? error}) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Provider for AuthRemoteDataSource
final authDataSourceProvider = Provider((ref) => AuthRemoteDataSource(ApiService()));

// Notifier for AuthState
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRemoteDataSource _dataSource;
  
  AuthNotifier(this._dataSource) : super(AuthState()) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    state = state.copyWith(isLoading: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token != null) {
        final response = await _dataSource.getMe();
        if (!mounted) return;
        if (response['success'] == true) {
          final user = User.fromJson(response['data']['user']);
          state = state.copyWith(user: user, isLoading: false);
        } else {
          await prefs.remove('auth_token');
          if (!mounted) return;
          state = state.copyWith(user: null, isLoading: false);
        }
      } else {
        if (!mounted) return;
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  String _handleError(dynamic e) {
    if (e is DioException) {
      if (e.response != null && e.response!.data != null) {
        final data = e.response!.data;
        if (data is Map) {
          final error = data['message'] ?? data['error'] ?? 'An error occurred';
          if (data.containsKey('debug')) {
            return '$error (Debug: ${data['debug']})';
          }
          return error;
        }
        return 'Server Error: ${e.response!.statusCode}';
      }
      return e.message ?? 'Connection error';
    }
    return e.toString();
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.login(email, password);
      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'];
        if (data != null && data['user'] != null) {
          final user = User.fromJson(data['user']);
          final token = data['token'];
          
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token);
          
          if (!mounted) return;
          state = state.copyWith(user: user, isLoading: false);
        } else {
          if (!mounted) return;
          state = state.copyWith(isLoading: false, error: 'Invalid response from server');
        }
      } else {
        final message = (response is Map) ? (response['message'] ?? response['error']) : null;
        if (!mounted) return;
        state = state.copyWith(
          isLoading: false, 
          error: message ?? 'Login failed'
        );
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  Future<void> register(String name, String email, String password, {String role = 'student'}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.register(name, email, password, role: role);
      if (response['success'] == true) {
        final data = response['data'];
        final user = User.fromJson(data['user']);
        final token = data['token'];
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);
        
        if (!mounted) return;
        state = state.copyWith(user: user, isLoading: false);
      } else {
        if (!mounted) return;
        state = state.copyWith(
          isLoading: false, 
          error: response['message'] ?? response['error'] ?? 'Registration failed'
        );
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _handleError(e));
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    state = AuthState();
  }

  Future<bool> forgotPassword(String email) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.forgotPassword(email);
      state = state.copyWith(isLoading: false);
      if (response['success'] == true) {
        return true;
      } else {
        state = state.copyWith(error: response['message']);
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }

  Future<bool> verifyOtp(String email, String otp) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.verifyOtp(email, otp);
      state = state.copyWith(isLoading: false);
      if (response['success'] == true) {
        return true;
      } else {
        state = state.copyWith(error: response['message']);
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }

  Future<bool> resetPassword(String email, String otp, String newPassword) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _dataSource.resetPassword(email, otp, newPassword);
      state = state.copyWith(isLoading: false);
      if (response['success'] == true) {
        return true;
      } else {
        state = state.copyWith(error: response['message']);
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _handleError(e));
      return false;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authDataSourceProvider));
});
