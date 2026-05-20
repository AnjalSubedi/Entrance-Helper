import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';
import '../../../core/constants/app_constants.dart';

class WalletRepository {
  final Dio _dio = Dio();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final String _baseUrl = 'http://10.0.2.2:5000'; // Default Android emulator address

  WalletRepository() {
    _dio.options.baseUrl = _baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);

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

  Future<WalletModel> getBalance() async {
    try {
      final response = await _dio.get('/wallet/balance');
      return WalletModel.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to load credit wallet balance');
    }
  }

  Future<List<TransactionModel>> getTransactions({int page = 1, int limit = 10}) async {
    try {
      final response = await _dio.get('/wallet/transactions', queryParameters: {
        'page': page,
        'limit': limit,
      });

      var list = response.data['transactions'] as List? ?? [];
      return list.map((i) => TransactionModel.fromJson(i)).toList();
    } catch (e) {
      throw Exception('Failed to load transaction history');
    }
  }

  Future<Map<String, dynamic>> initiatePayment(String bundleType) async {
    try {
      final response = await _dio.post('/payment/initiate', data: {
        'bundleType': bundleType,
      });
      return response.data; // contains amount, productCode, transactionUuid, signature
    } on DioException catch (e) {
      throw Exception(e.response?.data['message'] ?? 'Failed to initiate eSewa payment');
    }
  }

  Future<void> confirmPaymentCallback(String base64Data) async {
    try {
      await _dio.post('/payment/esewa-callback', data: {
        'data': base64Data,
      });
    } catch (e) {
      throw Exception('Failed to confirm checkout with eSewa verification');
    }
  }

  Future<void> failPayment(String transactionUuid) async {
    try {
      await _dio.post('/payment/esewa-failure?uuid=$transactionUuid');
    } catch (e) {
      // Gracefully ignore failure triggers
    }
  }
}
