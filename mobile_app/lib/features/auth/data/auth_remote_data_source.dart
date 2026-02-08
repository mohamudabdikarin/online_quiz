import '../../../core/network/api_service.dart';

class AuthRemoteDataSource {
  final ApiService _apiService;

  AuthRemoteDataSource(this._apiService);

  Future<dynamic> login(String email, String password) async {
    try {
      final response = await _apiService.post('/teachers/login', data: {
        'email': email,
        'password': password,
      });
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> register(String name, String email, String password, {String role = 'student'}) async {
    try {
      final response = await _apiService.post('/teachers/register', data: {
        'name': name,
        'email': email,
        'password': password,
        'role': role,
      });
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _apiService.get('/auth/me');
    return response.data;
  }

  Future<Map<String, dynamic>> logout() async {
    final response = await _apiService.post('/auth/logout');
    return response.data;
  }

  Future<dynamic> forgotPassword(String email) async {
    try {
      final response = await _apiService.post('/auth/forgot-password', data: {
        'email': email,
      });
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> verifyOtp(String email, String otp) async {
    try {
      final response = await _apiService.post('/auth/verify-otp', data: {
        'email': email,
        'otp': otp,
      });
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> resetPassword(String email, String otp, String newPassword) async {
    try {
      final response = await _apiService.post('/auth/reset-password', data: {
        'email': email,
        'otp': otp,
        'newPassword': newPassword,
      });
      return response.data;
    } catch (e) {
      rethrow;
    }
  }
}
