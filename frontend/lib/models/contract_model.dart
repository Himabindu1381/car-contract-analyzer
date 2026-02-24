import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class ContractModel {
  final String id;
  final String userId;
  final String fileName;
  final String documentHash; // UNIQUE IDENTIFIER - SHA256 hash of file
  final DateTime uploadedAt;
  DateTime? lastViewedAt;
  final Map<String, dynamic> slaData;
  final int fairnessScore;
  final String fairnessLevel;
  final List<String> redFlags;
  final String vin;
  final Map<String, dynamic> vehicleDetails;
  final String extractedText;
  bool isFavorite;

  ContractModel({
    required this.id,
    required this.userId,
    required this.fileName,
    required this.documentHash,
    required this.uploadedAt,
    this.lastViewedAt,
    required this.slaData,
    required this.fairnessScore,
    required this.fairnessLevel,
    required this.redFlags,
    required this.vin,
    required this.vehicleDetails,
    this.extractedText = '',
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fileName': fileName,
      'documentHash': documentHash,
      'uploadedAt': uploadedAt.toIso8601String(),
      'lastViewedAt': lastViewedAt?.toIso8601String(),
      'slaData': slaData,
      'fairnessScore': fairnessScore,
      'fairnessLevel': fairnessLevel,
      'redFlags': redFlags,
      'vin': vin,
      'vehicleDetails': vehicleDetails,
      'extractedText': extractedText,
      'isFavorite': isFavorite,
    };
  }

  factory ContractModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ContractModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      fileName: data['fileName'] ?? '',
      documentHash: data['documentHash'] ?? '',
      uploadedAt: DateTime.parse(data['uploadedAt'] ?? DateTime.now().toIso8601String()),
      lastViewedAt: data['lastViewedAt'] != null 
          ? DateTime.parse(data['lastViewedAt']) 
          : null,
      slaData: Map<String, dynamic>.from(data['slaData'] ?? {}),
      fairnessScore: data['fairnessScore'] ?? 0,
      fairnessLevel: data['fairnessLevel'] ?? 'Unknown',
      redFlags: List<String>.from(data['redFlags'] ?? []),
      vin: data['vin'] ?? '',
      vehicleDetails: Map<String, dynamic>.from(data['vehicleDetails'] ?? {}),
      extractedText: data['extractedText'] ?? '',
      isFavorite: data['isFavorite'] ?? false,
    );
  }

  // Helper method to check if this is a recently viewed contract
  bool get isRecentlyViewed {
    if (lastViewedAt == null) return false;
    return lastViewedAt!.isAfter(DateTime.now().subtract(const Duration(minutes: 5)));
  }

  // Helper method to get time ago string
  String get timeAgo {
    if (lastViewedAt == null) return '';
    
    final difference = DateTime.now().difference(lastViewedAt!);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}