enum Environment {
  development,
  production,
}

class EnvironmentConfig {
  // Change this to switch between environments
  static const Environment current = Environment.production;
  
  static String get apiBaseUrl {
    switch (current) {
      case Environment.development:
        return 'http://localhost:5000';
      case Environment.production:
        return 'https://quiz-app-backend-4vph.onrender.com';
    }
  }
  
  static String get apiUrl => '$apiBaseUrl/api';
  
  static bool get isProduction => current == Environment.production;
  static bool get isDevelopment => current == Environment.development;
}
