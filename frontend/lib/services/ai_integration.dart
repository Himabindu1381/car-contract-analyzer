import 'dart:convert';
import 'package:http/http.dart' as http;

class SimpleAIService {
  // Your Gemini API key (same as used for dealer extraction)
  static const String API_KEY = "";
  
  // Using the same model that worked for dealer extraction
  static final List<String> _models = [
    "gemini-2.5-flash",
    "gemini-2.5-pro",
    "gemini-2.0-flash",
    "gemini-flash-latest",
    "gemini-pro-latest",
  ];
  
  static Future<String> getAIResponse({
    required String userMessage,
    required Map<String, dynamic>? contractData,
    required List<Map<String, dynamic>> chatHistory,
  }) async {
    print("🎯 Getting AI response for: '$userMessage'");
    
    if (contractData == null) {
      return "Please upload a contract first.";
    }
    
    // Try each model until one works
    for (String model in _models) {
      print("📡 Trying model: $model");
      
      try {
        final result = await _tryModel(model, userMessage, contractData, chatHistory);
        if (result.isNotEmpty) {
          print("✅ Success with model: $model");
          return result;
        }
      } catch (e) {
        print("❌ Model $model failed: $e");
      }
    }
    
    // If all models fail, use fallback response
    print("⚠️ All models failed. Using fallback response.");
    return _getFallbackResponse(userMessage, contractData);
  }
  
  static Future<String> _tryModel(
    String model, 
    String userMessage, 
    Map<String, dynamic> contractData,
    List<Map<String, dynamic>> chatHistory,
  ) async {
    // Extract contract data
    final slaData = contractData['sla_data'] as Map? ?? {};
    final score = contractData['fairness_score'] ?? 0;
    final level = contractData['fairness_level'] ?? 'Unknown';
    final redFlags = contractData['red_flags'] as List? ?? [];
    final vehicle = contractData['vehicle_details'] as Map? ?? {};
    
    // Get all values
    String monthly = slaData['monthly_payment']?.toString() ?? 'Not specified';
    String rate = slaData['interest_rate_or_apr']?.toString() ?? 'Not specified';
    String term = slaData['lease_term_duration']?.toString() ?? 'Not specified';
    String down = slaData['down_payment']?.toString() ?? 'Not specified';
    String mileage = slaData['mileage_allowance']?.toString() ?? 'Not specified';
    String grace = slaData['grace_period']?.toString() ?? 'Not specified';
    String late = slaData['penalties_or_late_fee_clauses']?.toString() ?? 'Not specified';
    String residual = slaData['residual_value']?.toString() ?? 'Not specified';
    
    // Format red flags
    String redFlagsText = '';
    if (redFlags.isNotEmpty) {
      redFlagsText = '\nRed flags identified:\n';
      for (var flag in redFlags) {
        redFlagsText += '- $flag\n';
      }
    }
    
    // Build prompt (same style as dealer extraction)
    String prompt = '''
You are an expert car contract negotiator. Answer the user's question using ONLY the contract data below.

=== CONTRACT DATA ===
Monthly Payment: $monthly
Interest Rate: $rate
Lease Term: $term
Down Payment: $down
Mileage Allowance: $mileage
Grace Period: $grace
Late Fees: $late
Residual Value: $residual
Fairness Score: $score% ($level)
$redFlagsText

=== VEHICLE DETAILS ===
Make: ${vehicle['make'] ?? 'Not specified'}
Model: ${vehicle['model'] ?? 'Not specified'}
Year: ${vehicle['year'] ?? 'Not specified'}

=== USER QUESTION ===
$userMessage

=== INSTRUCTIONS ===
1. Answer using ONLY the contract data above
2. Give 5-6 clear bullet points
3. Reference specific numbers from the contract
4. Be helpful and practical
5. If information is missing, say so honestly

Return ONLY the answer, no additional text.
''';

    final url = 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$API_KEY';
    
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.2,
          'maxOutputTokens': 800,
        }
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      if (data['candidates'] != null && data['candidates'].isNotEmpty) {
        final text = data['candidates'][0]['content']['parts'][0]['text'];
        return text;
      }
    } else {
      print("❌ Gemini API error: ${response.statusCode}");
      print("📡 Response: ${response.body}");
    }
    
    return '';
  }
  
  static String _getFallbackResponse(String userMessage, Map<String, dynamic> contractData) {
    final slaData = contractData['sla_data'] as Map? ?? {};
    final score = contractData['fairness_score'] ?? 0;
    final redFlags = contractData['red_flags'] as List? ?? [];
    
    String monthly = slaData['monthly_payment']?.toString() ?? 'Not specified';
    String rate = slaData['interest_rate_or_apr']?.toString() ?? 'Not specified';
    String term = slaData['lease_term_duration']?.toString() ?? 'Not specified';
    
    userMessage = userMessage.toLowerCase();
    
    if (userMessage.contains('fair') || userMessage.contains('market')) {
      String response = "Based on your contract:\n\n";
      response += "• Monthly Payment: **$monthly**\n";
      response += "• Interest Rate: **$rate**\n";
      response += "• Lease Term: **$term**\n";
      response += "• Fairness Score: **$score%**\n\n";
      
      if (score >= 80) {
        response += "✅ This contract appears to be **above average** compared to market rates. The terms are favorable.";
      } else if (score >= 60) {
        response += "⚠️ This contract is **average** compared to market rates. Some terms could be negotiated.";
      } else {
        response += "❌ This contract is **below average** compared to market rates. Consider negotiating these terms.";
      }
      
      if (redFlags.isNotEmpty) {
        response += "\n\n⚠️ **Red Flags:**\n";
        for (var flag in redFlags) {
          response += "• $flag\n";
        }
      }
      
      return response;
    }
    
    if (userMessage.contains('interest')) {
      return "The interest rate in your contract is **$rate**. Based on current market conditions:\n\n"
          "• For excellent credit (750+): 3-5% APR\n"
          "• For good credit (700-749): 5-7% APR\n"
          "• For fair credit (650-699): 7-10% APR\n"
          "• For poor credit (below 650): 10-15% APR\n\n"
          "Your rate of **$rate** is ${score >= 70 ? 'competitive' : 'slightly high'} for your credit profile.";
    }
    
    if (userMessage.contains('monthly')) {
      return "Your monthly payment is **$monthly**. This includes:\n\n"
          "• Principal and interest\n"
          "• Taxes and fees\n"
          "• Insurance (if bundled)\n\n"
          "To determine if this is fair, compare with:\n"
          "• 20% of monthly income is ideal\n"
          "• 15% down payment recommended\n"
          "• 48-60 months is typical loan term";
    }
    
    return "Based on your contract analysis:\n\n"
        "• **Monthly Payment**: $monthly\n"
        "• **Interest Rate**: $rate\n"
        "• **Lease Term**: $term\n"
        "• **Fairness Score**: $score%\n\n"
        "This contract appears to be ${score >= 70 ? 'fair' : 'potentially unfavorable'}. "
        "Would you like specific information about any of these terms?";
  }
}