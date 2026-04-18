import 'package:cloud_firestore/cloud_firestore.dart';

class BloodInventoryItem {
  final String id;
  final String hospitalId;
  final String bloodType;
  final int quantity;
  final DateTime collectionDate;
  final DateTime expirationDate;
  final String? donorId;
  final String? donorName;
  final String batchNumber;
  final InventoryStatus status;
  final String? storageLocation;
  final Map<String, dynamic>? testResults;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String createdBy;
  final String? notes;

  BloodInventoryItem({
    required this.id,
    required this.hospitalId,
    required this.bloodType,
    required this.quantity,
    required this.collectionDate,
    required this.expirationDate,
    this.donorId,
    this.donorName,
    required this.batchNumber,
    required this.status,
    this.storageLocation,
    this.testResults,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    this.notes,
  });

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'hospitalId': hospitalId,
      'bloodType': bloodType,
      'quantity': quantity,
      'collectionDate': Timestamp.fromDate(collectionDate),
      'expirationDate': Timestamp.fromDate(expirationDate),
      'donorId': donorId,
      'donorName': donorName,
      'batchNumber': batchNumber,
      'status': status.name,
      'storageLocation': storageLocation,
      'testResults': testResults,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'createdBy': createdBy,
      'notes': notes,
    };
  }

  // Create from Firestore document
  factory BloodInventoryItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return BloodInventoryItem(
      id: doc.id,
      hospitalId: data['hospitalId'] ?? '',
      bloodType: data['bloodType'] ?? '',
      quantity: data['quantity'] ?? 0,
      collectionDate: (data['collectionDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expirationDate: (data['expirationDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      donorId: data['donorId'],
      donorName: data['donorName'],
      batchNumber: data['batchNumber'] ?? '',
      status: InventoryStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => InventoryStatus.available,
      ),
      storageLocation: data['storageLocation'],
      testResults: data['testResults'] as Map<String, dynamic>?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'] ?? '',
      notes: data['notes'],
    );
  }

  // Create a copy with updated fields
  BloodInventoryItem copyWith({
    String? id,
    String? hospitalId,
    String? bloodType,
    int? quantity,
    DateTime? collectionDate,
    DateTime? expirationDate,
    String? donorId,
    String? donorName,
    String? batchNumber,
    InventoryStatus? status,
    String? storageLocation,
    Map<String, dynamic>? testResults,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? notes,
  }) {
    return BloodInventoryItem(
      id: id ?? this.id,
      hospitalId: hospitalId ?? this.hospitalId,
      bloodType: bloodType ?? this.bloodType,
      quantity: quantity ?? this.quantity,
      collectionDate: collectionDate ?? this.collectionDate,
      expirationDate: expirationDate ?? this.expirationDate,
      donorId: donorId ?? this.donorId,
      donorName: donorName ?? this.donorName,
      batchNumber: batchNumber ?? this.batchNumber,
      status: status ?? this.status,
      storageLocation: storageLocation ?? this.storageLocation,
      testResults: testResults ?? this.testResults,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      notes: notes ?? this.notes,
    );
  }

  // Helper getters
  bool get isExpiringSoon => DateTime.now().difference(expirationDate).inDays.abs() <= 7;
  bool get isExpired => DateTime.now().isAfter(expirationDate);
  bool get isAvailable => status == InventoryStatus.available && !isExpired;
  
  int get daysUntilExpiration => expirationDate.difference(DateTime.now()).inDays;
  
  String get statusText {
    switch (status) {
      case InventoryStatus.available:
        return isExpired ? 'Expired' : (isExpiringSoon ? 'Expiring Soon' : 'Available');
      case InventoryStatus.reserved:
        return 'Reserved';
      case InventoryStatus.used:
        return 'Used';
      case InventoryStatus.expired:
        return 'Expired';
      case InventoryStatus.quarantined:
        return 'Quarantined';
    }
  }

  // Generate a unique batch number if not provided
  static String generateBatchNumber() {
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch.toString().substring(8);
    return 'BT$timestamp';
  }
}

// Summary class for inventory statistics
class InventorySummary {
  final Map<String, int> availableUnits;
  final Map<String, int> expiringSoonUnits;
  final Map<String, int> expiredUnits;
  final int totalUnits;
  final DateTime lastUpdated;

  InventorySummary({
    required this.availableUnits,
    required this.expiringSoonUnits,
    required this.expiredUnits,
    required this.totalUnits,
    required this.lastUpdated,
  });

  factory InventorySummary.fromInventoryItems(List<BloodInventoryItem> items) {
    final available = <String, int>{};
    final expiringSoon = <String, int>{};
    final expired = <String, int>{};
    
    for (final item in items) {
      final bloodType = item.bloodType;
      
      if (item.isExpired) {
        expired[bloodType] = (expired[bloodType] ?? 0) + item.quantity;
      } else if (item.isExpiringSoon) {
        expiringSoon[bloodType] = (expiringSoon[bloodType] ?? 0) + item.quantity;
      } else if (item.isAvailable) {
        available[bloodType] = (available[bloodType] ?? 0) + item.quantity;
      }
    }

    final total = items.fold<int>(0, (sum, item) => sum + item.quantity);
    
    return InventorySummary(
      availableUnits: available,
      expiringSoonUnits: expiringSoon,
      expiredUnits: expired,
      totalUnits: total,
      lastUpdated: DateTime.now(),
    );
  }

  int getAvailableUnits(String bloodType) => availableUnits[bloodType] ?? 0;
  int getExpiringSoonUnits(String bloodType) => expiringSoonUnits[bloodType] ?? 0;
  int getExpiredUnits(String bloodType) => expiredUnits[bloodType] ?? 0;
  
  List<String> get allBloodTypes {
    final types = <String>{};
    types.addAll(availableUnits.keys);
    types.addAll(expiringSoonUnits.keys);
    types.addAll(expiredUnits.keys);
    return types.toList()..sort();
  }
}

enum InventoryStatus { 
  available, 
  reserved, 
  used, 
  expired, 
  quarantined 
}

// Legacy class for backward compatibility
class Inventory {
  final String id;
  final String hospitalId;
  final String bloodType;
  final int quantity;

  Inventory({
    required this.id,
    required this.hospitalId,
    required this.bloodType,
    required this.quantity,
  });

  // Convert to new BloodInventoryItem format
  BloodInventoryItem toBloodInventoryItem({
    DateTime? collectionDate,
    String? createdBy,
  }) {
    final now = DateTime.now();
    return BloodInventoryItem(
      id: id,
      hospitalId: hospitalId,
      bloodType: bloodType,
      quantity: quantity,
      collectionDate: collectionDate ?? now,
      expirationDate: (collectionDate ?? now).add(const Duration(days: 42)), // Standard blood shelf life
      batchNumber: BloodInventoryItem.generateBatchNumber(),
      status: InventoryStatus.available,
      createdAt: now,
      updatedAt: now,
      createdBy: createdBy ?? 'system',
    );
  }
}
