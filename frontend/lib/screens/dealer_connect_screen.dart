import 'package:flutter/material.dart';
import '../models/contract_model.dart';
import 'dealer_chat_screen.dart';

class DealerConnectScreen extends StatelessWidget {
  final ContractModel? contractData;

  const DealerConnectScreen({super.key, this.contractData});

  @override
  Widget build(BuildContext context) {
    print("🔍 DealerConnectScreen built with contract: ${contractData?.fileName ?? 'No contract'}");

    // If no contract, show error
    if (contractData == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Connect with Dealers'),
        ),
        body: const Center(
          child: Text('No contract selected. Please go back and select a contract.'),
        ),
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Selected contract info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selected Contract',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    contractData!.fileName,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${contractData!.vehicleDetails['make'] ?? ''} ${contractData!.vehicleDetails['model'] ?? ''} ${contractData!.vehicleDetails['year'] ?? ''}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 20),
          
          const Text(
            'Available Dealers',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          
          const SizedBox(height: 10),
          
          // Dealer 1 - Prestige Auto Leasing (from contract)
          _buildDealerCard(
            context,
            name: 'Rajesh Sharma',
            dealership: 'Prestige Auto Leasing',
            rating: 4.8,
            distance: '2.5 km',
            phone: '+91 98765 43210',
            avatar: 'RS',
            color: Colors.green,
            fromContract: true,
          ),
          
          // Dealer 2
          _buildDealerCard(
            context,
            name: 'Priya Patel',
            dealership: 'City Motors',
            rating: 4.6,
            distance: '3.8 km',
            phone: '+91 98765 43211',
            avatar: 'PP',
            color: Colors.blue,
          ),
          
          // Dealer 3
          _buildDealerCard(
            context,
            name: 'Amit Kumar',
            dealership: 'Sunset Chevrolet',
            rating: 4.7,
            distance: '5.2 km',
            phone: '+91 98765 43212',
            avatar: 'AK',
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildDealerCard(
    BuildContext context, {
    required String name,
    required String dealership,
    required double rating,
    required String distance,
    required String phone,
    required String avatar,
    required Color color,
    bool fromContract = false,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          print("👆 Tapped on dealer: $name");
          print("📄 Navigating with contract: ${contractData!.fileName}");
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DealerChatScreen(
                contract: contractData!,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withOpacity(0.2),
                    radius: 30,
                    child: Text(
                      avatar,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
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
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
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
                                child: Text(
                                  'FROM CONTRACT',
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dealership,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    rating.toString(),
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.location_on, color: Colors.grey, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    distance,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.phone,
                    label: 'Call',
                    color: Colors.green,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Calling $name...'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.chat,
                    label: 'Chat',
                    color: Colors.blue,
                    onTap: () {
                      print("👆 Chat button tapped for $name");
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DealerChatScreen(
                            contract: contractData!,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.calendar_today,
                    label: 'Schedule',
                    color: Colors.orange,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Schedule with $name'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}