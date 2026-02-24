import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/ai_integration.dart';
import '../models/contract_model.dart';

class ChatbotScreen extends StatefulWidget {
  final Map<String, dynamic>? contractData;
  final ContractModel? contract;
  
  const ChatbotScreen({super.key, this.contractData, this.contract});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with TickerProviderStateMixin {
  final List<Map<String, dynamic>> _messages = [];
  final List<Map<String, dynamic>> _chatHistory = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  Map<String, dynamic>? _contractData;
  bool _hasContract = false;
  late AnimationController _loadingController;
  int _retryCount = 0;

  @override
  void initState() {
    super.initState();
    
    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    
    _loadContractData();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendWelcomeMessage();
    });
  }

  void _loadContractData() {
    print("=" * 50);
    print("🤖 CHATBOT INITIALIZED");
    print("widget.contract is null? ${widget.contract == null}");
    print("widget.contractData is null? ${widget.contractData == null}");
    
    // Try to get data from contract object first
    if (widget.contract != null) {
      print("✅ Using contract object");
      
      // CRITICAL: Include the extracted text from the contract
      _contractData = {
        'id': widget.contract!.id,
        'fileName': widget.contract!.fileName,
        'fairness_score': widget.contract!.fairnessScore,
        'fairness_level': widget.contract!.fairnessLevel,
        'vin': widget.contract!.vin,
        'sla_data': Map.from(widget.contract!.slaData),
        'red_flags': List.from(widget.contract!.redFlags),
        'vehicle_details': Map.from(widget.contract!.vehicleDetails),
        'extracted_text': widget.contract!.extractedText, // CRITICAL: Include full extracted text
      };
      
      _hasContract = true;
      
      print("📊 Contract Data Loaded from object:");
      print("  • Fairness: ${_contractData!['fairness_score']}");
      print("  • Level: ${_contractData!['fairness_level']}");
      print("  • Extracted Text Length: ${widget.contract!.extractedText.length} chars");
      
      if (_contractData!['sla_data'] != null) {
        final sla = _contractData!['sla_data'] as Map;
        print("  📋 SLA Data:");
        sla.forEach((key, value) {
          print("    • $key: $value");
        });
      }
    }
    // Try to get data from contractData map
    else if (widget.contractData != null) {
      print("✅ Using contractData map");
      
      _contractData = Map.from(widget.contractData!);
      if (_contractData!['sla_data'] != null) {
        _contractData!['sla_data'] = Map.from(_contractData!['sla_data'] as Map);
      }
      if (_contractData!['red_flags'] != null) {
        _contractData!['red_flags'] = List.from(_contractData!['red_flags'] as List);
      }
      if (_contractData!['vehicle_details'] != null) {
        _contractData!['vehicle_details'] = Map.from(_contractData!['vehicle_details'] as Map);
      }
      
      // Ensure extracted text is included
      if (_contractData!['extracted_text'] == null) {
        // Try alternative keys for extracted text
        _contractData!['extracted_text'] = 
            _contractData!['extractedText'] ?? 
            _contractData!['full_extracted_text'] ?? 
            _contractData!['extracted_text_preview'] ?? 
            '';
      }
      
      _hasContract = true;
      
      print("📊 Contract Data Loaded from map:");
      print("  • Fairness: ${_contractData!['fairness_score']}");
      print("  • Level: ${_contractData!['fairness_level']}");
      print("  • Extracted Text Length: ${_contractData!['extracted_text']?.length ?? 0} chars");
    } else {
      print("❌ No contract data received!");
      _hasContract = false;
    }
    
    print("=" * 50);
  }

  @override
  void dispose() {
    _loadingController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _getSafeValue(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    String str = value.toString().trim();
    if (str.isEmpty || str.toLowerCase() == 'null' || str.toLowerCase() == 'none') {
      return defaultValue;
    }
    return str;
  }

  String _formatContractSummary() {
    if (!_hasContract || _contractData == null) {
      return "No contract data available";
    }
    
    final slaData = _contractData!['sla_data'] as Map? ?? {};
    final fairnessScore = _contractData!['fairness_score'] ?? 0;
    final fairnessLevel = _contractData!['fairness_level'] ?? 'Unknown';
    final redFlags = _contractData!['red_flags'] as List? ?? [];
    final vin = _contractData!['vin'] ?? '';
    
    String summary = "📋 **CONTRACT SUMMARY**\n\n";
    summary += "**Fairness Score:** $fairnessScore% ($fairnessLevel)\n";
    
    if (vin.isNotEmpty && vin != 'CARLEASEAGREEMENT') {
      summary += "**VIN:** $vin\n";
    }
    
    summary += "\n**Key Terms:**\n";
    
    final monthlyPayment = _getSafeValue(slaData['monthly_payment'], 'Not specified');
    final interestRate = _getSafeValue(slaData['interest_rate_or_apr'], 'Not specified');
    final leaseTerm = _getSafeValue(slaData['lease_term_duration'], 'Not specified');
    final downPayment = _getSafeValue(slaData['down_payment'], 'Not specified');
    final mileageAllowance = _getSafeValue(slaData['mileage_allowance'], 'Not specified');
    final gracePeriod = _getSafeValue(slaData['grace_period'], 'Not specified');
    final lateFees = _getSafeValue(slaData['penalties_or_late_fee_clauses'], 'Not specified');
    final residualValue = _getSafeValue(slaData['residual_value'], 'Not specified');
    
    summary += "• 💰 Monthly Payment: **${monthlyPayment != 'Not specified' ? monthlyPayment : '❌ Missing'}**\n";
    summary += "• 📈 Interest Rate: **${interestRate != 'Not specified' ? interestRate : '❌ Missing'}**\n";
    summary += "• ⏱️ Lease Term: **${leaseTerm != 'Not specified' ? leaseTerm : '❌ Missing'}**\n";
    summary += "• 💵 Down Payment: **${downPayment != 'Not specified' ? downPayment : '❌ Missing'}**\n";
    summary += "• 🛣️ Mileage: **${mileageAllowance != 'Not specified' ? mileageAllowance : '❌ Missing'}**\n";
    summary += "• ⏳ Grace Period: **${gracePeriod != 'Not specified' ? gracePeriod : '❌ Missing'}**\n";
    summary += "• ⚠️ Late Fees: **${lateFees != 'Not specified' ? lateFees : '❌ Missing'}**\n";
    summary += "• 🏁 Residual Value: **${residualValue != 'Not specified' ? residualValue : '❌ Missing'}**\n";
    
    if (redFlags.isNotEmpty) {
      summary += "\n**⚠️ Red Flags Detected:**\n";
      for (var flag in redFlags) {
        summary += "• $flag\n";
      }
    }
    
    return summary;
  }

  void _sendWelcomeMessage() {
    String welcomeMessage;
    
    if (_hasContract && _contractData != null) {
      final slaData = _contractData!['sla_data'] as Map? ?? {};
      final monthlyPayment = _getSafeValue(slaData['monthly_payment'], 'Not specified');
      final interestRate = _getSafeValue(slaData['interest_rate_or_apr'], 'Not specified');
      final leaseTerm = _getSafeValue(slaData['lease_term_duration'], 'Not specified');
      final fairnessScore = _contractData!['fairness_score'] ?? 0;
      
      welcomeMessage = '''
🤖 **AI Car Contract Negotiator**

✅ **Your Contract Has Been Loaded Successfully!**

${_formatContractSummary()}

**How I can help you:**
• Answer specific questions about your contract terms
• Provide negotiation strategies based on your actual numbers
• Explain complex clauses in simple language
• Identify potential issues and red flags

**Try asking me:**
${monthlyPayment != 'Not specified' ? '• "Is my monthly payment of $monthlyPayment fair?"' : '• "What should my monthly payment be?"'}
${interestRate != 'Not specified' ? '• "What does the interest rate of $interestRate mean?"' : '• "What interest rate should I expect?"'}
${leaseTerm != 'Not specified' ? '• "Explain the $leaseTerm lease term"' : '• "What lease term is best?"'}
• "What are the red flags in my contract?"
''';
    } else {
      welcomeMessage = '''
🤖 **AI Car Contract Negotiator**

📄 **No Contract Loaded**

I don't see any contract data. Please go back and:
1. Upload a contract from the home screen
2. Select a contract from your history
3. Then come back to chat with me

**In the meantime, you can ask me general questions about:**
• Car lease vs loan comparisons
• Common negotiation tactics
• Understanding contract terminology
''';
    }

    setState(() {
      _messages.add({
        'isUser': false,
        'text': welcomeMessage,
        'time': DateTime.now(),
      });
    });
    _scrollToBottom();
  }

  Future<void> _handleSubmitted(String text) async {
    if (text.trim().isEmpty) return;
    
    final userMessage = text.trim();
    _textController.clear();
    
    setState(() {
      _messages.add({
        'isUser': true,
        'text': userMessage,
        'time': DateTime.now(),
      });
      _isTyping = true;
    });
    _scrollToBottom();

    _chatHistory.add({
      'role': 'user',
      'content': userMessage,
      'timestamp': DateTime.now().toIso8601String(),
    });

    try {
      String response;
      
      if (_hasContract && _contractData != null) {
        print("=" * 50);
        print("🤖 Calling AI service with message: $userMessage");
        print("📄 Contract data being sent to AI:");
        print("  • Fairness: ${_contractData!['fairness_score']}");
        print("  • Extracted Text Length: ${_contractData!['extracted_text']?.length ?? 0} chars");
        
        if (_contractData!['sla_data'] != null) {
          final sla = _contractData!['sla_data'] as Map;
          print("  • Monthly Payment: ${sla['monthly_payment']}");
          print("  • Interest Rate: ${sla['interest_rate_or_apr']}");
          print("  • Lease Term: ${sla['lease_term_duration']}");
        }
        print("=" * 50);
        
        response = await SimpleAIService.getAIResponse(
          userMessage: userMessage,
          contractData: _contractData,
          chatHistory: _chatHistory,
        );
        print("✅ AI response received");
        
        // Reset retry count on success
        _retryCount = 0;
      } else {
        response = "Please upload a contract first so I can help you analyze it!";
      }
      
      setState(() {
        _messages.add({
          'isUser': false,
          'text': response,
          'time': DateTime.now(),
        });
        _isTyping = false;
      });
      
      _chatHistory.add({
        'role': 'assistant',
        'content': response,
        'timestamp': DateTime.now().toIso8601String(),
      });
      
    } catch (e) {
      print("❌ AI error: $e");
      
      String errorMessage;
      if (e.toString().contains('429')) {
        errorMessage = "⚠️ I'm receiving too many requests right now. Please wait a moment and try again.";
      } else if (e.toString().contains('403')) {
        errorMessage = "⚠️ API key error. Please check your configuration.";
      } else {
        errorMessage = "I'm having trouble connecting to the AI service. Please try again.";
      }
      
      setState(() {
        _messages.add({
          'isUser': false,
          'text': errorMessage,
          'time': DateTime.now(),
        });
        _isTyping = false;
      });
    }
    
    _scrollToBottom();
  }

  void _showContractSummary() {
    if (!_hasContract) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contract Summary'),
        content: SingleChildScrollView(
          child: Text(_formatContractSummary()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
      _chatHistory.clear();
      _sendWelcomeMessage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Contract Assistant'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_hasContract)
            IconButton(
              icon: const Icon(Icons.summarize),
              onPressed: _showContractSummary,
              tooltip: 'View Contract Summary',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _clearChat,
            tooltip: 'Clear Chat',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_hasContract && _contractData != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                border: Border(bottom: BorderSide(color: Colors.green.shade200)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '✅ Contract loaded: ${_contractData!['fileName'] ?? 'Contract'}',
                      style: TextStyle(color: Colors.green.shade700, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_contractData!['fairness_score'] ?? '?'}% Fair',
                      style: TextStyle(fontSize: 10, color: Colors.green.shade700),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _buildTypingIndicator();
                }
                final message = _messages[index];
                return _buildMessageBubble(message);
              },
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['isUser'] as bool;
    final text = message['text'] as String;
    final time = message['time'] as DateTime;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              backgroundColor: const Color(0xFF1E3C72),
              radius: 16,
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    text,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('hh:mm a').format(time),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            const CircleAvatar(
              backgroundColor: Colors.green,
              radius: 16,
              child: Icon(Icons.person, color: Colors.white, size: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: const Color(0xFF1E3C72),
            radius: 16,
            child: Icon(Icons.auto_awesome, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF1E3C72)),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'AI is analyzing your contract...',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              decoration: InputDecoration(
                hintText: _hasContract 
                    ? 'Ask about your contract...'
                    : 'Upload a contract first...',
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
              onSubmitted: _handleSubmitted,
              enabled: _hasContract,
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: _hasContract 
                ? const Color(0xFF1E3C72) 
                : Colors.grey,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _hasContract 
                  ? () => _handleSubmitted(_textController.text)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}