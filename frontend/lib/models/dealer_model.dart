class DealerInfo {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String? company;

  DealerInfo({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    this.company,
  });

  factory DealerInfo.fromJson(Map<String, dynamic> json) {
    return DealerInfo(
      id: json['id'] ?? 'dealer_${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] ?? 'Unknown Dealer',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      address: json['address'] ?? '',
      company: json['company'],
    );
  }
}

class ChatMessage {
  final String id;
  final String sender; // 'user', 'dealer', or 'system'
  final String text;
  final DateTime timestamp;
  final bool isRead;

  ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.isRead = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'],
      sender: json['sender'],
      text: json['text'],
      timestamp: DateTime.parse(json['timestamp']),
      isRead: json['is_read'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender': sender,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'is_read': isRead,
    };
  }
}