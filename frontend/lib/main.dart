import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state_provider.dart';
import 'providers/contract_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/dealer_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/role_select_screen.dart';
import 'screens/user_login_screen.dart';
import 'screens/user_register_screen.dart';
import 'screens/dealer_login_screen.dart';
import 'screens/dealer_register_screen.dart';
import 'screens/dealer_dashboard_screen.dart';
import 'screens/home_screen.dart';
import 'screens/contract_detail_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/dealer_connect_screen.dart';
import 'screens/upload_screen.dart';
import 'screens/chat_screen.dart';
import 'theme/app_theme.dart';
import 'models/contract_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyAIiwif-JYTKc0W-bhcvtGJpjPAaGTyoQY",
        appId: "1:415165907494:web:885ba00fcfba9b5b3d5ce7",
        messagingSenderId: "415165907494",
        projectId: "car-contract-analyzer",
        storageBucket: "car-contract-analyzer.firebasestorage.app",
        authDomain: "car-contract-analyzer.firebaseapp.com",
      ),
    );
    print("✅ Firebase initialized successfully");
  } catch (e) {
    print("❌ Firebase initialization error: $e");
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStateProvider()),
        ChangeNotifierProvider(create: (_) => ContractProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => DealerProvider()),
      ],
      child: MaterialApp(
        title: 'Car Contract Analyzer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: '/',
        routes: {
          '/': (context) => const AuthWrapper(),
          '/roleSelect': (context) => const RoleSelectScreen(),
          '/userLogin': (context) => const UserLoginScreen(),
          '/userRegister': (context) => const UserRegisterScreen(),
          '/dealerLogin': (context) => const DealerLoginScreen(),
          '/dealerRegister': (context) => const DealerRegisterScreen(),
          '/dealerDashboard': (context) => const DealerDashboardScreen(),
          '/home': (context) => const HomeScreen(),
          '/chatbot': (context) => const ChatbotScreen(),
          '/dealerConnect': (context) => const DealerConnectScreen(),
          '/upload': (context) => const UploadScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/contractDetail') {
            final contract = settings.arguments as ContractModel;
            return MaterialPageRoute(
              builder: (context) => ContractDetailScreen(contract: contract),
            );
          }
          if (settings.name == '/chat') {
            final args = settings.arguments as Map<String, dynamic>?;
            return MaterialPageRoute(
              builder: (context) => ChatScreen(
                chatId: args?['chatId'] ?? '',
                dealerId: args?['dealerId'] ?? '',
                dealerName: args?['dealerName'] ?? 'Dealer',
                contractData: args?['contractData'],
              ),
            );
          }
          return null;
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        
        if (snapshot.hasData) {
          final user = snapshot.data!;
          print("✅ User logged in: ${user.email}");
          
          // Check if user is a dealer by looking in Firestore
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('dealers').doc(user.uid).get(),
            builder: (context, dealerSnapshot) {
              if (dealerSnapshot.connectionState == ConnectionState.waiting) {
                return const SplashScreen();
              }
              
              if (dealerSnapshot.hasData && dealerSnapshot.data!.exists) {
                print("✅ User is a DEALER");
                return const DealerDashboardScreen();
              } else {
                print("✅ User is a REGULAR USER");
                return const HomeScreen();
              }
            },
          );
        }
        
        print("👤 No user logged in");
        return const RoleSelectScreen();
      },
    );
  }
}