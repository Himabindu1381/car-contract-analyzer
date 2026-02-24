import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  const String API_KEY = ""; // Replace with your new key
  
  print("Testing API Key: ${API_KEY.substring(0, 10)}...");
  
  final response = await http.post(
    Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$API_KEY'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': 'Say "Hello" in one word'}
          ]
        }
      ]
    }),
  );
  
  print("Status: ${response.statusCode}");
  print("Response: ${response.body}");
}