import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user.dart';

class UserProfileService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user data
  static Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        return AppUser.fromFirestore(userDoc);
      }
      return null;
    } catch (e) {
      print('Error getting current user: $e');
      return null;
    }
  }

  // Get user role
  static Future<String?> getUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        return userData['role'] as String?;
      }
      return null;
    } catch (e) {
      print('Error getting user role: $e');
      return null;
    }
  }

  // Get donor profile
  static Future<DonorProfile?> getDonorProfile(String userId) async {
    try {
      final profileDoc = await _firestore.collection('donor_profiles').doc(userId).get();
      if (profileDoc.exists) {
        return DonorProfile.fromFirestore(profileDoc);
      }
      return null;
    } catch (e) {
      print('Error getting donor profile: $e');
      return null;
    }
  }

  // Get hospital profile
  static Future<HospitalProfile?> getHospitalProfile(String userId) async {
    try {
      final profileDoc = await _firestore.collection('hospital_profiles').doc(userId).get();
      if (profileDoc.exists) {
        return HospitalProfile.fromFirestore(profileDoc);
      }
      return null;
    } catch (e) {
      print('Error getting hospital profile: $e');
      return null;
    }
  }

  // Get admin profile
  static Future<AdminProfile?> getAdminProfile(String userId) async {
    try {
      final profileDoc = await _firestore.collection('admin_profiles').doc(userId).get();
      if (profileDoc.exists) {
        return AdminProfile.fromFirestore(profileDoc);
      }
      return null;
    } catch (e) {
      print('Error getting admin profile: $e');
      return null;
    }
  }

  // Update user profile
  static Future<bool> updateUserProfile(AppUser user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toFirestore());
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      return false;
    }
  }

  // Update donor profile
  static Future<bool> updateDonorProfile(DonorProfile profile) async {
    try {
      await _firestore.collection('donor_profiles').doc(profile.uid).update(profile.toFirestore());
      return true;
    } catch (e) {
      print('Error updating donor profile: $e');
      return false;
    }
  }

  // Update hospital profile
  static Future<bool> updateHospitalProfile(HospitalProfile profile) async {
    try {
      await _firestore.collection('hospital_profiles').doc(profile.uid).update(profile.toFirestore());
      return true;
    } catch (e) {
      print('Error updating hospital profile: $e');
      return false;
    }
  }

  // Update admin profile
  static Future<bool> updateAdminProfile(AdminProfile profile) async {
    try {
      await _firestore.collection('admin_profiles').doc(profile.uid).update(profile.toFirestore());
      return true;
    } catch (e) {
      print('Error updating admin profile: $e');
      return false;
    }
  }

  // Sign out
  static Future<void> signOut() async {
    await _auth.signOut();
  }
}