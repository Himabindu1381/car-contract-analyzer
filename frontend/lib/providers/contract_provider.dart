import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/contract_model.dart';
import '../services/api_service.dart';

class ContractProvider extends ChangeNotifier {
  List<ContractModel> _userContracts = [];
  ContractModel? _currentContract;
  bool _isLoading = false;
  String? _error;
  final ApiService _apiService = ApiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _userId;

  // Cache for quick lookups by hash
  final Map<String, ContractModel> _contractsByHash = {};

  List<ContractModel> get userContracts => _userContracts;
  ContractModel? get currentContract => _currentContract;
  bool get isLoading => _isLoading;
  String? get error => _error;

  ContractProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      _userId = user?.uid;
      if (_userId != null) {
        loadUserContracts();
      } else {
        _clearData();
      }
    });
  }

  void _clearData() {
    _userContracts.clear();
    _contractsByHash.clear();
    _currentContract = null;
    notifyListeners();
  }

  // Generate unique SHA-256 hash from file bytes
  String _generateDocumentHash(Uint8List bytes) {
    var bytesList = bytes.toList();
    var hash = sha256.convert(bytesList);
    return hash.toString();
  }

  // Check if document exists using hash
  Future<ContractModel?> findExistingContractByHash(String documentHash) async {
    if (_userId == null) return null;
    
    // Check in-memory cache first
    if (_contractsByHash.containsKey(documentHash)) {
      print("✅ Found in memory cache: ${_contractsByHash[documentHash]!.fileName}");
      return _contractsByHash[documentHash];
    }
    
    // Then check Firestore
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(_userId!)
          .collection('contracts')
          .where('documentHash', isEqualTo: documentHash)
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        final contract = ContractModel.fromFirestore(snapshot.docs.first);
        _contractsByHash[documentHash] = contract;
        print("✅ DUPLICATE FOUND in Firestore: ${contract.fileName}");
        return contract;
      }
    } catch (e) {
      print("❌ Error checking existing document: $e");
    }
    
    return null;
  }

  // Check for duplicate without loading full contract
  Future<bool> isDuplicateDocument(Uint8List bytes) async {
    if (_userId == null) return false;
    
    String documentHash = _generateDocumentHash(bytes);
    
    // Check cache first
    if (_contractsByHash.containsKey(documentHash)) {
      print("✅ Duplicate found in cache");
      return true;
    }
    
    // Check Firestore
    final existing = await findExistingContractByHash(documentHash);
    return existing != null;
  }

  Future<void> loadUserContracts() async {
    if (_userId == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();
      
      final snapshot = await _firestore
          .collection('users')
          .doc(_userId!)
          .collection('contracts')
          .orderBy('uploadedAt', descending: true)
          .get();
      
      _userContracts = snapshot.docs.map((doc) {
        final contract = ContractModel.fromFirestore(doc);
        _contractsByHash[contract.documentHash] = contract;
        return contract;
      }).toList();
      
      print("✅ Loaded ${_userContracts.length} contracts");
      
      if (_currentContract == null && _userContracts.isNotEmpty) {
        _currentContract = _userContracts.first;
      }
      
    } catch (e) {
      print("❌ Error loading contracts: $e");
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ContractModel?> getContractById(String contractId) async {
    if (_userId == null) return null;
    
    try {
      final existing = _userContracts.firstWhere((c) => c.id == contractId);
      return existing;
    } catch (e) {
      // Not in memory
    }
    
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_userId!)
          .collection('contracts')
          .doc(contractId)
          .get();
      
      if (doc.exists) {
        final contract = ContractModel.fromFirestore(doc);
        if (!_userContracts.any((c) => c.id == contract.id)) {
          _userContracts.add(contract);
        }
        _contractsByHash[contract.documentHash] = contract;
        return contract;
      }
    } catch (e) {
      print("❌ Error getting contract by ID: $e");
    }
    return null;
  }

  Future<ContractModel?> uploadContract(Uint8List bytes, String fileName) async {
    if (_userId == null) {
      _error = "Please login first";
      return null;
    }
    
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      String documentHash = _generateDocumentHash(bytes);
      print("📄 Generated document hash: $documentHash");
      
      // Check for existing
      ContractModel? existingContract = await findExistingContractByHash(documentHash);
      
      if (existingContract != null) {
        print("✅✅✅ DUPLICATE FOUND - Using existing contract");
        
        await _firestore
            .collection('users')
            .doc(_userId!)
            .collection('contracts')
            .doc(existingContract.id)
            .update({
              'lastViewedAt': DateTime.now().toIso8601String(),
            });
        
        existingContract.lastViewedAt = DateTime.now();
        _currentContract = existingContract;
        _isLoading = false;
        notifyListeners();
        
        return existingContract;
      }
      
      // Process new document
      print("📤 Processing new document: $fileName");
      final result = await _apiService.uploadPdf(bytes);
      
      final contract = ContractModel(
        id: '',
        userId: _userId!,
        fileName: fileName,
        documentHash: documentHash,
        uploadedAt: DateTime.now(),
        lastViewedAt: DateTime.now(),
        slaData: result['sla_data'] ?? {},
        fairnessScore: result['fairness_score'] ?? 0,
        fairnessLevel: result['fairness_level'] ?? 'Unknown',
        redFlags: List<String>.from(result['red_flags'] ?? []),
        vin: result['vin'] ?? '',
        vehicleDetails: result['vehicle_details'] ?? {},
        extractedText: result['extracted_text_preview'] ?? '',
      );
      
      final docRef = await _firestore
          .collection('users')
          .doc(_userId!)
          .collection('contracts')
          .add(contract.toMap());
      
      final savedContract = ContractModel(
        id: docRef.id,
        userId: contract.userId,
        fileName: contract.fileName,
        documentHash: contract.documentHash,
        uploadedAt: contract.uploadedAt,
        lastViewedAt: contract.lastViewedAt,
        slaData: contract.slaData,
        fairnessScore: contract.fairnessScore,
        fairnessLevel: contract.fairnessLevel,
        redFlags: contract.redFlags,
        vin: contract.vin,
        vehicleDetails: contract.vehicleDetails,
        extractedText: contract.extractedText,
      );
      
      _contractsByHash[documentHash] = savedContract;
      _userContracts.insert(0, savedContract);
      _currentContract = savedContract;
      
      print("✅ New contract saved with ID: ${savedContract.id}");
      return savedContract;
      
    } catch (e) {
      print("❌ Upload error: $e");
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setCurrentContract(ContractModel contract) {
    _currentContract = contract;
    _updateLastViewed(contract.id);
    notifyListeners();
  }

  Future<void> _updateLastViewed(String contractId) async {
    if (_userId == null) return;
    
    try {
      await _firestore
          .collection('users')
          .doc(_userId!)
          .collection('contracts')
          .doc(contractId)
          .update({
            'lastViewedAt': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      print("❌ Error updating lastViewed: $e");
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}