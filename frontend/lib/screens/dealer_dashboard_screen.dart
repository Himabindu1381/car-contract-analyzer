import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../providers/chat_provider.dart';
import 'chat_screen.dart';
import 'role_select_screen.dart';

class DealerDashboardScreen extends StatefulWidget {
  const DealerDashboardScreen({super.key});

  @override
  State<DealerDashboardScreen> createState() => _DealerDashboardScreenState();
}

class _DealerDashboardScreenState extends State<DealerDashboardScreen> with SingleTickerProviderStateMixin {
  bool _isFixing = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // Initialize chat provider for dealer after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeChatProvider();
    });
  }

  void _initializeChatProvider() {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;
    
    if (user != null) {
      print("🔑 Initializing dealer dashboard for: ${user.email}");
      
      // Fix any old dealer ID issues
      _fixDealerIdIfNeeded(chatProvider, user.uid);
      
      // Initialize with real-time updates
      chatProvider.initialize(userId: user.uid, isDealer: true);
    } else {
      print("❌ No authenticated user found");
    }
  }

  Future<void> _fixDealerIdIfNeeded(ChatProvider chatProvider, String newDealerId) async {
    if (_isFixing) return;
    
    setState(() {
      _isFixing = true;
    });
    
    const String oldDealerId = "P0RprNrdskaTXlHqnUQcVRnkctB2";
    
    if (newDealerId != oldDealerId) {
      print("🔧 Old dealer ID detected! Fixing chats...");
      await chatProvider.fixDealerIdInChats(oldDealerId, newDealerId);
    }
    
    setState(() {
      _isFixing = false;
    });
  }

  Future<void> _signOut() async {
    try {
      print("🚪 Signing out...");
      
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      chatProvider.dispose();
      
      await FirebaseAuth.instance.signOut();
      
      if (!mounted) return;
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const RoleSelectScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error signing out: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Dealer Dashboard'),
            Text(
              user?.email ?? 'Not logged in',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabController,
          onTap: (index) {
            // Force refresh when switching tabs
            setState(() {});
          },
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat),
                  const SizedBox(width: 8),
                  Text('Chats (${chatProvider.activeChats.length})'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    children: [
                      const Icon(Icons.notifications),
                      if (chatProvider.notifications.isNotEmpty)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '${chatProvider.notifications.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Text('Notifications (${chatProvider.notifications.length})'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_isFixing)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _showSignOutDialog(context),
            ),
        ],
      ),
      body: _isFixing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Fixing dealer data...'),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildActiveChatsTab(chatProvider),
                _buildNotificationsTab(chatProvider),
              ],
            ),
    );
  }

  Widget _buildActiveChatsTab(ChatProvider chatProvider) {
    if (chatProvider.activeChats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No active chats',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'When users start chats, they will appear here',
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await chatProvider.refreshChats();
        }
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: chatProvider.activeChats.length,
        itemBuilder: (context, index) {
          final chat = chatProvider.activeChats[index];
          final user = FirebaseAuth.instance.currentUser;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.green.shade100,
                child: Text(
                  (chat['otherParticipantName'] as String?)?.substring(0, 1).toUpperCase() ?? 'U',
                  style: TextStyle(color: Colors.green.shade800),
                ),
              ),
              title: Text(chat['otherParticipantName'] ?? 'User'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (chat['vehicleInfo'] != null && chat['vehicleInfo'].isNotEmpty)
                    Text(
                      chat['vehicleInfo'],
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  if (chat['lastMessage'] != null)
                    Text(
                      chat['lastMessage'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                    ),
                ],
              ),
              trailing: chat['unreadCount'] > 0
                  ? Badge(
                      label: Text('${chat['unreadCount']}'),
                      child: const Icon(Icons.message),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () {
                if (user != null) {
                  chatProvider.markMessagesAsRead(chat['chatId'], user.uid);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        chatId: chat['chatId'],
                        dealerId: user.uid,
                        dealerName: 'Dealer',
                      ),
                    ),
                  ).then((_) {
                    // Refresh when returning from chat
                    setState(() {});
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationsTab(ChatProvider chatProvider) {
    if (chatProvider.notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No notifications',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await chatProvider.refreshNotifications();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: chatProvider.notifications.length,
        itemBuilder: (context, index) {
          final notif = chatProvider.notifications[index];
          final user = FirebaseAuth.instance.currentUser;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: notif['type'] == 'new_chat' ? Colors.green.shade50 : Colors.blue.shade50,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: notif['type'] == 'new_chat' ? Colors.green : Colors.blue,
                child: Icon(
                  notif['type'] == 'new_chat' ? Icons.chat : Icons.message,
                  color: Colors.white,
                ),
              ),
              title: Text(notif['userName'] ?? 'User'),
              subtitle: Text(
                notif['content'] ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                notif['timestamp'] != null
                    ? DateFormat('hh:mm a').format(notif['timestamp'])
                    : '',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
              ),
              onTap: () {
                if (user != null) {
                  chatProvider.markMessagesAsRead(notif['chatId'], user.uid);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        chatId: notif['chatId'],
                        dealerId: user.uid,
                        dealerName: 'Dealer',
                      ),
                    ),
                  ).then((_) {
                    // Refresh when returning
                    setState(() {});
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    Provider.of<ChatProvider>(context, listen: false).dispose();
    super.dispose();
  }
}