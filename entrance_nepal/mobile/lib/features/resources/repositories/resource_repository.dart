import 'package:dio/dio.dart';
import '../models/resource_model.dart';

class ResourceRepository {
  final Dio _dio = Dio();
  final String _baseUrl = 'http://10.0.2.2:5000'; // Default Android emulator address

  ResourceRepository() {
    _dio.options.baseUrl = _baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);
  }

  Future<List<ResourceModel>> getResources({
    String? examType,
    String? subject,
    String? type,
    String? year,
    String? search,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final response = await _dio.get('/resources', queryParameters: {
        if (examType != null && examType != 'ALL') 'examType': examType,
        if (subject != null && subject != 'ALL') 'subject': subject,
        if (type != null && type != 'ALL') 'type': type,
        if (year != null && year.isNotEmpty) 'year': year,
        if (search != null && search.isNotEmpty) 'search': search,
        'page': page,
        'limit': limit,
      });

      var list = response.data['resources'] as List? ?? [];
      return list.map((i) => ResourceModel.fromJson(i)).toList();
    } catch (e) {
      throw Exception('Failed to load free resource library items');
    }
  }

  Future<ResourceModel> getResourceById(String id) async {
    try {
      final response = await _dio.get('/resources/$id');
      return ResourceModel.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to load resource details');
    }
  }
}
