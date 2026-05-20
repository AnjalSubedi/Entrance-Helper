import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_model.dart';
import '../../../core/constants/app_constants.dart';

class AuthRepository {
  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  
  // Set local machine IP for Android emulator fallback, or localhost
  final String _baseUrl = 'http://10.0.2.2:5000'; // Default Android emulator local address

  AuthRepository() {
    _dio.options.baseUrl = _baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);

    // Auto-attach Bearer Token Interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: AppConstants.secureAccessTokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          // Auto-refresh token on 401 Unauthorized
          if (error.response?.statusCode == 401 && 
              error.requestOptions.path != '/auth/login' && 
              error.requestOptions.path != '/auth/refresh') {
            
            final success = await _attemptTokenRefresh();
            if (success) {
              // Retry original request with new token
              final retryOptions = error.requestOptions;
              final newToken = await _storage.read(key: AppConstants.secureAccessTokenKey);
              retryOptions.headers['Authorization'] = 'Bearer $newToken';
              
              try {
                final response = await _dio.fetch(retryOptions);
                return handler.resolve(response);
              } catch (e) {
                return handler.next(error);
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<bool> _attemptTokenRefresh() async {
    try {
      final refreshToken = await _storage.read(key: AppConstants.secureRefreshTokenKey);
      if (refreshToken == null) return false;

      // Call refresh endpoint directly using a clean Dio instance to avoid circular interceptor issues
      final cleanDio = Dio(BaseOptions(baseUrl: _baseUrl));
      final response = await cleanDio.post('/auth/refresh', data: {
        'refreshToken': refreshToken,
      });

      if (response.statusCode == 200) {
        final newAccessToken = response.data['accessToken'];
        final newRefreshToken = response.data['refreshToken'];

        await _storage.write(key: AppConstants.secureAccessTokenKey, value: newAccessToken);
        await _storage.write(key: AppConstants.secureRefreshTokenKey, value: newRefreshToken);
        return true;
      }
    } catch (e) {
      await logout();
    }
    return false;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final accessToken = response.data['accessToken'];
      final refreshToken = response.data['refreshToken'];
      final userData = response.data['user'];

      await _storage.write(key: AppConstants.secureAccessTokenKey, value: accessToken);
      await _storage.write(key: AppConstants.secureRefreshTokenKey, value: refreshToken);

      return {
        'success': true,
        'user': UserModel.fromJson(userData),
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'Login failed. Please check credentials.',
      };
    }
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    required String targetExam,
  }) async {
    try {
      final response = await _dio.post('/auth/register', data: {
        'name': name,
        'email': email,
        'password': password,
        'confirmPassword': confirmPassword,
        'targetExam': targetExam,
      });

      return {
        'success': true,
        'message': response.data['message'] ?? 'Registration details submitted successfully.',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'Registration failed.',
      };
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String code,
    required String purpose,
  }) async {
    try {
      final response = await _dio.post('/auth/verify-otp', data: {
        'email': email,
        'code': code,
        'purpose': purpose,
      });

      if (purpose == 'REGISTER') {
        final accessToken = response.data['accessToken'];
        final refreshToken = response.data['refreshToken'];
        final userData = response.data['user'];

        await _storage.write(key: AppConstants.secureAccessTokenKey, value: accessToken);
        await _storage.write(key: AppConstants.secureRefreshTokenKey, value: refreshToken);

        return {
          'success': true,
          'user': UserModel.fromJson(userData),
        };
      } else {
        // RESET_PASSWORD purpose returns resetToken
        final resetToken = response.data['resetToken'];
        return {
          'success': true,
          'resetToken': resetToken,
        };
      }
    } on DioException catch (e) {
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'OTP verification failed.',
      };
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final response = await _dio.post('/auth/forgot-password', data: {
        'email': email,
      });

      return {
        'success': true,
        'message': response.data['message'] ?? 'Reset OTP code triggered.',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'Failed to process forgot password request.',
      };
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await _dio.post('/auth/reset-password', data: {
        'resetToken': resetToken,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      });

      return {
        'success': true,
        'message': response.data['message'] ?? 'Password reset completed.',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'Failed to reset password.',
      };
    }
  }

  Future<Map<String, dynamic>> resendOtp({
    required String email,
    required String purpose,
  }) async {
    try {
      final response = await _dio.post('/auth/resend-otp', data: {
        'email': email,
        'purpose': purpose,
      });

      return {
        'success': true,
        'message': response.data['message'] ?? 'Verification code resent successfully.',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': e.response?.data['message'] ?? 'Failed to resend code.',
      };
    }
  }

  Future<UserModel?> getCachedUser() async {
    final token = await _storage.read(key: AppConstants.secureAccessTokenKey);
    if (token == null) return null;

    try {
      // Decode JWT token locally to retrieve sub/email (simplified example check)
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final Map<String, dynamic> claims = jsonDecode(payload);

      // Verify token is not expired
      final exp = claims['exp'] as int;
      if (DateTime.fromMillisecondsSinceEpoch(exp * 1000).isBefore(DateTime.now())) {
        // Token expired, attempt refresh
        final success = await _attemptTokenRefresh();
        if (!success) return null;
      }

      // Load active user profile from API
      final response = await _dio.get('/auth/me'); // Simple placeholder route check
      if (response.statusCode == 200) {
        return UserModel.fromJson(response.data);
      }
    } catch (e) {
      // Handle error gracefully or fallback to token payload
    }
    return null;
  }

  Future<void> logout() async {
    await _storage.delete(key: AppConstants.secureAccessTokenKey);
    await _storage.delete(key: AppConstants.secureRefreshTokenKey);
  }
}
