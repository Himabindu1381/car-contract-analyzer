import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:http/http.dart' as http;

class ChatService {
  static const String baseUrl = 'http://127.0.0.1:8000';
  
  // Connect to WebSocket
  WebSocketChannel connectWebSocket({
    required String userId,
    required String dealerId,
  }) {
    return WebSocketChannel.connect(
      Uri.parse('ws://127.0.0.1:8000/ws/$userId/$dealerId'),
    );
  }
  
  // Get chat history
  Future<List<dynamic>> getChatHistory(String userId, String dealerId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/chat/$userId/$dealerId'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['messages'] ?? [];
      }
      return [];
    } catch (e) {
      print('Error getting chat history: $e');
      return [];
    }
  }
  
  // Send message
  Future<Map<String, dynamic>> sendMessage({
    required String userId,
    required String dealerId,
    required String message,
    Map<String, dynamic>? contractData,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/send-message'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'user_id': userId,
          'dealer_id': dealerId,
          'text': message,
          'contract_data': contractData,
        }),
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      throw Exception('Failed to send message');
    } catch (e) {
      print('Error sending message: $e');
      throw e;
    }
  }
}