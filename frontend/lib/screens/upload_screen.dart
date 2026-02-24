import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../providers/contract_provider.dart';
import 'contract_detail_screen.dart';
import '../services/api_service.dart';
import '../models/contract_model.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> with TickerProviderStateMixin {
  bool _isDragging = false;
  Uint8List? _selectedFileBytes;
  String? _selectedFileName;
  bool _isUploading = false;
  String _uploadStatus = '';
  bool _isDuplicate = false;
  late AnimationController _progressController;
  late AnimationController _pulseController;

  // Sample contract data for demo
  final List<Map<String, dynamic>> _sampleContracts = [
    {
      'name': 'Toyota Camry Lease',
      'file': 'toyota_camry_sample.pdf',
      'data': {
        'monthly_payment': '₹28,500',
        'interest_rate': '8.2%',
        'lease_term': '36 months',
        'mileage': '12,000 miles/year',
        'vin': '4T1BF1FK5HU123456',
      }
    },
    {
      'name': 'Honda Accord Loan',
      'file': 'honda_accord_sample.pdf',
      'data': {
        'monthly_payment': '₹32,000',
        'interest_rate': '7.5%',
        'lease_term': '48 months',
        'mileage': '15,000 km/year',
        'vin': '1HGCV1F34KA012345',
      }
    },
    {
      'name': 'BMW 3 Series Lease',
      'file': 'bmw_3series_sample.pdf',
      'data': {
        'monthly_payment': '₹45,000',
        'interest_rate': '6.9%',
        'lease_term': '36 months',
        'mileage': '10,000 miles/year',
        'vin': 'WBA8E1C57HA987654',
      }
    },
  ];

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _progressController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFileBytes = result.files.single.bytes;
          _selectedFileName = result.files.single.name;
          _uploadStatus = 'File selected: ${result.files.single.name}';
        });
        
        // Check if duplicate
        await _checkDuplicate(result.files.single.bytes!);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ File selected: ${result.files.single.name}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _uploadStatus = 'Error picking file: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error picking file: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _checkDuplicate(Uint8List bytes) async {
    final provider = Provider.of<ContractProvider>(context, listen: false);
    final isDuplicate = await provider.isDuplicateDocument(bytes);
    setState(() {
      _isDuplicate = isDuplicate;
    });
  }

  Future<void> _loadSampleContract(Map<String, dynamic> sample, ContractProvider provider) async {
    setState(() {
      _isUploading = true;
      _uploadStatus = 'Loading sample contract...';
      _progressController.repeat();
    });

    // Simulate loading delay for better UX
    await Future.delayed(const Duration(seconds: 2));

    // Create sample contract data
    final sampleData = sample['data'];
    
    // Create a mock contract model
    final mockContract = ContractModel(
      id: 'sample_${DateTime.now().millisecondsSinceEpoch}',
      userId: provider.userContracts.isNotEmpty ? provider.userContracts.first.userId : 'sample_user',
      fileName: sample['name'],
      documentHash: 'sample_hash_${DateTime.now().millisecondsSinceEpoch}',
      uploadedAt: DateTime.now(),
      slaData: {
        'monthly_payment': sampleData['monthly_payment'],
        'interest_rate_or_apr': sampleData['interest_rate'],
        'lease_term_duration': sampleData['lease_term'],
        'mileage_allowance': sampleData['mileage'],
      },
      fairnessScore: 75,
      fairnessLevel: 'Moderate Risk',
      redFlags: [
        'Mileage limit slightly below average',
        'No grace period specified',
      ],
      vin: sampleData['vin'],
      vehicleDetails: {
        'make': sample['name'].split(' ')[0],
        'model': sample['name'].split(' ')[1],
        'year': '2023',
        'vehicle_type': 'Sedan',
        'fuel_type': 'Petrol',
        'engine': '2.0L',
        'drive_type': 'FWD',
        'manufacturer': sample['name'].split(' ')[0],
        'plant_country': 'Japan',
      },
      extractedText: 'Sample contract text for ${sample['name']}',
    );

    _progressController.stop();
    setState(() {
      _isUploading = false;
    });

    // Navigate to detail screen
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ContractDetailScreen(contract: mockContract),
        ),
      );
    }
  }

  Future<bool> _testBackendConnection() async {
    try {
      final apiService = ApiService();
      final isConnected = await apiService.testConnection();
      
      if (!isConnected) {
        setState(() {
          _uploadStatus = '❌ Backend not reachable';
        });
        return false;
      }
      
      setState(() {
        _uploadStatus = '✅ Backend connected';
      });
      return true;
    } catch (e) {
      setState(() {
        _uploadStatus = '❌ Connection error: $e';
      });
      return false;
    }
  }

  Future<void> _uploadFile(ContractProvider provider) async {
    if (_selectedFileBytes == null) {
      setState(() {
        _uploadStatus = '❌ No file selected';
      });
      return;
    }

    // If duplicate found, show quick loading message
    if (_isDuplicate) {
      setState(() {
        _isUploading = true;
        _uploadStatus = 'Contract found in database! Loading instantly...';
      });
      
      // Simulate quick loading from database
      await Future.delayed(const Duration(seconds: 1));
      
      final contract = await provider.uploadContract(
        _selectedFileBytes!,
        _selectedFileName!,
      );
      
      if (contract != null && mounted) {
        setState(() {
          _isUploading = false;
        });
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ContractDetailScreen(contract: contract),
          ),
        );
      }
      return;
    }

    // Test connection first for new files
    final isConnected = await _testBackendConnection();
    if (!isConnected) return;

    setState(() {
      _isUploading = true;
      _uploadStatus = 'Starting upload...';
      _progressController.repeat();
    });

    try {
      final contract = await provider.uploadContract(
        _selectedFileBytes!,
        _selectedFileName!,
      );

      if (contract != null && mounted) {
        _progressController.stop();
        setState(() {
          _isUploading = false;
          _uploadStatus = '✅ Contract processed successfully!';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('✅ Contract analyzed successfully! Score: ${contract.fairnessScore}%'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ContractDetailScreen(contract: contract),
          ),
        );
      }
    } catch (e) {
      _progressController.stop();
      setState(() {
        _isUploading = false;
        _uploadStatus = '❌ Upload failed: $e';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text('❌ Upload failed: $e')),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Widget _buildInstructionStep(int step, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Color(0xFF1E3C72),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                step.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _buildFilePreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.picture_as_pdf,
                size: 50,
                color: Colors.red,
              ),
              const SizedBox(height: 8),
              Text(
                _selectedFileName ?? 'Selected file',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              if (_isDuplicate)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, color: Colors.blue, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'Already in database - instant load',
                        style: TextStyle(color: Colors.blue, fontSize: 12),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  'Ready to analyze',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green.shade700,
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            icon: const Icon(Icons.close, color: Colors.grey),
            onPressed: _isUploading ? null : () {
              setState(() {
                _selectedFileBytes = null;
                _selectedFileName = null;
                _uploadStatus = '';
                _isDuplicate = false;
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildUploadPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.cloud_upload,
          size: 60,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 16),
        Text(
          'Drag & Drop or Tap to Upload',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Supports PDF files up to 10MB',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  String _getProgressMessage(double progress) {
    if (progress < 0.2) return 'Extracting text from PDF...';
    if (progress < 0.4) return 'Analyzing contract terms...';
    if (progress < 0.6) return 'Calculating fairness score...';
    if (progress < 0.8) return 'Checking VIN information...';
    return 'Finalizing results...';
  }

  Widget _buildWhatsAppStyleLoading() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3C72).withOpacity(0.1),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 20 * (0.8 + _pulseController.value * 0.2),
                      height: 20 * (0.8 + _pulseController.value * 0.2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E3C72).withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1E3C72),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _uploadStatus,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E3C72),
                    ),
                  ),
                  Text(
                    'Please wait...',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressIndicator() {
    return AnimatedBuilder(
      animation: _progressController,
      builder: (context, child) {
        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: MediaQuery.of(context).size.width * _progressController.value,
                height: 200,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF1E3C72).withOpacity(0.3),
                      const Color(0xFF2A5298).withOpacity(0.5),
                      const Color(0xFF1E3C72).withOpacity(0.3),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildWhatsAppStyleLoading(),
                  const SizedBox(height: 16),
                  Text(
                    '${(_progressController.value * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3C72),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUploadArea() {
    return GestureDetector(
      onTap: _isUploading ? null : _pickFile,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(
            color: _isDragging
                ? const Color(0xFF1E3C72)
                : Colors.grey.shade300,
            width: _isDragging ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
          color: _isDragging
              ? const Color(0xFF1E3C72).withOpacity(0.05)
              : Colors.grey.shade50,
        ),
        child: _isUploading
            ? _buildProgressIndicator()
            : _selectedFileBytes != null
                ? _buildFilePreview()
                : _buildUploadPlaceholder(),
      ),
    );
  }

  Widget _buildSampleCard(Map<String, dynamic> sample) {
    return GestureDetector(
      onTap: _isUploading ? null : () {
        final provider = Provider.of<ContractProvider>(context, listen: false);
        _loadSampleContract(sample, provider);
      },
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.grey.shade100,
              Colors.grey.shade50,
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1E3C72).withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(Icons.description, color: Color(0xFF1E3C72)),
            ),
            const SizedBox(height: 8),
            Text(
              sample['name'],
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${sample['data']['monthly_payment']} • ${sample['data']['lease_term']}',
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Contract'),
      ),
      body: Consumer<ContractProvider>(
        builder: (context, contractProvider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Instructions
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E3C72).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Icon(
                            Icons.info_outline,
                            size: 30,
                            color: Color(0xFF1E3C72),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'How it works',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildInstructionStep(1, 'Upload your car lease or loan contract'),
                        _buildInstructionStep(2, 'Our AI analyzes key terms and clauses'),
                        _buildInstructionStep(3, 'Get fairness score and red flags'),
                        _buildInstructionStep(4, 'Chat with AI for negotiation tips'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Upload Area
                _buildUploadArea(),

                const SizedBox(height: 20),

                // Sample Contracts Section - Now Working
                const Text(
                  'Try a sample contract',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _sampleContracts.map((sample) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: _buildSampleCard(sample),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 24),

                // Analyze Button
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: (contractProvider.isLoading || _isUploading)
                        ? null
                        : _selectedFileBytes != null
                            ? () => _uploadFile(contractProvider)
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3C72),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 3,
                    ),
                    child: contractProvider.isLoading || _isUploading
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('PROCESSING...'),
                            ],
                          )
                        : const Text(
                            'ANALYZE CONTRACT',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}