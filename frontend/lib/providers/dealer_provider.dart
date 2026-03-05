import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DealerProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? _user;
  Map<String, dynamic>? _dealerData;
  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> _activeChats = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  User? get user => _user;
  Map<String, dynamic>? get dealerData => _dealerData;
  List<Map<String, dynamic>> get notifications => _notifications;
  List<Map<String, dynamic>> get activeChats => _activeChats;
  bool get isLoading => _isLoading;
  String? get error => _error;

  DealerProvider() {
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      if (user != null) {
        _loadDealerData(user.uid);
      } else {
        _dealerData = null;
        _notifications = [];
        _activeChats = [];
      }
      notifyListeners();
    });
  }

  // Check if user is a dealer by looking in Firestore
  Future<bool> isDealer(String uid) async {
    try {
      final doc = await _firestore.collection('dealers').doc(uid).get();
      return doc.exists;
    } catch (e) {
      print("❌ Error checking dealer status: $e");
      return false;
    }
  }

  // Load dealer data from Firestore
  Future<void> _loadDealerData(String uid) async {
    try {
      final doc = await _firestore.collection('dealers').doc(uid).get();
      if (doc.exists) {
        _dealerData = doc.data();
        print("✅ Dealer data loaded: ${_dealerData?['name']}");
        await _loadDealerDashboard(uid);
      }
    } catch (e) {
      print("❌ Error loading dealer data: $e");
    }
  }

  // Load dealer dashboard data
  Future<void> _loadDealerDashboard(String dealerId) async {
    try {
      // Load notifications
      final notificationsSnapshot = await _firestore
          .collection('notifications')
          .doc(dealerId)
          .collection('dealerNotifications')
          .where('read', isEqualTo: false)
          .orderBy('timestamp', descending: true)
          .get();

      _notifications = notificationsSnapshot.docs.map((doc) {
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

      // Load active chats
      final chatsSnapshot = await _firestore
          .collection('chats')
          .where('participants', arrayContains: dealerId)
          .orderBy('lastMessageTime', descending: true)
          .get();

      _activeChats = chatsSnapshot.docs.map((doc) {
        final data = doc.data();
        final otherParticipantId = data['participants']?.firstWhere(
          (id) => id != dealerId,
          orElse: () => '',
        );
        return {
          'chatId': doc.id,
          'otherParticipantName': data['participantNames']?[otherParticipantId] ?? 'User',
          'lastMessage': data['lastMessage'] ?? '',
          'lastMessageTime': data['lastMessageTime']?.toDate(),
          'unreadCount': data['unreadCount']?[dealerId] ?? 0,
          'vehicleInfo': data['vehicleInfo'] ?? '',
        };
      }).toList();

      notifyListeners();
    } catch (e) {
      print("❌ Error loading dealer dashboard: $e");
    }
  }

  // Dealer login
  Future<bool> dealerLogin(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Check if this user exists in dealers collection
      final dealerDoc = await _firestore
          .collection('dealers')
          .doc(userCredential.user!.uid)
          .get();

      if (!dealerDoc.exists) {
        _error = 'This account is not registered as a dealer';
        await _auth.signOut();
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _isLoading = false;
      notifyListeners();
      return true;

    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Dealer registration
  Future<bool> dealerRegister({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String dealershipName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Create auth user
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Update display name
      await userCredential.user!.updateDisplayName(name);

      // Store dealer data in Firestore
      await _firestore.collection('dealers').doc(userCredential.user!.uid).set({
        'name': name,
        'email': email.toLowerCase().trim(),
        'phone': phone,
        'dealershipName': dealershipName,
        'createdAt': FieldValue.serverTimestamp(),
        'uid': userCredential.user!.uid,
      });

      _isLoading = false;
      notifyListeners();
      return true;

    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Registration failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Find dealer by email (case-insensitive)
  Future<String?> findDealerIdByEmail(String email) async {
    try {
      print("🔍 Searching for dealer with email: $email");
      
      // Convert to lowercase for case-insensitive search
      final emailLower = email.toLowerCase().trim();
      
      final query = await _firestore
          .collection('dealers')
          .where('email', isEqualTo: emailLower)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        print("✅ Found dealer by email: ${query.docs.first.id}");
        return query.docs.first.id;
      }
      
      print("❌ No dealer found with email: $email");
    } catch (e) {
      print("❌ Error finding dealer by email: $e");
    }
    return null;
  }

  // Get all dealers for partner listing
  Future<List<Map<String, dynamic>>> getAllDealers() async {
    try {
      final snapshot = await _firestore
          .collection('dealers')
          .orderBy('name')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? 'Unknown',
          'dealershipName': data['dealershipName'] ?? data['name'] ?? '',
          'email': data['email'] ?? '',
          'phone': data['phone'] ?? '',
          'specialization': data['specialization'] ?? 'Car Specialist',
        };
      }).toList();
    } catch (e) {
      print("❌ Error getting dealers: $e");
      return [];
    }
  }

  void logout() async {
    await _auth.signOut();
    _dealerData = null;
    _notifications = [];
    _activeChats = [];
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No dealer found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-email':
        return 'Invalid email format.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Try again later.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      case 'email-already-in-use':
        return 'Email already registered.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      default:
        return 'Login failed. Please try again.';
    }
  }
}