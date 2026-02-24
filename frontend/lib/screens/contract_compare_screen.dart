import 'package:flutter/material.dart';
import '../models/contract_model.dart';

class ContractCompareScreen extends StatefulWidget {
  final List<ContractModel> contracts;

  const ContractCompareScreen({super.key, required this.contracts});

  @override
  State<ContractCompareScreen> createState() => _ContractCompareScreenState();
}

class _ContractCompareScreenState extends State<ContractCompareScreen> {
  List<bool> _selectedContracts = [];
  List<String> _compareFields = [
    'Monthly Payment',
    'Interest Rate',
    'Lease Term',
    'Down Payment',
    'Mileage',
    'Fairness Score',
    'Red Flags',
  ];

  @override
  void initState() {
    super.initState();
    _selectedContracts = List.generate(widget.contracts.length, (index) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare Contracts'),
        actions: [
          if (_selectedContracts.where((s) => s).length >= 2)
            TextButton(
              onPressed: _showComparison,
              child: const Text(
                'COMPARE',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Selection Header
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Select 2 or more contracts to compare',
                    style: TextStyle(color: Colors.blue.shade700),
                  ),
                ),
                Text(
                  '${_selectedContracts.where((s) => s).length} selected',
                  style: TextStyle(
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Contract Selection List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.contracts.length,
              itemBuilder: (context, index) {
                final contract = widget.contracts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: CheckboxListTile(
                    value: _selectedContracts[index],
                    onChanged: (value) {
                      setState(() {
                        _selectedContracts[index] = value ?? false;
                      });
                    },
                    title: Text(contract.fileName),
                    subtitle: Text(
                      'Uploaded: ${contract.uploadedAt.toString().split(' ')[0]}',
                    ),
                    secondary: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _getScoreColor(contract.fairnessScore).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '${contract.fairnessScore}%',
                          style: TextStyle(
                            color: _getScoreColor(contract.fairnessScore),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showComparison() {
    List<ContractModel> selected = [];
    for (int i = 0; i < widget.contracts.length; i++) {
      if (_selectedContracts[i]) {
        selected.add(widget.contracts[i]);
      }
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComparisonResultsScreen(
          contracts: selected,
          fields: _compareFields,
        ),
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }
}

// Comparison Results Screen
class ComparisonResultsScreen extends StatelessWidget {
  final List<ContractModel> contracts;
  final List<String> fields;

  const ComparisonResultsScreen({
    super.key,
    required this.contracts,
    required this.fields,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comparison Results'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header row with contract names
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Expanded(
                      flex: 2,
                      child: Text(
                        'Field',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    ...contracts.map((contract) => Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _getScoreColor(contract.fairnessScore),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${contract.fairnessScore}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _truncateFileName(contract.fileName),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    )),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Comparison rows for each field
            ...fields.map((field) => _buildComparisonRow(field)),
            
            const SizedBox(height: 16),
            
            // Recommendation Section
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🏆 Recommendation',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_generateRecommendation()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonRow(String field) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                field,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            ...contracts.map((contract) => Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getFieldColor(field, contract),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _getFieldValue(field, contract),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _getFieldTextColor(field, contract),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  String _getFieldValue(String field, ContractModel contract) {
    switch (field) {
      case 'Monthly Payment':
        return contract.slaData['monthly_payment'] ?? 'N/A';
      case 'Interest Rate':
        return contract.slaData['interest_rate_or_apr'] ?? 'N/A';
      case 'Lease Term':
        return contract.slaData['lease_term_duration'] ?? 'N/A';
      case 'Down Payment':
        return contract.slaData['down_payment'] ?? 'N/A';
      case 'Mileage':
        return contract.slaData['mileage_allowance'] ?? 'N/A';
      case 'Fairness Score':
        return '${contract.fairnessScore}%';
      case 'Red Flags':
        return '${contract.redFlags.length}';
      default:
        return 'N/A';
    }
  }

  Color _getFieldColor(String field, ContractModel contract) {
    if (field == 'Fairness Score') {
      return _getScoreColor(contract.fairnessScore).withOpacity(0.2);
    }
    if (field == 'Red Flags') {
      return contract.redFlags.isEmpty ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2);
    }
    return Colors.grey.shade100;
  }

  Color _getFieldTextColor(String field, ContractModel contract) {
    if (field == 'Fairness Score') {
      return _getScoreColor(contract.fairnessScore);
    }
    if (field == 'Red Flags') {
      return contract.redFlags.isEmpty ? Colors.green : Colors.red;
    }
    return Colors.black87;
  }

  String _generateRecommendation() {
    ContractModel? bestContract;
    int bestScore = -1;
    
    for (var contract in contracts) {
      if (contract.fairnessScore > bestScore) {
        bestScore = contract.fairnessScore;
        bestContract = contract;
      }
    }
    
    if (bestContract != null) {
      return 'Based on the comparison, "${bestContract.fileName}" has the highest fairness score (${bestContract.fairnessScore}%) and appears to be the best option. However, please review the red flags and specific terms that matter most to you.';
    }
    
    return 'Compare the terms above to find the best contract for your needs.';
  }

  String _truncateFileName(String fileName) {
    if (fileName.length <= 15) return fileName;
    return '${fileName.substring(0, 12)}...';
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }
}