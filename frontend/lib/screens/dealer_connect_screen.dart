import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/chat_provider.dart';
import '../providers/dealer_provider.dart';
import '../models/contract_model.dart';
import '../services/gemini_service.dart';
import 'chat_screen.dart';

class DealerConnectScreen extends StatefulWidget {
  final ContractModel? contractData;

  const DealerConnectScreen({super.key, this.contractData});

  @override
  State<DealerConnectScreen> createState() => _DealerConnectScreenState();
}

class _DealerConnectScreenState extends State<DealerConnectScreen> {
  Map<String, dynamic>? _contractDealer;
  List<Map<String, dynamic>> _partnerDealers = [];
  bool _isLoading = false;
  bool _isLoadingDealers = false;

  @override
  void initState() {
    super.initState();
    _extractDealerWithGemini();
    _loadPartnerDealers();
  }

  Future<void> _loadPartnerDealers() async {
    setState(() {
      _isLoadingDealers = true;
    });

    try {
      final dealerProvider = Provider.of<DealerProvider>(context, listen: false);
      final allDealers = await dealerProvider.getAllDealers();
      
      // Remove duplicates based on email
      final Map<String, Map<String, dynamic>> uniqueDealers = {};
      for (var dealer in allDealers) {
        final key = dealer['email'] ?? dealer['name'];
        if (!uniqueDealers.containsKey(key)) {
          uniqueDealers[key] = dealer;
        }
      }
      
      _partnerDealers = uniqueDealers.values.toList();
      print("✅ Loaded ${_partnerDealers.length} unique partner dealers");
    } catch (e) {
      print("❌ Error loading partner dealers: $e");
    } finally {
      setState(() {
        _isLoadingDealers = false;
      });
    }
  }

  Future<void> _extractDealerWithGemini() async {
    if (widget.contractData == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final contractText = widget.contractData!.extractedText;
      
      if (contractText.isNotEmpty) {
        final dealerInfo = await GeminiService.extractDealerInfo(contractText);
        
        if (dealerInfo.isNotEmpty) {
          print("=" * 50);
          print("📦 EXTRACTED DEALER INFO:");
          print("Name: ${dealerInfo['dealer_name']}");
          print("Email: ${dealerInfo['dealer_email']}");
          print("Phone: ${dealerInfo['dealer_phone']}");
          print("=" * 50);
          
          // Try to find matching dealer in Firestore
          final dealerProvider = Provider.of<DealerProvider>(context, listen: false);
          String? dealerId;
          
          // First try to find by email (most reliable)
          if (dealerInfo['dealer_email'] != null) {
            dealerId = await dealerProvider.findDealerIdByEmail(dealerInfo['dealer_email']);
            print("🔍 Looking for dealer with email: ${dealerInfo['dealer_email']} -> Found: $dealerId");
          }
          
          // If not found by email, try by name matching
          if (dealerId == null && dealerInfo['dealer_name'] != null) {
            final allDealers = await dealerProvider.getAllDealers();
            final contractName = dealerInfo['dealer_name'].toString().toLowerCase().replaceAll(RegExp(r'\s+'), '');
            
            for (var dealer in allDealers) {
              final dealerName = dealer['name'].toString().toLowerCase().replaceAll(RegExp(r'\s+'), '');
              if (dealerName.contains(contractName) || contractName.contains(dealerName)) {
                dealerId = dealer['id'];
                print("✅ Found dealer by name match: ${dealer['name']} -> $dealerId");
                break;
              }
            }
          }

          setState(() {
            _contractDealer = {
              ...dealerInfo,
              'id': dealerId,
            };
          });
          
          print("✅ Dealer extracted: ${dealerInfo['dealer_name']}");
          print("✅ Matching dealer ID: ${dealerId ?? 'Not registered'}");
        }
      }
    } catch (e) {
      print("❌ Error in dealer extraction: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _startChat(BuildContext context, String dealerId, String dealerName) async {
    if (widget.contractData == null) return;

    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    try {
      final vehicleInfo = '${widget.contractData!.vehicleDetails['make'] ?? ''} ${widget.contractData!.vehicleDetails['model'] ?? ''} ${widget.contractData!.vehicleDetails['year'] ?? ''}'.trim();
      
      print("📝 Creating chat with:");
      print("  User ID: ${user.uid}");
      print("  User Name: ${user.displayName ?? user.email?.split('@').first ?? 'User'}");
      print("  Dealer ID: $dealerId");
      print("  Dealer Name: $dealerName");
      print("  Vehicle: $vehicleInfo");
      
      final chatId = await chatProvider.createChat(
        userId: user.uid,
        dealerId: dealerId,
        userName: user.displayName ?? user.email?.split('@').first ?? 'User',
        dealerName: dealerName,
        vehicleInfo: vehicleInfo.isEmpty ? 'vehicle' : vehicleInfo,
        contractId: widget.contractData!.id,
      );

      print("✅ Chat created with ID: $chatId");

      if (!mounted) return;
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            chatId: chatId,
            dealerId: dealerId,
            dealerName: dealerName,
            contractData: widget.contractData,
          ),
        ),
      );
    } catch (e) {
      print("❌ Error starting chat: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting chat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.contractData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Connect with Dealers')),
        body: const Center(child: Text('No contract selected.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect with Dealers'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading || _isLoadingDealers
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading dealers...'),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Selected contract info
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Selected Contract', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(widget.contractData!.fileName, style: const TextStyle(fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.contractData!.vehicleDetails['make'] ?? ''} ${widget.contractData!.vehicleDetails['model'] ?? ''} ${widget.contractData!.vehicleDetails['year'] ?? ''}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Contract Dealer Section
                if (_contractDealer != null) ...[
                  Row(
                    children: [
                      Icon(Icons.business, color: Colors.green.shade700, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Dealer from Contract',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green.shade700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  
                  // Show contract dealer with appropriate action
                  if (_contractDealer!['id'] != null)
                    _buildDealerCard(
                      context,
                      dealerId: _contractDealer!['id'],
                      name: _contractDealer!['dealer_name'] ?? 'Unknown Dealer',
                      dealership: _contractDealer!['dealer_name'] ?? '',
                      contactPerson: _contractDealer!['contact_person'],
                      phone: _contractDealer!['dealer_phone'] ?? 'Phone not specified',
                      email: _contractDealer!['dealer_email'] ?? 'Email not specified',
                      address: _contractDealer!['dealer_address'] ?? 'Address not specified',
                      license: _contractDealer!['dealer_license'],
                      fromContract: true,
                    )
                  else
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: Colors.orange.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _contractDealer!['dealer_name'] ?? 'Unknown Dealer',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'This dealer is not registered in our system. You can still connect with our partner dealers below.',
                              style: TextStyle(color: Colors.orange.shade700),
                            ),
                            if (_contractDealer!['dealer_email'] != null) ...[
                              const SizedBox(height: 8),
                              Text('Email: ${_contractDealer!['dealer_email']}'),
                            ],
                            if (_contractDealer!['dealer_phone'] != null) ...[
                              const SizedBox(height: 4),
                              Text('Phone: ${_contractDealer!['dealer_phone']}'),
                            ],
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 20),
                ],
                
                // Partner Dealers Section
                Row(
                  children: [
                    Icon(Icons.people, color: Colors.blue.shade700, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Partner Dealers',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                
                // Partner dealers list
                if (_partnerDealers.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No partner dealers available'),
                    ),
                  )
                else
                  ..._partnerDealers.map((dealer) => _buildPartnerDealerCard(
                    context,
                    dealerId: dealer['id'],
                    name: dealer['name'],
                    dealership: dealer['dealershipName'],
                    specialization: dealer['specialization'],
                    phone: dealer['phone'],
                    email: dealer['email'],
                  )).toList(),
              ],
            ),
    );
  }

  Widget _buildDealerCard(
    BuildContext context, {
    required String dealerId,
    required String name,
    required String dealership,
    String? contactPerson,
    required String phone,
    required String email,
    required String address,
    String? license,
    bool fromContract = false,
  }) {
    // Create avatar from name
    String avatar = '';
    if (name.isNotEmpty) {
      final nameParts = name.split(' ');
      if (nameParts.length > 1) {
        avatar = (nameParts[0][0] + (nameParts[1].isNotEmpty ? nameParts[1][0] : '')).toUpperCase();
      } else {
        avatar = name.substring(0, 1).toUpperCase();
        if (name.length > 1) avatar += name.substring(1, 2).toUpperCase();
      }
    } else {
      avatar = 'D';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: fromContract
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade400, width: 2),
              )
            : null,
        child: InkWell(
          onTap: () => _startChat(context, dealerId, name),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: fromContract ? const EdgeInsets.all(2) : null,
                      decoration: fromContract
                          ? BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.green.shade400, width: 2),
                            )
                          : null,
                      child: CircleAvatar(
                        backgroundColor: Colors.green.shade100,
                        radius: 28,
                        child: Text(
                          avatar,
                          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ),
                              if (fromContract) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'FROM CONTRACT',
                                    style: TextStyle(fontSize: 8, color: Colors.green, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(dealership, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          if (contactPerson != null) ...[
                            const SizedBox(height: 2),
                            Text('Contact: $contactPerson', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.phone, color: Colors.green.shade700, size: 14),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              phone,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.email, color: Colors.blue.shade700, size: 14),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              email,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                            ),
                          ),
                        ],
                      ),
                      if (address != 'Address not specified') ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.location_on, color: Colors.red.shade400, size: 14),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                address,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (license != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.badge, color: Colors.purple.shade400, size: 14),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'License: $license',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                
                const SizedBox(height: 12),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _startChat(context, dealerId, name),
                    icon: const Icon(Icons.chat, size: 18),
                    label: const Text('Chat with Dealer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPartnerDealerCard(
    BuildContext context, {
    required String dealerId,
    required String name,
    required String dealership,
    String? specialization,
    required String phone,
    required String email,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _startChat(context, dealerId, name),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.blue.shade100,
                radius: 24,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'D',
                  style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(dealership, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                    if (specialization != null) ...[
                      const SizedBox(height: 2),
                      Text(specialization, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: const [
                        Icon(Icons.star, color: Colors.amber, size: 14),
                        SizedBox(width: 2),
                        Text('4.8', style: TextStyle(fontSize: 11)),
                        SizedBox(width: 8),
                        Icon(Icons.thumb_up, color: Colors.blue, size: 12),
                        SizedBox(width: 2),
                        Text('120+', style: TextStyle(fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}