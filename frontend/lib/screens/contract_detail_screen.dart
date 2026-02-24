import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/contract_model.dart';
import 'chatbot_screen.dart';
import 'dealer_connect_screen.dart';
import '../widgets/fairness_gauge.dart';
import '../widgets/contract_term_card.dart';
import '../services/price_service.dart';
import '../services/vin_service.dart';

class ContractDetailScreen extends StatefulWidget {
  final ContractModel contract;

  const ContractDetailScreen({super.key, required this.contract});

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic> _enhancedVehicleDetails = {};
  bool _isLoadingVin = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    print("📋 ContractDetailScreen initialized with:");
    print("  • File: ${widget.contract.fileName}");
    print("  • Fairness: ${widget.contract.fairnessScore}");
    print("  • Monthly: ${widget.contract.slaData['monthly_payment']}");
    print("  • Interest: ${widget.contract.slaData['interest_rate_or_apr']}");
    print("  • Term: ${widget.contract.slaData['lease_term_duration']}");
    
    _fetchEnhancedVinDetails();
  }

  Future<void> _fetchEnhancedVinDetails() async {
    if (widget.contract.vin.isEmpty || widget.contract.vin.length != 17) {
      return;
    }

    setState(() {
      _isLoadingVin = true;
    });

    try {
      final details = await VinService.getVehicleDetails(widget.contract.vin);
      if (details.isNotEmpty) {
        setState(() {
          _enhancedVehicleDetails = details;
        });
        print("✅ Enhanced VIN details loaded: ${details['make']} ${details['model']}");
      }
    } catch (e) {
      print("❌ Error fetching enhanced VIN details: $e");
    } finally {
      setState(() {
        _isLoadingVin = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.contract.fileName),
        actions: [
          IconButton(
            icon: Icon(
              widget.contract.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: widget.contract.isFavorite ? Colors.red : null,
            ),
            onPressed: () {
              setState(() {
                widget.contract.isFavorite = !widget.contract.isFavorite;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {},
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.dashboard)),
            Tab(text: 'Terms', icon: Icon(Icons.description)),
            Tab(text: 'Vehicle', icon: Icon(Icons.directions_car)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildTermsTab(),
          _buildVehicleTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => _buildActionSheet(),
          );
        },
        icon: const Icon(Icons.auto_awesome),
        label: const Text('AI Assistant'),
        backgroundColor: const Color(0xFF1E3C72),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: FairnessGauge(
              score: widget.contract.fairnessScore,
              level: widget.contract.fairnessLevel,
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'Key Terms',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildKeyTermTile(
                'Monthly Payment',
                widget.contract.slaData['monthly_payment'] ?? 'N/A',
                Icons.attach_money,
                Colors.green,
              ),
              _buildKeyTermTile(
                'Term',
                widget.contract.slaData['lease_term_duration'] ?? 'N/A',
                Icons.calendar_today,
                Colors.blue,
              ),
              _buildKeyTermTile(
                'Interest Rate',
                widget.contract.slaData['interest_rate_or_apr'] ?? 'N/A',
                Icons.percent,
                Colors.orange,
              ),
              _buildKeyTermTile(
                'Mileage',
                widget.contract.slaData['mileage_allowance'] ?? 'N/A',
                Icons.speed,
                Colors.purple,
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (widget.contract.redFlags.isNotEmpty) ...[
            const Text(
              '⚠️ Red Flags',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            ...widget.contract.redFlags.map((flag) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red),
                  const SizedBox(width: 12),
                  Expanded(child: Text(flag)),
                ],
              ),
            )),
          ],

          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.access_time, color: Colors.grey),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Uploaded on',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    Text(
                      DateFormat('MMM dd, yyyy • hh:mm a').format(widget.contract.uploadedAt),
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyTermTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildTermsTab() {
    final slaData = widget.contract.slaData;
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ContractTermCard(
          title: 'Financial Terms',
          icon: Icons.attach_money,
          color: Colors.green,
          terms: {
            'Monthly Payment': slaData['monthly_payment'],
            'Down Payment': slaData['down_payment'],
            'Residual Value': slaData['residual_value'],
            'Security Deposit': slaData['security_deposit'],
          },
        ),
        ContractTermCard(
          title: 'Lease Terms',
          icon: Icons.calendar_today,
          color: Colors.blue,
          terms: {
            'Lease Duration': slaData['lease_term_duration'],
            'Mileage Allowance': slaData['mileage_allowance'],
            'Overage Charges': slaData['overage_charges'],
          },
        ),
        ContractTermCard(
          title: 'Rates & Fees',
          icon: Icons.percent,
          color: Colors.orange,
          terms: {
            'Interest Rate/APR': slaData['interest_rate_or_apr'],
            'Late Fee': slaData['penalties_or_late_fee_clauses'],
            'Early Termination': slaData['early_termination_clause'],
          },
        ),
        ContractTermCard(
          title: 'Coverage',
          icon: Icons.security,
          color: Colors.purple,
          terms: {
            'Maintenance': slaData['maintenance_responsibilities'],
            'Warranty': slaData['warranty_coverage'],
            'Insurance': slaData['insurance_coverage'],
          },
        ),
      ],
    );
  }

  Widget _buildVehicleTab() {
    final vehicle = _enhancedVehicleDetails.isNotEmpty 
        ? _enhancedVehicleDetails 
        : widget.contract.vehicleDetails;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E3C72), Color(0xFF2A5298)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.directions_car,
                  size: 60,
                  color: Colors.white,
                ),
                const SizedBox(height: 10),
                Text(
                  '${vehicle['make'] ?? ''} ${vehicle['model'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  vehicle['year'] ?? '',
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white70,
                  ),
                ),
                if (vehicle.containsKey('source'))
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Source: ${vehicle['source']}',
                      style: const TextStyle(fontSize: 10, color: Colors.white70),
                    ),
                  ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),

          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildVehicleInfoRow('VIN', widget.contract.vin),
                  const Divider(),
                  _buildVehicleInfoRow('Vehicle Type', vehicle['vehicle_type']),
                  const Divider(),
                  _buildVehicleInfoRow('Fuel Type', vehicle['fuel_type']),
                  const Divider(),
                  _buildVehicleInfoRow('Engine', vehicle['engine']),
                  const Divider(),
                  _buildVehicleInfoRow('Drive Type', vehicle['drive_type']),
                  const Divider(),
                  _buildVehicleInfoRow('Manufacturer', vehicle['manufacturer']),
                  const Divider(),
                  _buildVehicleInfoRow('Plant Country', vehicle['plant_country']),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          _buildMarketPriceCard(vehicle),
        ],
      ),
    );
  }

  Widget _buildMarketPriceCard(Map<String, dynamic> vehicle) {
    final String make = vehicle['make'] ?? '';
    final String model = vehicle['model'] ?? '';
    final int year = int.tryParse(vehicle['year'] ?? '0') ?? DateTime.now().year;
    
    if (make.isEmpty || model.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(Icons.info_outline, color: Colors.grey.shade400, size: 40),
              const SizedBox(height: 8),
              Text(
                'No vehicle details available',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 4),
              Text(
                'Using VIN ${widget.contract.vin} to fetch details...',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    
    return FutureBuilder<Map<String, dynamic>>(
      key: ValueKey('$make-$model-$year'),
      future: PriceService.getMarketPrice(
        make: make,
        model: model,
        year: year,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Calculating market price...'),
                  ],
                ),
              ),
            ),
          );
        }
        
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 40),
                  const SizedBox(height: 8),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            ),
          );
        }
        
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          final priceData = snapshot.data!;
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.trending_up, color: Colors.green),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Market Price Estimate',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (priceData.containsKey('source'))
                              Text(
                                'Source: ${priceData['source']}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  _buildPriceRow('Estimated Value', priceData['estimated_price'] ?? 'N/A'),
                  const Divider(),
                  
                  _buildPriceRow('Price Range', priceData['price_range'] ?? 'N/A'),
                  const Divider(),
                  
                  _buildPriceRow('Condition', priceData['condition'] ?? 'N/A'),
                  const Divider(),
                  
                  _buildPriceRow('Market Trend', priceData['market_trend'] ?? 'N/A'),
                  const Divider(),
                  
                  _buildPriceRow('Depreciation', priceData['depreciation_rate'] ?? '15% per year'),
                  
                  if (priceData.containsKey('note'))
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.blue, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                priceData['note'],
                                style: TextStyle(
                                  color: Colors.blue.shade700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildPriceRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleInfoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value?.isNotEmpty == true ? value! : 'N/A',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSheet() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'What would you like to do?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chat, color: Colors.blue),
            ),
            title: const Text('Ask AI Assistant'),
            subtitle: const Text('Get insights about your contract'),
            onTap: () {
              Navigator.pop(context);
              
              print("🚀 SENDING TO CHATBOT:");
              print("📊 Fairness Score: ${widget.contract.fairnessScore}");
              print("📋 Monthly Payment: ${widget.contract.slaData['monthly_payment']}");
              print("📋 Interest Rate: ${widget.contract.slaData['interest_rate_or_apr']}");
              print("📋 Lease Term: ${widget.contract.slaData['lease_term_duration']}");
              
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatbotScreen(
                    contract: widget.contract,
                  ),
                ),
              );
            },
          ),
          
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chat_bubble, color: Colors.green),
            ),
            title: const Text('Connect with Dealers'),
            subtitle: const Text('Chat with dealer about this contract'),
            onTap: () {
              Navigator.pop(context);
              _openDealerChat(context);
            },
          ),
          
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.trending_up, color: Colors.purple),
            ),
            title: const Text('Check Market Price'),
            subtitle: const Text('See current market value'),
            onTap: () {
              Navigator.pop(context);
              _tabController.animateTo(2);
            },
          ),
        ],
      ),
    );
  }

  void _openDealerChat(BuildContext context) {
    final vehicle = widget.contract.vehicleDetails;
    final make = vehicle['make'] ?? 'Unknown';
    final model = vehicle['model'] ?? 'Unknown';
    final year = vehicle['year'] ?? 'Unknown';
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chat, color: Colors.green),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Chat with Dealer',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.directions_car, color: Colors.grey.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$make $model $year',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      _buildDealerMessage(
                        'Hi! I\'m interested in this $make $model. Can you provide more details?',
                        isUser: true,
                      ),
                      _buildDealerMessage(
                        'Hello! Thank you for your interest. The $make $model $year is available. Would you like to schedule a test drive?',
                        isUser: false,
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Type your message...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: Colors.green,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Message sent to dealer'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDealerMessage(String message, {required bool isUser}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            const CircleAvatar(
              backgroundColor: Colors.green,
              radius: 16,
              child: Icon(Icons.business, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isUser ? Colors.blue.shade50 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(message),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            const CircleAvatar(
              backgroundColor: Colors.blue,
              radius: 16,
              child: Icon(Icons.person, color: Colors.white, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}