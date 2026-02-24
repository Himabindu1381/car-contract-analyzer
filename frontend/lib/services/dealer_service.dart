// lib/services/dealer_service.dart
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/dealer_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dealer_model.dart';
import '../models/app_state.dart';  // Add this import
import '../services/dealer_service.dart';

class DealerService {
  final Dio _dio = Dio();
  static const String baseUrl = 'http://127.0.0.1:8000';
  
  DealerService() {
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
  }
  
  Future<DealerInfo> extractDealerInfo(Uint8List pdfBytes) async {
    try {
      print('📤 Sending PDF to /extract-dealer-info...');
      print('📊 File size: ${pdfBytes.length} bytes');
      
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          pdfBytes, 
          filename: 'contract_${DateTime.now().millisecondsSinceEpoch}.pdf'
        ),
      });
      
      final response = await _dio.post(
        '/extract-dealer-info', 
        data: formData,
        options: Options(
          headers: {'accept': 'application/json'},
        ),
      );
      
      print('✅ Dealer API response: ${response.statusCode}');
      print('📋 Response data: ${response.data}');
      
      if (response.statusCode == 200) {
        final dealer = DealerInfo.fromJson(response.data);
        print('🎯 Dealer extracted: ${dealer.name}');
        return dealer;
      } else {
        print('⚠️ Unexpected status: ${response.statusCode}');
        throw Exception('API returned status ${response.statusCode}');
      }
    } catch (e) {
      print('❌ DealerService error: $e');
      print('🔄 Creating demo dealer as fallback...');
      
      // Return a demo dealer for testing
      return DealerInfo(
        id: 'DEMO_${DateTime.now().millisecondsSinceEpoch}',
        name: 'Prestige Auto Leasing',
        email: 'contact@prestigeauto.com',
        phone: '+91-9876543210',
        address: 'Delhi, India',
      );
    }
  }
  
  Future<List<ChatMessage>> getChatHistory(String userId, String dealerId) async {
    try {
      print('📨 Fetching chat history for user:$userId, dealer:$dealerId');
      
      final response = await _dio.get('/chat-history/$userId/$dealerId');
      
      if (response.statusCode == 200) {
        final data = response.data;
        final List messages = data['messages'] ?? data ?? [];
        
        final chatMessages = messages.map<ChatMessage>((msg) {
          return ChatMessage.fromJson(msg);
        }).toList();
        
        print('✅ Loaded ${chatMessages.length} chat messages');
        return chatMessages;
      } else {
        print('⚠️ Chat history status: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Chat history error: $e');
      return [];
    }
  }
  
  Future<String> sendMessage({
    required String userId,
    required String dealerId,
    required String message,
  }) async {
    try {
      print('💬 Sending message from $userId to $dealerId');
      print('📝 Message: "$message"');
      
      final response = await _dio.post('/send-message', data: {
        'user_id': userId,
        'dealer_id': dealerId,
        'message': message,
        'timestamp': DateTime.now().toIso8601String(),
      });
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final messageId = response.data['message_id'] ?? 
                         response.data['id'] ?? 
                         'msg_${DateTime.now().millisecondsSinceEpoch}';
        print('✅ Message sent successfully: $messageId');
        return messageId;
      } else {
        print('⚠️ Send message status: ${response.statusCode}');
        return 'temp_${DateTime.now().millisecondsSinceEpoch}';
      }
    } catch (e) {
      print('❌ Send message error: $e');
      return 'temp_${DateTime.now().millisecondsSinceEpoch}';
    }
  }
  
  // Optional: Test dealer endpoint connection
  Future<bool> testDealerEndpoint() async {
    try {
      final response = await _dio.get('/openapi.json');
      return response.statusCode == 200;
    } catch (e) {
      print('Dealer endpoint test failed: $e');
      return false;
    }
  }
}