import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  StreamSubscription? _chatsSubscription;
  StreamSubscription? _notificationsSubscription;
  
  List<Map<String, dynamic>> _activeChats = [];
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = false;
  String? _currentUserId;
  bool _isDealer = false;

  List<Map<String, dynamic>> get activeChats => _activeChats;
  List<Map<String, dynamic>> get notifications => _notifications;
  bool get isLoading => _isLoading;

  // Initialize listeners for current user (dealer or user)
  void initialize({required String userId, required bool isDealer}) {
    print("📡 Initializing chat provider for $userId (isDealer: $isDealer)");
    
    _currentUserId = userId;
    _isDealer = isDealer;
    
    // Cancel existing subscriptions
    _chatsSubscription?.cancel();
    _notificationsSubscription?.cancel();
    
    // Listen to chats where user is participant
    _chatsSubscription = _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .listen((snapshot) {
          print("📨 Chats updated: ${snapshot.docs.length} chats");
          _activeChats = snapshot.docs.map((doc) {
            final data = doc.data();
            final otherParticipantId = _getOtherParticipant(data['participants'], userId);
            return {
              'chatId': doc.id,
              'participants': data['participants'] ?? [],
              'lastMessage': data['lastMessage'] ?? '',
              'lastMessageTime': data['lastMessageTime']?.toDate(),
              'unreadCount': data['unreadCount']?[userId] ?? 0,
              'otherParticipantId': otherParticipantId,
              'otherParticipantName': data['participantNames']?[otherParticipantId] ?? 'User',
              'vehicleInfo': data['vehicleInfo'] ?? '',
              'contractId': data['contractId'] ?? '',
            };
          }).toList();
          notifyListeners();
        }, onError: (error) {
          print("❌ Chats subscription error: $error");
        });

    // If dealer, listen to notifications
    if (isDealer) {
      _notificationsSubscription = _firestore
          .collection('notifications')
          .doc(userId)
          .collection('dealerNotifications')
          .where('read', isEqualTo: false)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .listen((snapshot) {
            print("🔔 Notifications updated: ${snapshot.docs.length} notifications");
            _notifications = snapshot.docs.map((doc) {
              final data = doc.data();
              return {
                'notificationId': doc.id,
                'type': data['type'] ?? 'new_message',
                'chatId': data['chatId'],
                'userId': data['userId'],
                'userName': data['userName'] ?? 'User',
                'content': data['content'] ?? '',
                'timestamp': data['timestamp']?.toDate(),
                'read': data['read'] ?? false,
              };
            }).toList();
            notifyListeners();
          }, onError: (error) {
            print("❌ Notifications subscription error: $error");
          });
    }
  }

  String _getOtherParticipant(List<dynamic>? participants, String currentUserId) {
    if (participants == null) return '';
    return participants.firstWhere((id) => id != currentUserId, orElse: () => '');
  }

  // Create a new chat
  Future<String> createChat({
    required String userId,
    required String dealerId,
    required String userName,
    required String dealerName,
    required String vehicleInfo,
    required String contractId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Double-check that user is authenticated
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No authenticated user');
      }

      print("📝 Creating chat between user: $userId and dealer: $dealerId");

      // Check if chat already exists
      final existingChat = await _firestore
          .collection('chats')
          .where('participants', arrayContains: userId)
          .get();

      // Filter in memory to find if chat with this dealer exists
      String? existingChatId;
      for (var doc in existingChat.docs) {
        final participants = List<String>.from(doc.data()['participants'] ?? []);
        if (participants.contains(dealerId)) {
          existingChatId = doc.id;
          print("✅ Found existing chat: $existingChatId");
          break;
        }
      }

      if (existingChatId != null) {
        _isLoading = false;
        notifyListeners();
        return existingChatId;
      }

      // Create new chat
      final chatRef = await _firestore.collection('chats').add({
        'participants': [userId, dealerId],
        'participantNames': {
          userId: userName,
          dealerId: dealerName,
        },
        'vehicleInfo': vehicleInfo,
        'contractId': contractId,
        'lastMessage': 'Chat started',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': {
          userId: 0,
          dealerId: 1,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });

      print("✅ Chat created with ID: ${chatRef.id}");

      // Add system message
      await _firestore
          .collection('chats')
          .doc(chatRef.id)
          .collection('messages')
          .add({
        'senderId': 'system',
        'senderName': 'System',
        'content': 'Chat started. User is interested in $vehicleInfo',
        'timestamp': FieldValue.serverTimestamp(),
        'readBy': [userId],
      });

      // Create notification for dealer
      await _createNotification(
        dealerId: dealerId,
        type: 'new_chat',
        chatId: chatRef.id,
        userId: userId,
        userName: userName,
        content: 'New chat request for $vehicleInfo',
      );

      print("✅ Notification created for dealer $dealerId");

      _isLoading = false;
      notifyListeners();
      return chatRef.id;

    } catch (e) {
      print("❌ Error creating chat: $e");
      _isLoading = false;
      notifyListeners();
      throw e;
    }
  }

  // Send a message
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String content,
    required String receiverId,
  }) async {
    try {
      print("💬 Sending message to chat $chatId");

      // Add message
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add({
        'senderId': senderId,
        'senderName': senderName,
        'content': content,
        'timestamp': FieldValue.serverTimestamp(),
        'readBy': [senderId],
      });

      // Update chat metadata
      final chatRef = _firestore.collection('chats').doc(chatId);
      await chatRef.update({
        'lastMessage': content,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount.$receiverId': FieldValue.increment(1),
      });

      // Get chat data to get vehicle info
      final chatDoc = await chatRef.get();
      final chatData = chatDoc.data();
      final vehicleInfo = chatData?['vehicleInfo'] ?? 'contract';

      // Create notification for receiver
      await _createNotification(
        dealerId: receiverId,
        type: 'new_message',
        chatId: chatId,
        userId: senderId,
        userName: senderName,
        content: content,
        vehicleInfo: vehicleInfo,
      );

      print("✅ Message sent and notification created");

    } catch (e) {
      print("❌ Error sending message: $e");
      throw e;
    }
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatId, String userId) async {
    try {
      // Update unread count
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCount.$userId': 0,
      });

      // Mark messages as read
      final messages = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();

      for (var msg in messages.docs) {
        final readBy = List<String>.from(msg.data()['readBy'] ?? []);
        if (!readBy.contains(userId)) {
          await msg.reference.update({
            'readBy': FieldValue.arrayUnion([userId]),
          });
        }
      }

      // Mark notifications as read
      final notifications = await _firestore
          .collection('notifications')
          .doc(userId)
          .collection('dealerNotifications')
          .where('chatId', isEqualTo: chatId)
          .where('read', isEqualTo: false)
          .get();

      for (var notif in notifications.docs) {
        await notif.reference.update({'read': true});
      }

    } catch (e) {
      print("❌ Error marking messages as read: $e");
    }
  }

  // Get messages stream for a chat
  Stream<List<Map<String, dynamic>>> getMessagesStream(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'senderId': data['senderId'] ?? '',
              'senderName': data['senderName'] ?? '',
              'content': data['content'] ?? '',
              'timestamp': data['timestamp']?.toDate(),
              'readBy': List<String>.from(data['readBy'] ?? []),
            };
          }).toList();
        });
  }

  // Create notification (internal method)
  Future<void> _createNotification({
    required String dealerId,
    required String type,
    required String chatId,
    required String userId,
    required String userName,
    required String content,
    String? vehicleInfo,
  }) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(dealerId)
          .collection('dealerNotifications')
          .add({
        'type': type,
        'chatId': chatId,
        'userId': userId,
        'userName': userName,
        'content': type == 'new_chat' 
            ? 'New chat request from $userName${vehicleInfo != null ? ' for $vehicleInfo' : ''}'
            : 'New message from $userName: $content',
        'vehicleInfo': vehicleInfo ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });

      print("✅ Notification created for dealer $dealerId");
    } catch (e) {
      print("❌ Error creating notification: $e");
    }
  }

  // Accept chat request (for dealer)
  Future<void> acceptChatRequest(String notificationId, String dealerId) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(dealerId)
          .collection('dealerNotifications')
          .doc(notificationId)
          .update({'read': true});

      print("✅ Chat request accepted");
    } catch (e) {
      print("❌ Error accepting chat: $e");
    }
  }

  // FIX METHOD: Update dealer ID in all chats
  Future<void> fixDealerIdInChats(String oldDealerId, String newDealerId) async {
    print("=" * 60);
    print("🔧 FIXING DEALER ID IN CHATS");
    print("Old ID: $oldDealerId");
    print("New ID: $newDealerId");
    print("=" * 60);
    
    try {
      // Find all chats where old dealer is a participant
      final chatsSnapshot = await _firestore
          .collection('chats')
          .where('participants', arrayContains: oldDealerId)
          .get();
      
      print("📊 Found ${chatsSnapshot.docs.length} chats to update");
      
      if (chatsSnapshot.docs.isEmpty) {
        print("✅ No chats need fixing");
        return;
      }
      
      for (var doc in chatsSnapshot.docs) {
        final data = doc.data();
        final participants = List<String>.from(data['participants'] ?? []);
        final participantNames = Map<String, dynamic>.from(data['participantNames'] ?? {});
        final unreadCount = Map<String, dynamic>.from(data['unreadCount'] ?? {});
        
        print("\n📝 Processing chat: ${doc.id}");
        print("   Current participants: $participants");
        
        // Update participants list
        final updatedParticipants = participants.map((id) => 
          id == oldDealerId ? newDealerId : id
        ).toList();
        
        // Update participant names
        if (participantNames.containsKey(oldDealerId)) {
          participantNames[newDealerId] = participantNames[oldDealerId];
          participantNames.remove(oldDealerId);
        }
        
        // Update unreadCount
        if (unreadCount.containsKey(oldDealerId)) {
          unreadCount[newDealerId] = unreadCount[oldDealerId];
          unreadCount.remove(oldDealerId);
        }
        
        // Update the chat document
        await doc.reference.update({
          'participants': updatedParticipants,
          'participantNames': participantNames,
          'unreadCount': unreadCount,
        });
        
        print("   ✅ Updated participants: $updatedParticipants");
        
        // Update messages in this chat (if senderId was old dealer)
        final messagesSnapshot = await _firestore
            .collection('chats')
            .doc(doc.id)
            .collection('messages')
            .where('senderId', isEqualTo: oldDealerId)
            .get();
        
        for (var msg in messagesSnapshot.docs) {
          await msg.reference.update({
            'senderId': newDealerId,
          });
          print("   ✅ Updated message: ${msg.id}");
        }
      }
      
      // Fix notifications
      print("\n📡 Fixing notifications...");
      final notificationsSnapshot = await _firestore
          .collection('notifications')
          .doc(oldDealerId)
          .collection('dealerNotifications')
          .get();
      
      for (var notif in notificationsSnapshot.docs) {
        final notifData = notif.data();
        await _firestore
            .collection('notifications')
            .doc(newDealerId)
            .collection('dealerNotifications')
            .add(notifData);
        
        await notif.reference.delete();
        print("   ✅ Moved notification: ${notif.id}");
      }
      
      print("\n" + "=" * 60);
      print("✅ ALL FIXES COMPLETED SUCCESSFULLY!");
      print("=" * 60);
      
    } catch (e) {
      print("❌ Error fixing dealer ID: $e");
    }
  }

  // NEW METHOD: Force refresh chats
  Future<void> refreshChats() async {
    if (_currentUserId == null) return;
    
    try {
      print("🔄 Manually refreshing chats...");
      final snapshot = await _firestore
          .collection('chats')
          .where('participants', arrayContains: _currentUserId)
          .orderBy('lastMessageTime', descending: true)
          .get();
      
      _activeChats = snapshot.docs.map((doc) {
        final data = doc.data();
        final otherParticipantId = _getOtherParticipant(data['participants'], _currentUserId!);
        return {
          'chatId': doc.id,
          'participants': data['participants'] ?? [],
          'lastMessage': data['lastMessage'] ?? '',
          'lastMessageTime': data['lastMessageTime']?.toDate(),
          'unreadCount': data['unreadCount']?[_currentUserId] ?? 0,
          'otherParticipantId': otherParticipantId,
          'otherParticipantName': data['participantNames']?[otherParticipantId] ?? 'User',
          'vehicleInfo': data['vehicleInfo'] ?? '',
          'contractId': data['contractId'] ?? '',
        };
      }).toList();
      
      notifyListeners();
      print("✅ Chats refreshed: ${_activeChats.length} chats");
    } catch (e) {
      print("❌ Error refreshing chats: $e");
    }
  }

  // NEW METHOD: Refresh notifications
  Future<void> refreshNotifications() async {
    if (_currentUserId == null || !_isDealer) return;
    
    try {
      print("🔄 Manually refreshing notifications...");
      final snapshot = await _firestore
          .collection('notifications')
          .doc(_currentUserId!)
          .collection('dealerNotifications')
          .where('read', isEqualTo: false)
          .orderBy('timestamp', descending: true)
          .get();
      
      _notifications = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'notificationId': doc.id,
          'type': data['type'] ?? 'new_message',
          'chatId': data['chatId'],
          'userId': data['userId'],
          'userName': data['userName'] ?? 'User',
          'content': data['content'] ?? '',
          'timestamp': data['timestamp']?.toDate(),
          'read': data['read'] ?? false,
        };
      }).toList();
      
      notifyListeners();
      print("✅ Notifications refreshed: ${_notifications.length} notifications");
    } catch (e) {
      print("❌ Error refreshing notifications: $e");
    }
  }

  // Dispose subscriptions
  void dispose() {
    _chatsSubscription?.cancel();
    _notificationsSubscription?.cancel();
  }
}