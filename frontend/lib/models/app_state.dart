import 'dart:typed_data';
import 'package:flutter/material.dart'; 
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';

class AppState extends ChangeNotifier { // Change from "with" to "extends"
  Map<String, dynamic>? extractedData;
  bool isLoading = false;
  String? error;
  bool backendConnected = false;
  String backendStatus = 'Not connected';
  String? selectedFileName;
  bool isLoggedIn = false;
  String userName = 'User';
  
  final ApiService _apiService = ApiService();

  Future<void> testBackendConnection() async {
    isLoading = true;
    error = null;
    backendStatus = 'Testing connection...';
    notifyListeners();
    
    try {
      final connected = await _apiService.testConnection();
      backendConnected = connected;
      backendStatus = connected 
          ? '✅ Connected to: http://127.0.0.1:8000' 
          : '❌ Connection failed';
      error = connected ? null : 'Cannot connect to backend';
    } catch (e) {
      backendConnected = false;
      backendStatus = '❌ Connection error';
      error = 'Error: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> pickAndUploadFile() async {
    isLoading = true;
    error = null;
    extractedData = null;
    selectedFileName = null;
    notifyListeners();
    
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );
      
      if (result == null || result.files.isEmpty) {
        isLoading = false;
        notifyListeners();
        return;
      }
      
      final file = result.files.single;
      selectedFileName = file.name;
      
      if (file.bytes == null) {
        error = 'Failed to read file. Please try another PDF.';
        isLoading = false;
        notifyListeners();
        return;
      }
      
      final bytes = file.bytes!;
      final resultData = await _apiService.uploadPdf(bytes);
      extractedData = resultData;
      error = null;
      
    } catch (e) {
      error = '''
Upload Error: $e

Selected file: ${selectedFileName ?? 'None'}

Check:
1. File is a valid PDF
2. Backend is running: http://127.0.0.1:8000
3. File size is reasonable (<10MB)
''';
      extractedData = null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void clearData() {
    extractedData = null;
    error = null;
    selectedFileName = null;
    notifyListeners();
  }

  void login(String email, String password) {
    isLoggedIn = true;
    userName = email.split('@').first;
    notifyListeners();
  }

  void logout() {
    isLoggedIn = false;
    userName = 'User';
    clearData();
    notifyListeners();
  }
}