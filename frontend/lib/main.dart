import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state_provider.dart';
import 'providers/contract_provider.dart';
import 'models/contract_model.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/contract_detail_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/dealer_connect_screen.dart';
import 'screens/upload_screen.dart';
import 'theme/app_theme.dart';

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
      ],
      child: MaterialApp(
        title: 'Car Contract Analyzer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AuthWrapper(),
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
          print("✅ User logged in: ${snapshot.data!.email}");
          return const HomeScreen();
        }
        print("👤 No user logged in");
        return const LoginScreen();
      },
    );
  }
}