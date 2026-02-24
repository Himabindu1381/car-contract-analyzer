import 'package:flutter/material.dart';
import '../models/contract_model.dart';

class DealerChatScreen extends StatefulWidget {
  final ContractModel contract;
  
  const DealerChatScreen({super.key, required this.contract});

  @override
  State<DealerChatScreen> createState() => _DealerChatScreenState();
}

class _DealerChatScreenState extends State<DealerChatScreen> {
  final List<Map<String, dynamic>> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // Add a counter to force rebuilds
  int _messageCounter = 0;

  @override
  void initState() {
    super.initState();
    print("✅ DealerChatScreen opened");
    
    // Add initial messages
    _messages.add({
      'text': "Hi! I'm interested in this. Can you provide more details?",
      'isUser': true,
    });
    _messages.add({
      'text': "Hello! Thank you for your interest. The test drive is available. Would you like to schedule a test drive?",
      'isUser': false,
    });
    
    // Force rebuild after init
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {});
    });
  }

  void _sendMessage() {
    String messageText = _textController.text.trim();
    print("📝 Send pressed: '$messageText'");
    
    if (messageText.isEmpty) {
      print("⚠️ Empty message");
      return;
    }
    
    // Increment counter to force rebuild
    _messageCounter++;
    
    // Add user message
    _messages.add({
      'text': messageText,
      'isUser': true,
    });
    
    // Clear input
    _textController.clear();
    
    // Force UI update
    setState(() {});
    
    print("✅ Message added. Total: ${_messages.length}");
    
    // Scroll to bottom
    _scrollToBottom();
    
    // Simulate dealer response
    Future.delayed(const Duration(seconds: 1), () {
      _messages.add({
        'text': "Thanks for your message! How can I help you with the ${widget.contract.vehicleDetails['make']}?",
        'isUser': false,
      });
      setState(() {});
      _scrollToBottom();
    });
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

  @override
  Widget build(BuildContext context) {
    print("🔨 Building UI. Messages: ${_messages.length}, Counter: $_messageCounter");
    
    return Scaffold(
      key: ValueKey(_messageCounter), // Force rebuild when counter changes
      appBar: AppBar(
        title: const Text('Chat with Dealer'),
        backgroundColor: Colors.green.shade700,
      ),
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                const Icon(Icons.directions_car, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${widget.contract.vehicleDetails['make']} ${widget.contract.vehicleDetails['model']} ${widget.contract.vehicleDetails['year']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          
          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  alignment: msg['isUser'] ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: msg['isUser'] ? Colors.blue.shade100 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(msg['text']),
                  ),
                );
              },
            ),
          ),
          
          // Input
          Container(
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
                      hintText: 'Type message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}