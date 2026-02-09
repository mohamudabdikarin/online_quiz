class ApiConfig {
  // IMPORTANT: Replace this with your deployed backend URL after deployment
  // For local testing: 'http://localhost:5000' or 'http://10.0.2.2:5000' (Android emulator)
  // For production: 'https://your-app-name.onrender.com' or your deployed URL
  static const String baseUrl = 'http://localhost:5000';
  
  // API base path
  static const String apiUrl = '$baseUrl/api';
  
  // Auth endpoints
  static const String authBase = '$apiUrl/auth';
  static const String loginUrl = '$authBase/login';
  static const String registerUrl = '$authBase/register';
  static const String logoutUrl = '$authBase/logout';
  
  // Student endpoints
  static const String studentBase = '$apiUrl/student';
  static const String studentProfileUrl = '$studentBase/profile';
  static const String studentQuizzesUrl = '$studentBase/quizzes';
  
  // Teacher endpoints
  static const String teacherBase = '$apiUrl/teachers';
  static const String teacherProfileUrl = '$teacherBase/profile';
  static const String teacherQuizzesUrl = '$teacherBase/quizzes';
  
  // Admin endpoints
  static const String adminBase = '$apiUrl/admin';
  static const String adminUsersUrl = '$adminBase/users';
  static const String adminStatsUrl = '$adminBase/stats';
  
  // Request timeout
  static const Duration timeout = Duration(seconds: 30);
  
  // Headers
  static Map<String, String> getHeaders({String? token}) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    
    return headers;
  }
}
