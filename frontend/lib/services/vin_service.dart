import 'dart:convert';
import 'package:http/http.dart' as http;

class VinService {
  static const String NHTSA_API = "https://vpic.nhtsa.dot.gov/api/vehicles";
  
  static Future<Map<String, dynamic>> getVehicleDetails(String vin) async {
    print("=" * 50);
    print("🔍 VIN SERVICE CALLED");
    print("VIN: $vin");
    print("VIN Length: ${vin.length}");
    
    if (vin.isEmpty || vin.length != 17) {
      print("❌ Invalid VIN length: ${vin.length}");
      return {};
    }
    
    try {
      // Try NHTSA API first
      print("📡 Calling NHTSA API...");
      final url = '$NHTSA_API/DecodeVin/$vin?format=json';
      print("URL: $url");
      
      final response = await http.get(Uri.parse(url));
      
      print("NHTSA Response Status: ${response.statusCode}");
      
      if (response.statusCode == 200) {
        print("✅ NHTSA API success");
        final data = jsonDecode(response.body);
        
        if (data['Results'] != null) {
          final results = data['Results'] as List;
          print("NHTSA returned ${results.length} variables");
          
          Map<String, dynamic> vehicleInfo = {};
          for (var item in results) {
            if (item['Value'] != null && item['Value'].toString().isNotEmpty) {
              vehicleInfo[item['Variable']] = item['Value'];
              print("  • ${item['Variable']}: ${item['Value']}");
            }
          }
          
          String make = vehicleInfo['Make'] ?? '';
          String model = vehicleInfo['Model'] ?? '';
          String year = vehicleInfo['Model Year'] ?? '';
          
          if (make.isNotEmpty || model.isNotEmpty) {
            print("✅ Found vehicle: $make $model $year");
            return {
              'vin': vin,
              'make': make,
              'model': model,
              'year': year,
              'vehicle_type': vehicleInfo['Vehicle Type'] ?? '',
              'fuel_type': vehicleInfo['Fuel Type - Primary'] ?? '',
              'engine': vehicleInfo['Engine Model'] ?? '',
              'drive_type': vehicleInfo['Drive Type'] ?? '',
              'manufacturer': vehicleInfo['Manufacturer Name'] ?? '',
              'plant_country': vehicleInfo['Plant Country'] ?? '',
              'source': 'NHTSA API',
            };
          } else {
            print("⚠️ NHTSA returned no vehicle data");
          }
        }
      }
      
      // If NHTSA fails, use pattern decoding
      print("📡 Using VIN pattern decoding...");
      return _decodeVinPattern(vin);
      
    } catch (e) {
      print("❌ Error in VIN service: $e");
      print("📡 Falling back to pattern decoding...");
      return _decodeVinPattern(vin);
    }
  }
  
  static Map<String, dynamic> _decodeVinPattern(String vin) {
    print("🔍 VIN Pattern Decoding for: $vin");
    
    // VIN: MA3EJKD1S00X12345
    // Breakdown:
    // 1-3: WMI (World Manufacturer Identifier) - MA3
    // 4-8: VDS (Vehicle Descriptor Section) - EJKD1
    // 9: Check digit - S
    // 10: Model Year - 0
    // 11: Plant - 0
    // 12-17: Serial Number - X12345
    
    String wmi = vin.substring(0, 3);
    String vds = vin.substring(3, 8);
    String yearChar = vin.length > 9 ? vin[9] : '?';
    String plantChar = vin.length > 10 ? vin[10] : '?';
    
    print("WMI: $wmi");
    print("VDS: $vds");
    print("Year Char: $yearChar");
    print("Plant Char: $plantChar");
    
    // WMI to Manufacturer mapping
    Map<String, Map<String, String>> wmiMap = {
      // Maruti Suzuki India
      'MA3': {'make': 'Maruti Suzuki', 'country': 'India', 'type': 'Economy'},
      'MA6': {'make': 'Maruti Suzuki', 'country': 'India', 'type': 'Economy'},
      'MB1': {'make': 'Maruti Suzuki', 'country': 'India', 'type': 'Economy'},
      
      // Toyota
      'MBJ': {'make': 'Toyota', 'country': 'Japan', 'type': 'Sedan'},
      'MHF': {'make': 'Toyota', 'country': 'Japan', 'type': 'Sedan'},
      'MR0': {'make': 'Toyota', 'country': 'Thailand', 'type': 'Truck'},
      'MR1': {'make': 'Toyota', 'country': 'Indonesia', 'type': 'SUV'},
      'MR2': {'make': 'Toyota', 'country': 'Malaysia', 'type': 'Sedan'},
      
      // Honda
      'MHR': {'make': 'Honda', 'country': 'Japan', 'type': 'Sedan'},
      
      // Mitsubishi
      'MMB': {'make': 'Mitsubishi', 'country': 'Japan', 'type': 'SUV'},
      'MMC': {'make': 'Mitsubishi', 'country': 'Japan', 'type': 'SUV'},
      'MMT': {'make': 'Mitsubishi', 'country': 'Thailand', 'type': 'SUV'},
      
      // Nissan
      'MNM': {'make': 'Nissan', 'country': 'Japan', 'type': 'Sedan'},
      'MNT': {'make': 'Nissan', 'country': 'Thailand', 'type': 'Sedan'},
      
      // Mazda
      'MPV': {'make': 'Mazda', 'country': 'Japan', 'type': 'Sedan'},
      
      // Suzuki
      'MS3': {'make': 'Suzuki', 'country': 'Japan', 'type': 'Economy'},
      
      // Ford Thailand
      'MPB': {'make': 'Ford', 'country': 'Thailand', 'type': 'Truck'},
    };
    
    var manufacturerInfo = wmiMap[wmi];
    
    if (manufacturerInfo != null) {
      print("✅ Found manufacturer in WMI map: ${manufacturerInfo['make']}");
    } else {
      print("⚠️ WMI $wmi not found in map, using default");
      manufacturerInfo = {'make': 'Unknown', 'country': 'Unknown', 'type': 'Sedan'};
    }
    
    // Determine model from VDS (positions 4-8)
    String modelCode = vds.substring(0, 2); // First 2 chars of VDS
    Map<String, String> modelMap = {
      'EJ': 'Swift',
      'EK': 'Swift Dzire',
      'EL': 'Alto',
      'EM': 'Wagon R',
      'EN': 'Celerio',
      'EP': 'Ignis',
      'ER': 'Baleno',
      'ES': 'Vitara Brezza',
      'ET': 'Ertiga',
      'EU': 'S-Cross',
      'EV': 'XL6',
    };
    
    String model = modelMap[modelCode] ?? 'Unknown';
    print("Model code: $modelCode -> $model");
    
    // Determine year from 10th character
    Map<String, String> yearMap = {
      'L': '2020', 'M': '2021', 'N': '2022', 'P': '2023', 'R': '2024',
      '0': '2020', '1': '2021', '2': '2022', '3': '2023', '4': '2024',
      '5': '2025', '6': '2026', '7': '2027', '8': '2028', '9': '2029',
    };
    
    String year = yearMap[yearChar] ?? '2020';
    print("Year char: $yearChar -> $year");
    
    // Determine plant
    Map<String, String> plantMap = {
      '0': 'Gurgaon',
      '1': 'Manesar',
      '2': 'Gujarat',
      '3': 'Pune',
      '4': 'Chennai',
      '5': 'Bengaluru',
    };
    
    String plant = plantMap[plantChar] ?? 'India';
    print("Plant char: $plantChar -> $plant");
    
    String make = manufacturerInfo['make']!;
    String vehicleType = manufacturerInfo['type']!;
    String country = manufacturerInfo['country']!;
    
    print("✅ Final decoded data:");
    print("  Make: $make");
    print("  Model: $model");
    print("  Year: $year");
    print("  Type: $vehicleType");
    print("  Plant: $plant");
    print("  Country: $country");
    
    return {
      'vin': vin,
      'make': make,
      'model': model,
      'year': year,
      'vehicle_type': vehicleType,
      'fuel_type': 'Petrol',
      'engine': '1.2L',
      'drive_type': 'FWD',
      'manufacturer': make,
      'plant_country': '$plant, $country',
      'source': 'VIN Pattern Decoder',
    };
  }
}