import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../../../core/database_service.dart';
import 'auth_controller.dart';

// Donor profile provider
final donorProfileProvider = FutureProvider.family<DonorProfile?, String>((ref, uid) async {
  final dbService = ref.read(databaseServiceProvider);
  return await dbService.getDonorProfile(uid);
});

// Hospital profile provider
final hospitalProfileProvider = FutureProvider.family<HospitalProfile?, String>((ref, uid) async {
  final dbService = ref.read(databaseServiceProvider);
  return await dbService.getHospitalProfile(uid);
});

// Admin profile provider
final adminProfileProvider = FutureProvider.family<AdminProfile?, String>((ref, uid) async {
  final dbService = ref.read(databaseServiceProvider);
  return await dbService.getAdminProfile(uid);
});

// Current user's profile provider (automatically detects role)
final currentUserProfileProvider = FutureProvider<dynamic>((ref) async {
  final authState = await ref.read(currentAppUserProvider.future);
  if (authState == null) return null;

  final dbService = ref.read(databaseServiceProvider);
  
  switch (authState.role) {
    case UserRole.donor:
      return await dbService.getDonorProfile(authState.uid);
    case UserRole.hospital:
      return await dbService.getHospitalProfile(authState.uid);
    case UserRole.admin:
      return await dbService.getAdminProfile(authState.uid);
  }
});

// Profile controller for managing profile updates
final profileControllerProvider = StateNotifierProvider<ProfileController, AsyncValue<void>>((ref) {
  final dbService = ref.read(databaseServiceProvider);
  return ProfileController(dbService);
});

class ProfileController extends StateNotifier<AsyncValue<void>> {
  final DatabaseService _dbService;

  ProfileController(this._dbService) : super(const AsyncValue.data(null));

  // Update donor profile
  Future<void> updateDonorProfile(String uid, Map<String, dynamic> updates) async {
    state = const AsyncValue.loading();
    try {
      await _dbService.updateDonorProfile(uid, updates);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to update donor profile: $e', stackTrace);
    }
  }

  // Create complete donor profile
  Future<void> createDonorProfile({
    required String uid,
    required int age,
    required BloodType bloodType,
    required String phone,
    required UserGeoPoint location,
    String? address,
    double? weight,
    List<String> medicalConditions = const [],
  }) async {
    state = const AsyncValue.loading();
    try {
      final profile = DonorProfile(
        uid: uid,
        age: age,
        bloodType: bloodType,
        phone: phone,
        location: location,
        address: address,
        weight: weight,
        medicalConditions: medicalConditions,
      );
      
      await _dbService.createDonorProfile(profile);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to create donor profile: $e', stackTrace);
    }
  }

  // Create complete hospital profile
  Future<void> createHospitalProfile({
    required String uid,
    required String hospitalName,
    required String licenseNumber,
    required String phone,
    required UserGeoPoint location,
    required String address,
    List<String> servicesOffered = const [],
    String? website,
    String? emergencyContact,
  }) async {
    state = const AsyncValue.loading();
    try {
      final profile = HospitalProfile(
        uid: uid,
        hospitalName: hospitalName,
        licenseNumber: licenseNumber,
        phone: phone,
        location: location,
        address: address,
        servicesOffered: servicesOffered,
        website: website,
        emergencyContact: emergencyContact,
      );
      
      await _dbService.createHospitalProfile(profile);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to create hospital profile: $e', stackTrace);
    }
  }

  // Toggle donor availability
  Future<void> toggleDonorAvailability(String uid, bool isAvailable) async {
    state = const AsyncValue.loading();
    try {
      await _dbService.updateDonorProfile(uid, {'isAvailable': isAvailable});
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to update availability: $e', stackTrace);
    }
  }

  // Update donor location
  Future<void> updateDonorLocation(String uid, UserGeoPoint location) async {
    state = const AsyncValue.loading();
    try {
      await _dbService.updateDonorProfile(uid, {
        'location': location.toMap(),
      });
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to update location: $e', stackTrace);
    }
  }
}