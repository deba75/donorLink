
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../repository/auth_repository.dart';
import '../../../core/database_service.dart';

// Providers
final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());
final databaseServiceProvider = Provider<DatabaseService>((ref) => DatabaseService());

// Auth state provider - listens to Firebase auth state changes
final authStateProvider = StreamProvider<User?>((ref) {
  final authRepo = ref.read(authRepositoryProvider);
  return authRepo.authStateChanges;
});

// Current app user provider
final currentAppUserProvider = FutureProvider<AppUser?>((ref) async {
  final authRepo = ref.read(authRepositoryProvider);
  return await authRepo.getCurrentAppUser();
});

// Auth controller for managing authentication
final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<AppUser?>>((ref) {
  final authRepo = ref.read(authRepositoryProvider);
  final dbService = ref.read(databaseServiceProvider);
  return AuthController(authRepo, dbService);
});

class AuthController extends StateNotifier<AsyncValue<AppUser?>> {
  final AuthRepository _authRepo;
  final DatabaseService _dbService;

  AuthController(this._authRepo, this._dbService) 
      : super(const AsyncValue.loading()) {
    // Initialize with current user state
    _initializeAuthState();
  }

  Future<void> _initializeAuthState() async {
    try {
      final appUser = await _authRepo.getCurrentAppUser();
      state = AsyncValue.data(appUser);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  // Sign up with email and password
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
  }) async {
    state = const AsyncValue.loading();
    
    try {
      final credential = await _authRepo.signUpWithEmail(
        email: email,
        password: password,
        name: name,
        role: role,
        phone: phone,
      );

      if (credential?.user != null) {
        // Get the created app user
        final appUser = await _authRepo.getCurrentAppUser();
        state = AsyncValue.data(appUser);
      }
    } on FirebaseAuthException catch (e, stackTrace) {
      state = AsyncValue.error(_getAuthErrorMessage(e), stackTrace);
    } catch (e, stackTrace) {
      state = AsyncValue.error('An unexpected error occurred: $e', stackTrace);
    }
  }

  // Sign in with email and password
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    
    try {
      final credential = await _authRepo.signInWithEmail(
        email: email,
        password: password,
      );

      if (credential?.user != null) {
        final appUser = await _authRepo.getCurrentAppUser();
        state = AsyncValue.data(appUser);
      }
    } on FirebaseAuthException catch (e, stackTrace) {
      state = AsyncValue.error(_getAuthErrorMessage(e), stackTrace);
    } catch (e, stackTrace) {
      state = AsyncValue.error('An unexpected error occurred: $e', stackTrace);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _authRepo.signOut();
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to sign out: $e', stackTrace);
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _authRepo.sendPasswordResetEmail(email);
    } on FirebaseAuthException catch (e) {
      throw _getAuthErrorMessage(e);
    } catch (e) {
      throw 'Failed to send password reset email: $e';
    }
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      await _authRepo.deleteAccount();
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to delete account: $e', stackTrace);
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? name,
    String? email,
  }) async {
    try {
      await _authRepo.updateUserProfile(name: name, email: email);
      
      // Refresh user data
      final appUser = await _authRepo.getCurrentAppUser();
      state = AsyncValue.data(appUser);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to update profile: $e', stackTrace);
    }
  }

  // Create user-specific profile after registration
  Future<void> createUserProfile({
    required UserRole role,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final currentUser = _authRepo.currentUser;
      if (currentUser == null) throw 'No user signed in';

      switch (role) {
        case UserRole.donor:
          final donorProfile = DonorProfile(
            uid: currentUser.uid,
            age: additionalData?['age'] ?? 18,
            bloodType: additionalData?['bloodType'] ?? BloodType.oPositive,
            phone: additionalData?['phone'] ?? '',
            location: additionalData?['location'] ?? UserGeoPoint(latitude: 0, longitude: 0),
            address: additionalData?['address'],
            weight: additionalData?['weight']?.toDouble(),
          );
          await _dbService.createDonorProfile(donorProfile);
          break;

        case UserRole.hospital:
          final hospitalProfile = HospitalProfile(
            uid: currentUser.uid,
            hospitalName: additionalData?['hospitalName'] ?? '',
            licenseNumber: additionalData?['licenseNumber'] ?? '',
            phone: additionalData?['phone'] ?? '',
            location: additionalData?['location'] ?? UserGeoPoint(latitude: 0, longitude: 0),
            address: additionalData?['address'] ?? '',
            website: additionalData?['website'],
            emergencyContact: additionalData?['emergencyContact'],
          );
          await _dbService.createHospitalProfile(hospitalProfile);
          break;

        case UserRole.admin:
          final adminProfile = AdminProfile(
            uid: currentUser.uid,
            department: additionalData?['department'] ?? 'General',
            permissions: List<String>.from(additionalData?['permissions'] ?? []),
          );
          await _dbService.createAdminProfile(adminProfile);
          break;
      }
    } catch (e) {
      throw 'Failed to create user profile: $e';
    }
  }

  // Helper method to get user-friendly error messages
  // Comprehensive error message mapping for user-friendly feedback
  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Password is too weak. Please choose a stronger password.';
      case 'invalid-email':
        return 'Invalid email address format.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'Sign-in method not enabled. Please contact support.';
      default:
        return e.message ?? 'An authentication error occurred.';
    }
  }
}
