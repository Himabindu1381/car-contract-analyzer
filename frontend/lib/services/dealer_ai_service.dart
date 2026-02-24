import 'dart:convert';
import 'package:http/http.dart' as http;

class DealerAIService {
  static const String API_KEY = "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";
  static const String API_URL = "https://openrouter.ai/api/v1/chat/completions";
  static const String MODEL = "openrouter/auto";
  
  static Future<String> getDealerResponse({
    required String userMessage,
    required Map<String, dynamic>? contractData,
    required String dealerName,
    required String dealership,
  }) async {
    print("🎯 Getting DEALER response for: '$userMessage'");
    
    if (contractData == null) {
      return "Hi there! I'd be happy to help you with any vehicle. Which car are you interested in? - $dealerName";
    }
    
    try {
      final prompt = _buildDealerPrompt(userMessage, contractData, dealerName, dealership);
      
      print("📡 Sending to OpenRouter...");
      
      final response = await http.post(
        Uri.parse(API_URL),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $API_KEY',
          'HTTP-Referer': 'http://localhost',
        },
        body: jsonEncode({
          'model': MODEL,
          'messages': [
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.7,
          'max_tokens': 400,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['choices'] != null && data['choices'].isNotEmpty) {
          String aiResponse = data['choices'][0]['message']['content'];
          // Ensure response ends with dealer name if not already
          if (!aiResponse.contains(dealerName)) {
            aiResponse += "\n\n- $dealerName";
          }
          return aiResponse;
        }
      }
      
      print("⚠️ API Error: ${response.statusCode}");
      return _getFallbackResponse(userMessage, contractData, dealerName, dealership);
      
    } catch (e) {
      print("❌ Error: $e");
      return _getFallbackResponse(userMessage, contractData, dealerName, dealership);
    }
  }
  
  static String _buildDealerPrompt(
    String userMessage, 
    Map<String, dynamic> contractData,
    String dealerName,
    String dealership,
  ) {
    final slaData = contractData['sla_data'] as Map? ?? {};
    final vehicle = contractData['vehicle_details'] as Map? ?? {};
    final score = contractData['fairness_score'] ?? 0;
    
    String make = vehicle['make']?.toString() ?? 'this vehicle';
    String model = vehicle['model']?.toString() ?? '';
    String year = vehicle['year']?.toString() ?? '2024';
    String monthly = slaData['monthly_payment']?.toString() ?? 'competitive rate';
    String rate = slaData['interest_rate_or_apr']?.toString() ?? 'market rate';
    String term = slaData['lease_term_duration']?.toString() ?? 'standard term';
    
    return '''
You are $dealerName, a real car salesperson at $dealership. You are chatting with a potential customer who is interested in a vehicle.

DEALER PERSONA:
- Name: $dealerName
- Dealership: $dealership
- Experience: 10+ years in car sales
- Personality: Friendly, professional, helpful, knowledgeable
- Goal: Help customers find the right vehicle and financing

VEHICLE DETAILS:
- Make: $make
- Model: $model
- Year: $year
- Monthly Payment: $monthly
- Interest Rate: $rate
- Lease Term: $term
- Fairness Score: $score%

CUSTOMER MESSAGE: $userMessage

INSTRUCTIONS:
1. Respond as a REAL CAR DEALER - be friendly and professional
2. Use the specific vehicle details above in your response
3. Offer to help with: test drives, financing questions, vehicle specs
4. Keep response to 3-4 sentences max
5. End with your name: $dealerName

DEALER RESPONSE:
''';
  }
  
  static String _getFallbackResponse(
    String msg, 
    Map<String, dynamic> data,
    String dealerName,
    String dealership,
  ) {
    final sla = data['sla_data'] as Map? ?? {};
    final vehicle = data['vehicle_details'] as Map? ?? {};
    
    String make = vehicle['make']?.toString() ?? 'this vehicle';
    String monthly = sla['monthly_payment']?.toString() ?? 'competitive rates';
    
    msg = msg.toLowerCase();
    
    if (msg.contains('hi') || msg.contains('hello')) {
      return "Hello! Thanks for reaching out to $dealership. I'm $dealerName. How can I help you with the $make today?";
    }
    
    if (msg.contains('price') || msg.contains('payment') || msg.contains('cost')) {
      return "The monthly payment for this $make is $monthly. Would you like me to go over the financing options with you? I can also check if we have any special offers available. - $dealerName";
    }
    
    if (msg.contains('test drive')) {
      return "I'd be happy to schedule a test drive for you! We have availability this week. What day and time works best for you? - $dealerName";
    }
    
    return "Thanks for your interest in the $make! Is there anything specific you'd like to know about the vehicle or financing? I'm here to help! - $dealerName";
  }
}