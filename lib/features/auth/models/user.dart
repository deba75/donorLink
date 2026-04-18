import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String email;
  final String name;
  final UserRole role;
  final String? phone;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  // Convert from Firestore document
  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      role: UserRole.values.firstWhere(
        (role) => role.toString().split('.').last == data['role'],
        orElse: () => UserRole.donor,
      ),
      phone: data['phone'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
    );
  }

  // Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'role': role.toString().split('.').last,
      'phone': phone,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
    };
  }

  // Copy with method for updates
  AppUser copyWith({
    String? email,
    String? name,
    UserRole? role,
    String? phone,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return AppUser(
      uid: uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      isActive: isActive ?? this.isActive,
    );
  }
}

// Donor-specific user profile
class DonorProfile {
  final String uid;
  final int age;
  final BloodType bloodType;
  final String phone;
  final UserGeoPoint location;
  final bool isAvailable;
  final DateTime? lastDonation;
  final List<String> medicalConditions;
  final double? weight;
  final String? address;

  DonorProfile({
    required this.uid,
    required this.age,
    required this.bloodType,
    required this.phone,
    required this.location,
    this.isAvailable = true,
    this.lastDonation,
    this.medicalConditions = const [],
    this.weight,
    this.address,
  });

  factory DonorProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DonorProfile(
      uid: doc.id,
      age: data['age'] ?? 18,
      bloodType: BloodType.values.firstWhere(
        (type) => type.toString().split('.').last == data['bloodType'],
        orElse: () => BloodType.oPositive,
      ),
      phone: data['phone'] ?? '',
      location: UserGeoPoint.fromMap(data['location'] ?? {}),
      isAvailable: data['isAvailable'] ?? true,
      lastDonation: data['lastDonation'] != null 
        ? (data['lastDonation'] as Timestamp).toDate() 
        : null,
      medicalConditions: List<String>.from(data['medicalConditions'] ?? []),
      weight: data['weight']?.toDouble(),
      address: data['address'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'age': age,
      'bloodType': bloodType.toString().split('.').last,
      'phone': phone,
      'location': location.toMap(),
      'isAvailable': isAvailable,
      'lastDonation': lastDonation != null ? Timestamp.fromDate(lastDonation!) : null,
      'medicalConditions': medicalConditions,
      'weight': weight,
      'address': address,
    };
  }
}

// Hospital-specific user profile
class HospitalProfile {
  final String uid;
  final String hospitalName;
  final String licenseNumber;
  final String phone;
  final UserGeoPoint location;
  final String address;
  final List<String> servicesOffered;
  final bool isVerified;
  final String? website;
  final String? emergencyContact;

  HospitalProfile({
    required this.uid,
    required this.hospitalName,
    required this.licenseNumber,
    required this.phone,
    required this.location,
    required this.address,
    this.servicesOffered = const [],
    this.isVerified = false,
    this.website,
    this.emergencyContact,
  });

  factory HospitalProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return HospitalProfile(
      uid: doc.id,
      hospitalName: data['hospitalName'] ?? '',
      licenseNumber: data['licenseNumber'] ?? '',
      phone: data['phone'] ?? '',
      location: UserGeoPoint.fromMap(data['location'] ?? {}),
      address: data['address'] ?? '',
      servicesOffered: List<String>.from(data['servicesOffered'] ?? []),
      isVerified: data['isVerified'] ?? false,
      website: data['website'],
      emergencyContact: data['emergencyContact'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'hospitalName': hospitalName,
      'licenseNumber': licenseNumber,
      'phone': phone,
      'location': location.toMap(),
      'address': address,
      'servicesOffered': servicesOffered,
      'isVerified': isVerified,
      'website': website,
      'emergencyContact': emergencyContact,
    };
  }
}

// Admin profile (minimal additional data)
class AdminProfile {
  final String uid;
  final String department;
  final List<String> permissions;
  final bool isSuperAdmin;

  AdminProfile({
    required this.uid,
    required this.department,
    this.permissions = const [],
    this.isSuperAdmin = false,
  });

  factory AdminProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AdminProfile(
      uid: doc.id,
      department: data['department'] ?? 'General',
      permissions: List<String>.from(data['permissions'] ?? []),
      isSuperAdmin: data['isSuperAdmin'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'department': department,
      'permissions': permissions,
      'isSuperAdmin': isSuperAdmin,
    };
  }
}

enum UserRole { donor, hospital, admin }

enum BloodType {
  aPositive,
  aNegative,
  bPositive,
  bNegative,
  abPositive,
  abNegative,
  oPositive,
  oNegative,
}

extension BloodTypeExtension on BloodType {
  String get displayName {
    switch (this) {
      case BloodType.aPositive:
        return 'A+';
      case BloodType.aNegative:
        return 'A-';
      case BloodType.bPositive:
        return 'B+';
      case BloodType.bNegative:
        return 'B-';
      case BloodType.abPositive:
        return 'AB+';
      case BloodType.abNegative:
        return 'AB-';
      case BloodType.oPositive:
        return 'O+';
      case BloodType.oNegative:
        return 'O-';
    }
  }
}

class UserGeoPoint {
  final double latitude;
  final double longitude;
  
  UserGeoPoint({
    required this.latitude,
    required this.longitude,
  });

  factory UserGeoPoint.fromMap(Map<String, dynamic> map) {
    return UserGeoPoint(
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Convert to Firestore GeoPoint
  GeoPoint toGeoPoint() {
    return GeoPoint(latitude, longitude);
  }

  // Create from Firestore GeoPoint
  factory UserGeoPoint.fromGeoPoint(GeoPoint geoPoint) {
    return UserGeoPoint(
      latitude: geoPoint.latitude,
      longitude: geoPoint.longitude,
    );
  }
}
