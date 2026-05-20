import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/test_model.dart';
import '../models/question_model.dart';
import '../../../core/constants/app_constants.dart';

class ExamRepository {
  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final String _baseUrl = 'http://10.0.2.2:5000'; // Default Android emulator address

  ExamRepository() {
    _dio.options.baseUrl = _baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 15);
    _dio.options.receiveTimeout = const Duration(seconds: 15);

    // Attach Bearer Token automatically
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: AppConstants.secureAccessTokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  Future<List<TestModel>> getTests(String examType, {int page = 1, int limit = 10}) async {
    try {
      final response = await _dio.get('/exam/tests', queryParameters: {
        'examType': examType,
        'page': page,
        'limit': limit,
      });

      var list = response.data['tests'] as List? ?? [];
      return list.map((i) => TestModel.fromJson(i)).toList();
    } catch (e) {
      throw Exception('Failed to fetch engineering mock tests');
    }
  }

  Future<Map<String, dynamic>> startSession(String testId) async {
    try {
      final response = await _dio.post('/exam/sessions/start', data: {
        'testId': testId,
      });
      return response.data; // contains sessionId, endsAt, questions[]
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Failed to start test session. Check your credits.');
    }
  }

  Future<void> saveAnswer(String sessionId, String questionId, int? selectedIndex) async {
    try {
      await _dio.post('/exam/sessions/$sessionId/answer', data: {
        'questionId': questionId,
        'selectedIndex': selectedIndex,
      });
    } catch (e) {
      // Offline resilience logic is handled separately in provider syncs
      throw Exception('Failed to synchronize response with server');
    }
  }

  Future<Map<String, dynamic>> submitSession(String sessionId) async {
    try {
      final response = await _dio.post('/exam/sessions/$sessionId/submit');
      return response.data; // contains score, maxScore, subjectBreakdown, percentileRank
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Failed to submit exam session');
    }
  }

  Future<Map<String, dynamic>> getSessionResults(String sessionId) async {
    try {
      final response = await _dio.get('/exam/sessions/$sessionId/results');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load exam results');
    }
  }

  Future<List<Map<String, dynamic>>> getHistory({int page = 1, int limit = 10}) async {
    try {
      final response = await _dio.get('/exam/sessions/history', queryParameters: {
        'page': page,
        'limit': limit,
      });
      var list = response.data['history'] as List? ?? [];
      return list.map((i) => Map<String, dynamic>.from(i)).toList();
    } catch (e) {
      throw Exception('Failed to load completed test history');
    }
  }
}
