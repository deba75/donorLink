import 'package:cloud_firestore/cloud_firestore.dart';

class BloodRequest {
  final String id;
  final String hospitalId;
  final String hospitalName;
  final String bloodType;
  final int unitsNeeded;
  final UrgencyLevel urgencyLevel;
  final RequestStatus status;
  final String title;
  final String description;
  final DateTime requestedAt;
  final DateTime? requiredBy;
  final String contactPhone;
  final String contactEmail;
  final List<String> matchedDonorIds;
  final List<String> acceptedDonorIds;
  final DateTime? completedAt;
  final String? completedBy;
  final Map<String, dynamic>? notes;
  
  BloodRequest({
    required this.id,
    required this.hospitalId,
    required this.hospitalName,
    required this.bloodType,
    required this.unitsNeeded,
    required this.urgencyLevel,
    required this.status,
    required this.title,
    required this.description,
    required this.requestedAt,
    this.requiredBy,
    required this.contactPhone,
    required this.contactEmail,
    this.matchedDonorIds = const [],
    this.acceptedDonorIds = const [],
    this.completedAt,
    this.completedBy,
    this.notes,
  });

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'hospitalId': hospitalId,
      'hospitalName': hospitalName,
      'bloodType': bloodType,
      'unitsNeeded': unitsNeeded,
      'urgencyLevel': urgencyLevel.name,
      'status': status.name,
      'title': title,
      'description': description,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'requiredBy': requiredBy != null ? Timestamp.fromDate(requiredBy!) : null,
      'contactPhone': contactPhone,
      'contactEmail': contactEmail,
      'matchedDonorIds': matchedDonorIds,
      'acceptedDonorIds': acceptedDonorIds,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'completedBy': completedBy,
      'notes': notes,
    };
  }

  // Create from Firestore document
  factory BloodRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return BloodRequest(
      id: doc.id,
      hospitalId: data['hospitalId'] ?? '',
      hospitalName: data['hospitalName'] ?? '',
      bloodType: data['bloodType'] ?? '',
      unitsNeeded: data['unitsNeeded'] ?? 1,
      urgencyLevel: UrgencyLevel.values.firstWhere(
        (e) => e.name == data['urgencyLevel'],
        orElse: () => UrgencyLevel.medium,
      ),
      status: RequestStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => RequestStatus.active,
      ),
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      requestedAt: (data['requestedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      requiredBy: (data['requiredBy'] as Timestamp?)?.toDate(),
      contactPhone: data['contactPhone'] ?? '',
      contactEmail: data['contactEmail'] ?? '',
      matchedDonorIds: List<String>.from(data['matchedDonorIds'] ?? []),
      acceptedDonorIds: List<String>.from(data['acceptedDonorIds'] ?? []),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      completedBy: data['completedBy'],
      notes: data['notes'] as Map<String, dynamic>?,
    );
  }

  // Create a copy with updated fields
  BloodRequest copyWith({
    String? id,
    String? hospitalId,
    String? hospitalName,
    String? bloodType,
    int? unitsNeeded,
    UrgencyLevel? urgencyLevel,
    RequestStatus? status,
    String? title,
    String? description,
    DateTime? requestedAt,
    DateTime? requiredBy,
    String? contactPhone,
    String? contactEmail,
    List<String>? matchedDonorIds,
    List<String>? acceptedDonorIds,
    DateTime? completedAt,
    String? completedBy,
    Map<String, dynamic>? notes,
  }) {
    return BloodRequest(
      id: id ?? this.id,
      hospitalId: hospitalId ?? this.hospitalId,
      hospitalName: hospitalName ?? this.hospitalName,
      bloodType: bloodType ?? this.bloodType,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      urgencyLevel: urgencyLevel ?? this.urgencyLevel,
      status: status ?? this.status,
      title: title ?? this.title,
      description: description ?? this.description,
      requestedAt: requestedAt ?? this.requestedAt,
      requiredBy: requiredBy ?? this.requiredBy,
      contactPhone: contactPhone ?? this.contactPhone,
      contactEmail: contactEmail ?? this.contactEmail,
      matchedDonorIds: matchedDonorIds ?? this.matchedDonorIds,
      acceptedDonorIds: acceptedDonorIds ?? this.acceptedDonorIds,
      completedAt: completedAt ?? this.completedAt,
      completedBy: completedBy ?? this.completedBy,
      notes: notes ?? this.notes,
    );
  }

  // Helper getters
  bool get isActive => status == RequestStatus.active;
  bool get isUrgent => urgencyLevel == UrgencyLevel.high;
  bool get isExpiringSoon => requiredBy != null && 
    DateTime.now().difference(requiredBy!).inDays.abs() <= 2;
  
  String get urgencyText {
    switch (urgencyLevel) {
      case UrgencyLevel.low:
        return 'Low Priority';
      case UrgencyLevel.medium:
        return 'Medium Priority';
      case UrgencyLevel.high:
        return 'URGENT';
    }
  }

  String get statusText {
    switch (status) {
      case RequestStatus.active:
        return 'Active';
      case RequestStatus.fulfilled:
        return 'Fulfilled';
      case RequestStatus.cancelled:
        return 'Cancelled';
      case RequestStatus.expired:
        return 'Expired';
    }
  }
}

enum UrgencyLevel { low, medium, high }

enum RequestStatus { active, fulfilled, cancelled, expired }
