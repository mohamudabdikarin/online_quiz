import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  // Login
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await ApiService.post(
        '/api/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      // Save token if login successful
      if (response['token'] != null) {
        await _saveToken(response['token']);
        ApiService.setToken(response['token']);
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  // Register
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String role, // 'student', 'teacher', or 'admin'
  }) async {
    try {
      final response = await ApiService.post(
        '/api/auth/register',
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role,
        },
      );

      // Save token if registration successful
      if (response['token'] != null) {
        await _saveToken(response['token']);
        ApiService.setToken(response['token']);
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  // Logout
  static Future<void> logout() async {
    try {
      await ApiService.post('/api/auth/logout');
    } catch (e) {
      // Continue with local logout even if API call fails
    } finally {
      await _clearToken();
      ApiService.clearToken();
    }
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Get saved token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Initialize token on app start
  static Future<void> initializeToken() async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      ApiService.setToken(token);
    }
  }

  // Save token
  static Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  // Clear token
  static Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  // Save user data
  static Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, userData.toString());
  }

  // Get user data
  static Future<String?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userKey);
  }
}
