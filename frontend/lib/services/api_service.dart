import 'dart:typed_data';
import 'package:dio/dio.dart';

class ApiService {
  final Dio _dio = Dio();
  static const String baseUrl = 'http://127.0.0.1:8000';
  
  ApiService() {
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 120);
    _dio.options.sendTimeout = const Duration(seconds: 30);
    _dio.options.validateStatus = (status) {
      return status! < 500; // Accept all status codes < 500
    };
  }

  Future<bool> testConnection() async {
    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      print('Connection test failed: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> uploadPdf(Uint8List bytes) async {
    try {
      FormData formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'contract.pdf',
        ),
      });

      print("📡 Sending request to: $baseUrl/extract-sla");
      print("📡 File size: ${bytes.length} bytes");
      
      final response = await _dio.post(
        '/extract-sla',
        data: formData,
        options: Options(
          headers: {
            'accept': 'application/json',
          },
        ),
      );
      
      print("📡 Response status: ${response.statusCode}");
      print("📡 Response data: ${response.data}");
      
      if (response.statusCode == 200) {
        return response.data;
      } else {
        throw Exception('Server returned ${response.statusCode}: ${response.data}');
      }
    } on DioException catch (e) {
      print('❌ DioException type: ${e.type}');
      print('❌ DioException message: ${e.message}');
      
      if (e.type == DioExceptionType.connectionTimeout) {
        throw Exception('Connection timeout - Is the backend running?');
      } else if (e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Server taking too long - try again');
      } else if (e.type == DioExceptionType.connectionError) {
        throw Exception('Cannot connect to backend at $baseUrl');
      }
      throw Exception('Upload failed: ${e.message}');
    } catch (e) {
      print('❌ Upload failed: $e');
      throw Exception('Failed to upload: $e');
    }
  }
}