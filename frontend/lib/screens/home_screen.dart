import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state_provider.dart';
import '../providers/contract_provider.dart';
import '../models/contract_model.dart';
import 'upload_screen.dart';
import 'profile_screen.dart';
import 'contract_history_screen.dart';
import 'chatbot_screen.dart';
import 'dealer_connect_screen.dart';
import 'contract_compare_screen.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/recent_contracts_list.dart';
import '../widgets/contract_term_card.dart';
import '../widgets/loading_indicator.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const ContractHistoryScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF1E3C72),
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history),
              label: 'History',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _showQuickActions(BuildContext context, ContractProvider provider) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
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
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            
            // Connect with Dealers
            _buildActionTile(
              icon: Icons.business_center,
              title: 'Connect with Dealers',
              subtitle: 'Chat with dealers about your contract',
              color: Colors.green,
              onTap: () {
                Navigator.pop(context);
                _navigateToDealerConnect(context, provider);
              },
            ),
            
            // Compare Contracts
            _buildActionTile(
              icon: Icons.compare_arrows,
              title: 'Compare Contracts',
              subtitle: 'Compare multiple contracts side by side',
              color: Colors.orange,
              onTap: () {
                Navigator.pop(context);
                _navigateToCompareContracts(context, provider);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToDealerConnect(BuildContext context, ContractProvider provider) {
    if (provider.userContracts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No contracts available. Please upload a contract first.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    ContractModel contractToUse = provider.currentContract ?? provider.userContracts.first;
    provider.setCurrentContract(contractToUse);
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DealerConnectScreen(
          contractData: contractToUse,
        ),
      ),
    );
  }

  void _navigateToCompareContracts(BuildContext context, ContractProvider provider) {
    if (provider.userContracts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Need at least 2 contracts to compare'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ContractCompareScreen(
          contracts: provider.userContracts,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppStateProvider>(context);
    final contractProvider = Provider.of<ContractProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Need Help?'),
                  content: const Text(
                    'Upload a car contract to get AI-powered analysis.\n\n'
                    'Our system extracts:\n'
                    '• Interest rate / APR\n'
                    '• Lease term duration\n'
                    '• Monthly payment\n'
                    '• Down payment\n'
                    '• Residual value\n'
                    '• Mileage allowance\n'
                    '• Early termination clause\n'
                    '• Purchase option\n'
                    '• Maintenance responsibilities\n'
                    '• Warranty & insurance\n'
                    '• Penalty clauses'
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Got it'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await contractProvider.loadUserContracts();
        },
        child: contractProvider.isLoading
            ? const Center(
                child: LoadingIndicator(
                  message: 'Loading your contracts...',
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E3C72), Color(0xFF2A5298)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundColor: Colors.white,
                                child: Text(
                                  appState.user?.displayName?[0].toUpperCase() ?? 'U',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E3C72),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome back,',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.8),
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      appState.user?.displayName ?? 'User',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Ready to analyze your next car contract?',
                            style: TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const UploadScreen(),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: const Color(0xFF1E3C72),
                                    padding: const EdgeInsets.symmetric(vertical: 15),
                                  ),
                                  child: const Text('UPLOAD NEW CONTRACT'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.more_vert, color: Colors.white),
                                  onPressed: () => _showQuickActions(context, contractProvider),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    // Quick Stats
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.2,
                      children: [
                        _buildEnhancedStatCard(
                          title: 'Total Contracts',
                          value: contractProvider.userContracts.length.toString(),
                          icon: Icons.description,
                          color: Colors.blue,
                          onTap: () {
                            final homeState = context.findAncestorStateOfType<_HomeScreenState>();
                            homeState?.setState(() {
                              homeState._selectedIndex = 1;
                            });
                          },
                        ),
                        _buildEnhancedStatCard(
                          title: 'Avg Fairness',
                          value: contractProvider.userContracts.isEmpty 
                              ? '0%' 
                              : '${(contractProvider.userContracts.map((c) => c.fairnessScore).reduce((a, b) => a + b) / contractProvider.userContracts.length).toStringAsFixed(0)}%',
                          icon: Icons.score,
                          color: Colors.green,
                          onTap: null,
                        ),
                        _buildEnhancedStatCard(
                          title: 'Red Flags',
                          value: contractProvider.userContracts
                              .expand((c) => c.redFlags)
                              .length
                              .toString(),
                          icon: Icons.warning,
                          color: Colors.orange,
                          onTap: null,
                        ),
                        _buildEnhancedStatCard(
                          title: 'Saved',
                          value: contractProvider.userContracts
                              .where((c) => c.isFavorite)
                              .length
                              .toString(),
                          icon: Icons.favorite,
                          color: Colors.red,
                          onTap: null,
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // Quick Actions Row - Now includes both Dealer Connect and Compare
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    
                    Row(
                      children: [
                        Expanded(
                          child: _buildQuickActionCard(
                            icon: Icons.business_center,
                            label: 'Connect with Dealers',
                            color: Colors.green,
                            onTap: () {
                              _navigateToDealerConnect(context, contractProvider);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildQuickActionCard(
                            icon: Icons.compare_arrows,
                            label: 'Compare Contracts',
                            color: Colors.orange,
                            onTap: () {
                              _navigateToCompareContracts(context, contractProvider);
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    // Recent Contracts Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Contracts',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final homeState = context.findAncestorStateOfType<_HomeScreenState>();
                            homeState?.setState(() {
                              homeState._selectedIndex = 1;
                            });
                          },
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    
                    // Recent Contracts List
                    contractProvider.userContracts.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.inbox, size: 48, color: Colors.grey.shade400),
                                const SizedBox(height: 16),
                                Text(
                                  'No contracts yet',
                                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Upload your first contract to get started',
                                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : RecentContractsList(
                            contracts: contractProvider.userContracts.take(3).toList(),
                            onContractTap: (contract) {
                              contractProvider.setCurrentContract(contract);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatbotScreen(
                                    contract: contract,
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildEnhancedStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(0.1),
              color.withOpacity(0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                if (onTap != null)
                  Icon(
                    Icons.arrow_forward_ios,
                    color: color,
                    size: 16,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}