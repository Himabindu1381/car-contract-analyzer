import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/contract_provider.dart';
import 'contract_detail_screen.dart';
import '../widgets/contract_card.dart';

class ContractHistoryScreen extends StatefulWidget {
  const ContractHistoryScreen({super.key});

  @override
  State<ContractHistoryScreen> createState() => _ContractHistoryScreenState();
}

class _ContractHistoryScreenState extends State<ContractHistoryScreen> {
  String _searchQuery = '';
  String _filterBy = 'All';
  final List<String> _filterOptions = ['All', 'Fair', 'Moderate Risk', 'High Risk', 'Unfair'];

  @override
  Widget build(BuildContext context) {
    final contractProvider = Provider.of<ContractProvider>(context);

    // Filter contracts based on search and filter
    var filteredContracts = contractProvider.userContracts.where((contract) {
      final matchesSearch = _searchQuery.isEmpty ||
          contract.fileName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (contract.vehicleDetails['make']?.toLowerCase() ?? '').contains(_searchQuery.toLowerCase()) ||
          (contract.vehicleDetails['model']?.toLowerCase() ?? '').contains(_searchQuery.toLowerCase());
      
      final matchesFilter = _filterBy == 'All' || contract.fairnessLevel == _filterBy;
      
      return matchesSearch && matchesFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contract History'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search contracts...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filterOptions.map((filter) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(filter),
                          selected: _filterBy == filter,
                          onSelected: (selected) {
                            setState(() {
                              _filterBy = filter;
                            });
                          },
                          backgroundColor: Colors.white,
                          selectedColor: const Color(0xFF1E3C72),
                          labelStyle: TextStyle(
                            color: _filterBy == filter ? Colors.white : Colors.black,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: contractProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : filteredContracts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isEmpty
                            ? 'No contracts uploaded yet'
                            : 'No contracts match your search',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_searchQuery.isEmpty)
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text('Upload Your First Contract'),
                        ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredContracts.length,
                  itemBuilder: (context, index) {
                    final contract = filteredContracts[index];
                    return ContractCard(
                      contract: contract,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ContractDetailScreen(contract: contract),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}