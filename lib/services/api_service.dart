import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user_model.dart';

class ApiService {
  static const String baseUrl = 'https://api.example.com/v1';
  static const Duration timeout = Duration(seconds: 30);

  final http.Client _httpClient;
  String? _authToken;

  ApiService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  /// Set authentication token for API requests
  void setAuthToken(String token) {
    _authToken = token;
  }

  /// Clear authentication token
  void clearAuthToken() {
    _authToken = null;
  }

  /// Get common headers with authentication
  Map<String, String> _getHeaders() {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  /// Generic GET request
  Future<T> get<T>({
    required String endpoint,
    required T Function(dynamic json) fromJson,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .get(uri, headers: _getHeaders())
          .timeout(timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return fromJson(decoded);
      } else if (response.statusCode == 401) {
        throw Exception('Unauthorized - Please login again');
      } else {
        throw Exception(
          'Failed to fetch data: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('API Error: $e');
    }
  }

  /// Generic POST request
  Future<T> post<T>({
    required String endpoint,
    required dynamic data,
    required T Function(dynamic json) fromJson,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .post(
            uri,
            headers: _getHeaders(),
            body: jsonEncode(data),
          )
          .timeout(timeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        return fromJson(decoded);
      } else if (response.statusCode == 401) {
        throw Exception('Unauthorized - Please login again');
      } else {
        throw Exception(
          'Failed to post data: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('API Error: $e');
    }
  }

  /// Generic PUT request
  Future<T> put<T>({
    required String endpoint,
    required dynamic data,
    required T Function(dynamic json) fromJson,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .put(
            uri,
            headers: _getHeaders(),
            body: jsonEncode(data),
          )
          .timeout(timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return fromJson(decoded);
      } else if (response.statusCode == 401) {
        throw Exception('Unauthorized - Please login again');
      } else {
        throw Exception(
          'Failed to update data: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('API Error: $e');
    }
  }

  /// Generic DELETE request
  Future<void> delete({required String endpoint}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .delete(uri, headers: _getHeaders())
          .timeout(timeout);

      if (response.statusCode != 200 && response.statusCode != 204) {
        if (response.statusCode == 401) {
          throw Exception('Unauthorized - Please login again');
        } else {
          throw Exception(
            'Failed to delete: ${response.statusCode}',
          );
        }
      }
    } catch (e) {
      throw Exception('API Error: $e');
    }
  }

  /// Get user profile
  Future<User> getUserProfile(String userId) {
    return get(
      endpoint: '/users/$userId',
      fromJson: (json) => User.fromJson(json),
    );
  }

  /// Update user profile
  Future<User> updateUserProfile(String userId, Map<String, dynamic> data) {
    return put(
      endpoint: '/users/$userId',
      data: data,
      fromJson: (json) => User.fromJson(json),
    );
  }

  /// Authenticate user
  Future<Map<String, dynamic>> authenticate(
    String email,
    String password,
  ) {
    return post(
      endpoint: '/auth/login',
      data: {'email': email, 'password': password},
      fromJson: (json) => json,
    );
  }

  /// Refresh authentication token
  Future<String> refreshToken(String refreshToken) async {
    final response = await post(
      endpoint: '/auth/refresh',
      data: {'refreshToken': refreshToken},
      fromJson: (json) => json['accessToken'] ?? '',
    );
    setAuthToken(response);
    return response;
  }

  /// Get list of users
  Future<List<User>> getUsers({int page = 1, int limit = 20}) {
    return get(
      endpoint: '/users?page=$page&limit=$limit',
      fromJson: (json) {
        final list = json['users'] as List;
        return list.map((item) => User.fromJson(item)).toList();
      },
    );
  }
}
