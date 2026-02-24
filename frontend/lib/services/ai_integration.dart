import 'dart:convert';
import 'package:http/http.dart' as http;

class SimpleAIService {
  // Your OpenRouter API key - PASTE YOUR ACTUAL KEY HERE
  static const String API_KEY = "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";
  static const String API_URL = "https://openrouter.ai/api/v1/chat/completions";
  static const String MODEL = "openrouter/auto";
  
  static Future<String> getAIResponse({
    required String userMessage,
    required Map<String, dynamic>? contractData,
    required List<Map<String, dynamic>> chatHistory,
  }) async {
    print("🎯 Getting AI response for: '$userMessage'");
    
    if (contractData == null) {
      return "Please upload a contract first.";
    }
    
    try {
      // Extract ALL contract data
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
      String early = slaData['early_termination_clause']?.toString() ?? 'Not specified';
      String buyout = slaData['purchase_option_buyout_price']?.toString() ?? 'Not specified';
      
      // Get extracted text
      String extractedText = contractData['extracted_text']?.toString() ?? 
                            contractData['extractedText']?.toString() ?? 
                            'No extracted text available';
      
      if (extractedText.length > 1000) {
        extractedText = extractedText.substring(0, 1000) + '...';
      }
      
      // Format red flags
      String redFlagsText = '';
      if (redFlags.isNotEmpty) {
        redFlagsText = '\nRed flags identified:\n';
        for (var flag in redFlags) {
          redFlagsText += '- $flag\n';
        }
      }
      
      // Build COMPLETE prompt with ALL contract data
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
Early Termination: $early
Purchase Option: $buyout
Fairness Score: $score% ($level)
$redFlagsText

=== VEHICLE DETAILS ===
Make: ${vehicle['make'] ?? 'Not specified'}
Model: ${vehicle['model'] ?? 'Not specified'}
Year: ${vehicle['year'] ?? 'Not specified'}

=== EXTRACTED TEXT PREVIEW ===
$extractedText

=== USER QUESTION ===
$userMessage

=== INSTRUCTIONS ===
1. Answer using ONLY the contract data above
2. Give 5-6 clear bullet points
3. Reference specific numbers from the contract
4. Be helpful and practical
5. If information is missing, say so honestly
''';

      print("📡 Sending to OpenRouter...");
      print("📝 Prompt length: ${prompt.length} chars");
      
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
          'max_tokens': 600,
        }),
      );
      
      print("📡 Status: ${response.statusCode}");
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['choices'] != null && data['choices'].isNotEmpty) {
          return data['choices'][0]['message']['content'];
        }
      }
      
      // If API fails, retry once after a short delay
      if (response.statusCode == 429) {
        print("⚠️ Rate limited, waiting 2 seconds...");
        await Future.delayed(const Duration(seconds: 2));
        
        // Retry
        final retryResponse = await http.post(
          Uri.parse(API_URL),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $API_KEY',
          },
          body: jsonEncode({
            'model': MODEL,
            'messages': [{'role': 'user', 'content': prompt}],
            'temperature': 0.7,
            'max_tokens': 600,
          }),
        );
        
        if (retryResponse.statusCode == 200) {
          final data = jsonDecode(retryResponse.body);
          return data['choices'][0]['message']['content'];
        }
      }
      
      // If still failing, return error message
      return "I'm having trouble connecting. Please try again in a moment.";
      
    } catch (e) {
      print("❌ Error: $e");
      return "Connection error. Please check your internet and try again.";
    }
  }
}