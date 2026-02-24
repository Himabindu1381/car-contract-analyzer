import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  const String API_KEY = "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"; // Replace with your key
  
  // List of working free models to test
  final modelsToTest = [
    "meta-llama/llama-4-maverick:free",
    "deepseek/deepseek-r1:free",
    "qwen/qwen3-235b-a22b-thinking:free",
    "nvidia/llama-3.1-nemotron-nano-8b-v1:free",
    "google/gemini-2.5-pro-exp-03-25:free",
    "openrouter/auto",
  ];
  
  print("=" * 60);
  print("🔍 TESTING OPENROUTER FREE MODELS");
  print("=" * 60);
  
  for (var model in modelsToTest) {
    print("\n📡 Testing model: $model");
    print("-" * 40);
    
    try {
      final response = await http.post(
        Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $API_KEY',
          'HTTP-Referer': 'http://localhost',
          'X-Title': 'Car Contract Analyzer Test',
        },
        body: jsonEncode({
          'model': model,
          'messages': [
            {
              'role': 'user',
              'content': 'Say "Hello" in one word'
            }
          ],
          'max_tokens': 10,
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("✅ WORKING!");
        print("   Response: ${data['choices'][0]['message']['content']}");
      } else {
        print("❌ Status: ${response.statusCode}");
        final error = jsonDecode(response.body);
        print("   Error: ${error['error']['message']}");
      }
    } catch (e) {
      print("❌ Exception: $e");
    }
  }
  
  print("\n" + "=" * 60);
}