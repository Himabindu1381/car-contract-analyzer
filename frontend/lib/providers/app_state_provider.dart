import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppStateProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;

  AppStateProvider() {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user != null) {
        print("✅ Auth state changed: User logged in - ${user.email}");
      } else {
        print("📴 Auth state changed: User logged out");
      }
      _user = user;
      notifyListeners();
    });
  }

  Future<bool> signInWithEmail(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      print("🔐 Attempting login with email: $email");
      
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(), 
        password: password.trim(),
      );
      
      print("✅ Login successful! User: ${userCredential.user?.email}");
      return true;
      
    } on FirebaseAuthException catch (e) {
      print("❌ Firebase Auth Error: ${e.code} - ${e.message}");
      
      // Set user-friendly error messages
      switch (e.code) {
        case 'user-not-found':
          _error = 'No user found with this email. Please sign up first.';
          break;
        case 'wrong-password':
          _error = 'Incorrect password. Please try again.';
          break;
        case 'invalid-email':
          _error = 'Invalid email format. Please check and try again.';
          break;
        case 'user-disabled':
          _error = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          _error = 'Too many failed attempts. Please try again later.';
          break;
        case 'network-request-failed':
          _error = 'Network error. Please check your internet connection.';
          break;
        default:
          _error = e.message ?? 'Login failed. Please try again.';
      }
      
      return false;
      
    } catch (e) {
      print("❌ Unexpected error: $e");
      _error = 'An unexpected error occurred. Please try again.';
      return false;
      
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUpWithEmail(String email, String password, String name) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      print("📝 Attempting signup with email: $email");
      
      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(), 
        password: password.trim(),
      );
      
      print("✅ Signup successful! Updating display name to: $name");
      
      await userCredential.user?.updateDisplayName(name);
      await userCredential.user?.reload();
      
      print("✅ Display name updated successfully");
      return true;
      
    } on FirebaseAuthException catch (e) {
      print("❌ Firebase Auth Error: ${e.code} - ${e.message}");
      
      switch (e.code) {
        case 'email-already-in-use':
          _error = 'This email is already registered. Please login instead.';
          break;
        case 'invalid-email':
          _error = 'Invalid email format. Please check and try again.';
          break;
        case 'weak-password':
          _error = 'Password is too weak. Please use at least 6 characters.';
          break;
        case 'operation-not-allowed':
          _error = 'Email/password signup is not enabled. Please contact support.';
          break;
        case 'network-request-failed':
          _error = 'Network error. Please check your internet connection.';
          break;
        default:
          _error = e.message ?? 'Signup failed. Please try again.';
      }
      
      return false;
      
    } catch (e) {
      print("❌ Unexpected error: $e");
      _error = 'An unexpected error occurred. Please try again.';
      return false;
      
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      print("🚪 Signing out...");
      await FirebaseAuth.instance.signOut();
      print("✅ Signout successful");
    } catch (e) {
      print("❌ Signout error: $e");
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}