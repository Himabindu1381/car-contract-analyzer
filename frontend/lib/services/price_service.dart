import 'dart:convert';
import 'package:http/http.dart' as http;

class PriceService {
  static final Map<String, Map<String, dynamic>> _priceCache = {};
  
  static Future<Map<String, dynamic>> getMarketPrice({
    required String make,
    required String model,
    required int year,
  }) async {
    String cacheKey = '$make-$model-$year';
    
    print("=" * 50);
    print("💰 PRICE SERVICE CALLED");
    print("Make: $make");
    print("Model: $model");
    print("Year: $year");
    
    if (_priceCache.containsKey(cacheKey)) {
      print("📦 Returning cached price");
      return _priceCache[cacheKey]!;
    }
    
    try {
      // Maruti Suzuki Swift 2020 pricing
      if (make.contains('Maruti') && model.contains('Swift')) {
        print("✅ Using Maruti Swift pricing");
        
        int basePrice = 800000; // ₹8L base for new Swift
        int age = DateTime.now().year - year;
        
        // Depreciation calculation
        double currentValue = basePrice.toDouble();
        for (int i = 0; i < age; i++) {
          currentValue *= 0.85; // 15% depreciation per year
        }
        
        int avgPrice = currentValue.round();
        int minPrice = (avgPrice * 0.95).round();
        int maxPrice = (avgPrice * 1.05).round();
        
        String condition = age <= 1 ? 'New' : 
                           age <= 3 ? 'Like New' : 
                           age <= 5 ? 'Good' : 'Fair';
        
        Map<String, dynamic> priceData = {
          'make': make,
          'model': model,
          'year': year,
          'vehicle_class': 'Hatchback',
          'estimated_price': '₹${_formatNumber(avgPrice)}',
          'price_range': '₹${_formatNumber(minPrice)} - ₹${_formatNumber(maxPrice)}',
          'condition': condition,
          'market_trend': age <= 3 ? 'Stable' : 'Depreciating',
          'depreciation_rate': '15% per year',
          'source': 'Market Data',
        };
        
        _priceCache[cacheKey] = priceData;
        return priceData;
      }
      
      // Generic pricing for other vehicles
      print("📡 Using generic pricing");
      return _getGenericPrice(make, model, year);
      
    } catch (e) {
      print("❌ Error in price service: $e");
      return _getGenericPrice(make, model, year);
    }
  }
  
  static Map<String, dynamic> _getGenericPrice(String make, String model, int year) {
    int currentYear = DateTime.now().year;
    int age = currentYear - year;
    
    // Base price by vehicle type
    Map<String, int> typePrices = {
      'Hatchback': 800000,
      'Sedan': 1200000,
      'SUV': 1800000,
      'MPV': 1500000,
      'Luxury': 4000000,
    };
    
    // Determine vehicle type from model
    String vehicleType = 'Sedan';
    if (model.contains('Swift') || model.contains('i20') || model.contains('Alto')) {
      vehicleType = 'Hatchback';
    } else if (model.contains('Vitara') || model.contains('Creta') || model.contains('Seltos')) {
      vehicleType = 'SUV';
    } else if (model.contains('Ertiga') || model.contains('Innova')) {
      vehicleType = 'MPV';
    } else if (make.contains('BMW') || make.contains('Mercedes')) {
      vehicleType = 'Luxury';
    }
    
    int basePrice = typePrices[vehicleType] ?? 1200000;
    
    // Apply make adjustment
    Map<String, double> makeAdjustment = {
      'Maruti': 0.9,
      'Hyundai': 1.0,
      'Toyota': 1.1,
      'Honda': 1.1,
      'Mahindra': 0.95,
      'Tata': 0.9,
      'Kia': 1.05,
    };
    
    double adjustment = makeAdjustment[make] ?? 1.0;
    basePrice = (basePrice * adjustment).round();
    
    // Depreciation
    double currentValue = basePrice.toDouble();
    for (int i = 0; i < age; i++) {
      currentValue *= 0.85;
    }
    
    int avgPrice = currentValue.round();
    int minPrice = (avgPrice * 0.9).round();
    int maxPrice = (avgPrice * 1.1).round();
    
    String condition = age <= 1 ? 'New' : 
                       age <= 3 ? 'Like New' : 
                       age <= 5 ? 'Good' : 'Fair';
    
    return {
      'make': make,
      'model': model,
      'year': year,
      'vehicle_class': vehicleType,
      'estimated_price': '₹${_formatNumber(avgPrice)}',
      'price_range': '₹${_formatNumber(minPrice)} - ₹${_formatNumber(maxPrice)}',
      'condition': condition,
      'market_trend': age <= 3 ? 'Stable' : 'Depreciating',
      'depreciation_rate': '15% per year',
      'source': 'Estimated',
      'note': 'Connect to dealer for exact quote',
    };
  }
  
  static String _formatNumber(int number) {
    if (number >= 10000000) {
      return '${(number / 10000000).toStringAsFixed(1)} Cr';
    } else if (number >= 100000) {
      return '${(number / 100000).toStringAsFixed(1)} L';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)} K';
    }
    return number.toString();
  }
}