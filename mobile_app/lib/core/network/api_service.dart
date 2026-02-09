import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ApiService {
  final Dio _dio = Dio();
  
  // Production backend URL
  static String get baseUrl {
    if (kIsWeb) {
      return 'https://quiz-app-backend-4vph.onrender.com/api';
    } else {
      // Mobile apps (Android/iOS) - use production URL
      return 'https://quiz-app-backend-4vph.onrender.com/api';
    }
  }

  ApiService() {
    _dio.options.baseUrl = baseUrl;
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
          options.headers['X-Auth-Token'] = token;
          // Fallback: Add as a query parameter for environments that strip headers
          options.queryParameters['auth_token'] = token;
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) {
        // Handle global errors here
        return handler.next(e);
      },
    ));
  }

  /// Ensures data from JS-land (Flutter Web) is converted to native Dart Types (Map/List).
  dynamic _ensureDartType(dynamic data) {
    if (data == null) return null;
    try {
      // Round-trip through JSON to force native Dart types (Map<String, dynamic> / List<dynamic>)
      return json.decode(json.encode(data));
    } catch (e) {
      if (kDebugMode) print('Error in _ensureDartType: $e');
      return data;
    }
  }

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) async {
    final response = await _dio.get(path, queryParameters: queryParameters);
    response.data = _ensureDartType(response.data);
    return response;
  }

  Future<Response> post(String path, {dynamic data}) async {
    final response = await _dio.post(path, data: data);
    response.data = _ensureDartType(response.data);
    return response;
  }

  Future<Response> put(String path, {dynamic data}) async {
    final response = await _dio.put(path, data: data);
    response.data = _ensureDartType(response.data);
    return response;
  }

  Future<Response> delete(String path) async {
    final response = await _dio.delete(path);
    response.data = _ensureDartType(response.data);
    return response;
  }
}
