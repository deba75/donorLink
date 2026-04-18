import 'package:cloud_firestore/cloud_firestore.dart';
import 'user.dart';

// Blood donation request model
class BloodRequest {
  final String id;
  final String hospitalUid;
  final String hospitalName;
  final BloodType bloodType;
  final int unitsRequired;
  final int urgencyLevel; // 1-5, 5 being most urgent
  final String patientName;
  final String contactNumber;
  final String address;
  final UserGeoPoint location;
  final DateTime requestedAt;
  final DateTime? requiredBy;
  final BloodRequestStatus status;
  final String? notes;
  final List<String> acceptedDonorUids;
  final int unitsCollected;
  final String? responseStatus; // 'pending', 'accepted', 'declined'
  final String? responseMessage;
  final DateTime? respondedAt;
  final String? targetDonorUid; // UID of the donor being requested

  BloodRequest({
    required this.id,
    required this.hospitalUid,
    required this.hospitalName,
    required this.bloodType,
    required this.unitsRequired,
    required this.urgencyLevel,
    required this.patientName,
    required this.contactNumber,
    required this.address,
    required this.location,
    required this.requestedAt,
    this.requiredBy,
    this.status = BloodRequestStatus.active,
    this.notes,
    this.acceptedDonorUids = const [],
    this.unitsCollected = 0,
    this.responseStatus = 'pending',
    this.responseMessage,
    this.respondedAt,
    this.targetDonorUid,
  });

  factory BloodRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BloodRequest(
      id: doc.id,
      hospitalUid: data['hospitalUid'] ?? '',
      hospitalName: data['hospitalName'] ?? '',
      bloodType: BloodType.values.firstWhere(
        (type) => type.toString().split('.').last == data['bloodType'],
        orElse: () => BloodType.oPositive,
      ),
      unitsRequired: data['unitsRequired'] ?? 1,
      urgencyLevel: data['urgencyLevel'] ?? 3,
      patientName: data['patientName'] ?? '',
      contactNumber: data['contactNumber'] ?? '',
      address: data['address'] ?? '',
      location: UserGeoPoint.fromMap(data['location'] ?? {}),
      requestedAt: (data['requestedAt'] as Timestamp).toDate(),
      requiredBy: data['requiredBy'] != null 
        ? (data['requiredBy'] as Timestamp).toDate() 
        : null,
      status: BloodRequestStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['status'],
        orElse: () => BloodRequestStatus.active,
      ),
      notes: data['notes'],
      acceptedDonorUids: List<String>.from(data['acceptedDonorUids'] ?? []),
      unitsCollected: data['unitsCollected'] ?? 0,
      responseStatus: data['responseStatus'] ?? 'pending',
      responseMessage: data['responseMessage'],
      respondedAt: data['respondedAt'] != null
        ? (data['respondedAt'] as Timestamp).toDate()
        : null,
      targetDonorUid: data['targetDonorUid'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'hospitalUid': hospitalUid,
      'hospitalName': hospitalName,
      'bloodType': bloodType.toString().split('.').last,
      'unitsRequired': unitsRequired,
      'urgencyLevel': urgencyLevel,
      'patientName': patientName,
      'contactNumber': contactNumber,
      'address': address,
      'location': location.toMap(),
      'requestedAt': Timestamp.fromDate(requestedAt),
      'requiredBy': requiredBy != null ? Timestamp.fromDate(requiredBy!) : null,
      'status': status.toString().split('.').last,
      'notes': notes,
      'acceptedDonorUids': acceptedDonorUids,
      'unitsCollected': unitsCollected,
      'responseStatus': responseStatus,
      'responseMessage': responseMessage,
      'respondedAt': respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
      'targetDonorUid': targetDonorUid,
    };
  }
}

enum BloodRequestStatus {
  active,
  fulfilled,
  expired,
  cancelled,
}

// Donation record model
class DonationRecord {
  final String id;
  final String donorUid;
  final String donorName;
  final String? hospitalUid;
  final String? hospitalName;
  final String? requestId;
  final BloodType bloodType;
  final DateTime donatedAt;
  final UserGeoPoint donationLocation;
  final DonationStatus status;
  final String? notes;
  final Map<String, dynamic>? healthMetrics; // Blood pressure, hemoglobin, etc.

  DonationRecord({
    required this.id,
    required this.donorUid,
    required this.donorName,
    this.hospitalUid,
    this.hospitalName,
    this.requestId,
    required this.bloodType,
    required this.donatedAt,
    required this.donationLocation,
    this.status = DonationStatus.completed,
    this.notes,
    this.healthMetrics,
  });

  factory DonationRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DonationRecord(
      id: doc.id,
      donorUid: data['donorUid'] ?? '',
      donorName: data['donorName'] ?? '',
      hospitalUid: data['hospitalUid'],
      hospitalName: data['hospitalName'],
      requestId: data['requestId'],
      bloodType: BloodType.values.firstWhere(
        (type) => type.toString().split('.').last == data['bloodType'],
        orElse: () => BloodType.oPositive,
      ),
      donatedAt: (data['donatedAt'] as Timestamp).toDate(),
      donationLocation: UserGeoPoint.fromMap(data['donationLocation'] ?? {}),
      status: DonationStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['status'],
        orElse: () => DonationStatus.completed,
      ),
      notes: data['notes'],
      healthMetrics: data['healthMetrics'] != null 
        ? Map<String, dynamic>.from(data['healthMetrics']) 
        : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'donorUid': donorUid,
      'donorName': donorName,
      'hospitalUid': hospitalUid,
      'hospitalName': hospitalName,
      'requestId': requestId,
      'bloodType': bloodType.toString().split('.').last,
      'donatedAt': Timestamp.fromDate(donatedAt),
      'donationLocation': donationLocation.toMap(),
      'status': status.toString().split('.').last,
      'notes': notes,
      'healthMetrics': healthMetrics,
    };
  }
}

enum DonationStatus {
  scheduled,
  completed,
  cancelled,
  rejected, // Health screening failed
}

// Blood bank inventory model
class BloodInventory {
  final String id;
  final String hospitalUid;
  final BloodType bloodType;
  final int unitsAvailable;
  final DateTime lastUpdated;
  final DateTime? expiryDate;
  final List<String> donationRecordIds;

  BloodInventory({
    required this.id,
    required this.hospitalUid,
    required this.bloodType,
    required this.unitsAvailable,
    required this.lastUpdated,
    this.expiryDate,
    this.donationRecordIds = const [],
  });

  factory BloodInventory.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BloodInventory(
      id: doc.id,
      hospitalUid: data['hospitalUid'] ?? '',
      bloodType: BloodType.values.firstWhere(
        (type) => type.toString().split('.').last == data['bloodType'],
        orElse: () => BloodType.oPositive,
      ),
      unitsAvailable: data['unitsAvailable'] ?? 0,
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
      expiryDate: data['expiryDate'] != null 
        ? (data['expiryDate'] as Timestamp).toDate() 
        : null,
      donationRecordIds: List<String>.from(data['donationRecordIds'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'hospitalUid': hospitalUid,
      'bloodType': bloodType.toString().split('.').last,
      'unitsAvailable': unitsAvailable,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'donationRecordIds': donationRecordIds,
    };
  }
}

// Campaign model for blood donation drives
class BloodCampaign {
  final String id;
  final String organizerUid;
  final String organizerName;
  final String title;
  final String description;
  final UserGeoPoint location;
  final String address;
  final DateTime startDate;
  final DateTime endDate;
  final List<BloodType> targetBloodTypes;
  final int targetDonors;
  final int registeredDonors;
  final CampaignStatus status;
  final String? contactInfo;
  final List<String> registeredDonorUids;

  BloodCampaign({
    required this.id,
    required this.organizerUid,
    required this.organizerName,
    required this.title,
    required this.description,
    required this.location,
    required this.address,
    required this.startDate,
    required this.endDate,
    this.targetBloodTypes = const [],
    required this.targetDonors,
    this.registeredDonors = 0,
    this.status = CampaignStatus.upcoming,
    this.contactInfo,
    this.registeredDonorUids = const [],
  });

  factory BloodCampaign.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BloodCampaign(
      id: doc.id,
      organizerUid: data['organizerUid'] ?? '',
      organizerName: data['organizerName'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      location: UserGeoPoint.fromMap(data['location'] ?? {}),
      address: data['address'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      targetBloodTypes: (data['targetBloodTypes'] as List?)
          ?.map((type) => BloodType.values.firstWhere(
            (bt) => bt.toString().split('.').last == type,
            orElse: () => BloodType.oPositive,
          )).toList() ?? [],
      targetDonors: data['targetDonors'] ?? 0,
      registeredDonors: data['registeredDonors'] ?? 0,
      status: CampaignStatus.values.firstWhere(
        (status) => status.toString().split('.').last == data['status'],
        orElse: () => CampaignStatus.upcoming,
      ),
      contactInfo: data['contactInfo'],
      registeredDonorUids: List<String>.from(data['registeredDonorUids'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'organizerUid': organizerUid,
      'organizerName': organizerName,
      'title': title,
      'description': description,
      'location': location.toMap(),
      'address': address,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'targetBloodTypes': targetBloodTypes.map((type) => type.toString().split('.').last).toList(),
      'targetDonors': targetDonors,
      'registeredDonors': registeredDonors,
      'status': status.toString().split('.').last,
      'contactInfo': contactInfo,
      'registeredDonorUids': registeredDonorUids,
    };
  }
}

enum CampaignStatus {
  upcoming,
  active,
  completed,
  cancelled,
}