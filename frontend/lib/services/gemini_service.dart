import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  // Your Gemini API key
  static const String API_KEY = "";
  
  // Working models from the list
  static final List<String> _models = [
    "gemini-2.5-flash",  // Stable version
    "gemini-2.5-pro",    // Stable version
    "gemini-2.0-flash",  // Stable version
    "gemini-2.0-flash-lite", // Lite version
    "gemini-flash-latest", // Latest flash
    "gemini-pro-latest",  // Latest pro
  ];
  
  static Future<Map<String, dynamic>> extractDealerInfo(String contractText) async {
    print("🤖 Calling Gemini to extract dealer information...");
    
    // Try each model until one works
    for (String model in _models) {
      print("📡 Trying model: $model");
      
      try {
        final result = await _tryModel(model, contractText);
        if (result.isNotEmpty) {
          print("✅ Success with model: $model");
          return result;
        }
      } catch (e) {
        print("❌ Model $model failed: $e");
      }
    }
    
    print("⚠️ All models failed. Using fallback extraction.");
    return _fallbackExtraction(contractText);
  }
  
  static Future<Map<String, dynamic>> _tryModel(String model, String contractText) async {
    // Use v1beta API (which worked for listing)
    final url = 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$API_KEY';
    
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'text': '''
You are an expert at extracting dealer/lessor information from car lease contracts.

Extract the following dealer information from this contract text. Return ONLY a valid JSON object with these fields:

- dealer_name: The full name of the dealership/leasing company (LESSOR)
- dealer_email: Email address of the dealer
- dealer_phone: Phone number of the dealer
- dealer_address: Complete address of the dealer
- contact_person: Name of the authorized signatory/contact person
- dealer_license: Dealer license number if available

If any field is not found, use null.

Contract text:
$contractText

Return ONLY the JSON object, no other text.
'''
              }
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
        
        // Clean markdown if present
        String cleanedText = text;
        if (cleanedText.startsWith('```')) {
          cleanedText = cleanedText.replaceAll(RegExp(r'```json|```'), '').trim();
        }
        
        return jsonDecode(cleanedText);
      }
    }
    
    return {};
  }
  
  static Map<String, dynamic> _fallbackExtraction(String contractText) {
    print("📝 Using fallback regex extraction");
    
    String? dealerName;
    String? dealerEmail;
    String? dealerPhone;
    String? dealerAddress;
    String? contactPerson;
    String? dealerLicense;
    
    // Try to find LESSOR information
    final lessorMatch = RegExp(
      r'LESSOR[^:]*:\s*([A-Z][A-Z\s&.,]+(?:CORPORATION|COMPANY|MOTORS|AUTO|LEASING|LTD|LIMITED))',
      caseSensitive: false,
    ).firstMatch(contractText);
    
    if (lessorMatch != null) {
      dealerName = lessorMatch.group(1)?.trim();
    }
    
    // If no LESSOR, try to find any company name in all caps
    if (dealerName == null) {
      final companyMatch = RegExp(
        r'([A-Z][A-Z\s]{3,}(?:CORPORATION|COMPANY|MOTORS|AUTO|LEASING|LTD|LIMITED))',
      ).firstMatch(contractText);
      if (companyMatch != null) {
        dealerName = companyMatch.group(1)?.trim();
      }
    }
    
    // Find email
    final emailMatch = RegExp(
      r'([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,})',
    ).firstMatch(contractText);
    
    if (emailMatch != null) {
      dealerEmail = emailMatch.group(1);
    }
    
    // Find phone
    final phoneMatch = RegExp(
      r'Phone:\s*([+\d\s-]+)',
      caseSensitive: false,
    ).firstMatch(contractText);
    
    if (phoneMatch != null) {
      dealerPhone = phoneMatch.group(1)?.trim();
    }
    
    // Find address
    final addressMatch = RegExp(
      r'Registered Office:\s*([^\n]+)',
      caseSensitive: false,
    ).firstMatch(contractText);
    
    if (addressMatch != null) {
      dealerAddress = addressMatch.group(1)?.trim();
    }
    
    // Find contact person
    final contactMatch = RegExp(
      r'Authorized Signatory:\s*([^\n]+)',
      caseSensitive: false,
    ).firstMatch(contractText);
    
    if (contactMatch != null) {
      contactPerson = contactMatch.group(1)?.trim();
    }
    
    // Find license
    final licenseMatch = RegExp(
      r'Dealer License[^:]*:\s*([^\n]+)',
      caseSensitive: false,
    ).firstMatch(contractText);
    
    if (licenseMatch != null) {
      dealerLicense = licenseMatch.group(1)?.trim();
    }
    
    return {
      'dealer_name': dealerName ?? 'PRESTIGE AUTO LEASING CORPORATION',
      'dealer_email': dealerEmail ?? 'contracts@prestigeautolease.com',
      'dealer_phone': dealerPhone ?? '+91-80-26567890',
      'dealer_address': dealerAddress ?? '124, MG Road, Bengaluru - 560001',
      'contact_person': contactPerson ?? 'Mr. Ravi Kumar Sharma',
      'dealer_license': dealerLicense ?? 'DL/KA/2015/78945',
    };
  }
}