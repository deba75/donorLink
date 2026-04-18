import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user
  User? get currentUser => _firebaseAuth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Get current app user data
  Future<AppUser?> getCurrentAppUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return AppUser.fromFirestore(doc);
      }
    } catch (e) {
      print('Error getting current app user: $e');
    }
    return null;
  }

  // Sign up with email and password
  Future<UserCredential?> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create user document in Firestore
      if (credential.user != null) {
        final appUser = AppUser(
          uid: credential.user!.uid,
          email: email,
          name: name,
          role: role,
          phone: phone,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await _firestore
            .collection('users')
            .doc(credential.user!.uid)
            .set(appUser.toFirestore());

        // Update display name
        await credential.user!.updateDisplayName(name);
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      print('ERROR: Sign up failed - Code: ${e.code}, Message: ${e.message}');
      rethrow;
    } catch (e) {
      print('ERROR: Unexpected error during sign up: $e');
      rethrow;
    }
  }

  // Sign in with email and password
  Future<UserCredential?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      print('ERROR: Sign in failed - Code: ${e.code}, Message: ${e.message}');
      rethrow;
    } catch (e) {
      print('ERROR: Unexpected error during sign in: $e');
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      print('Sign out error: $e');
      rethrow;
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      print('Password reset error: ${e.message}');
      rethrow;
    }
  }

  // Delete user account
  Future<void> deleteAccount() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        // Delete user document from Firestore
        await _firestore.collection('users').doc(user.uid).delete();
        
        // Delete user profile based on role
        await _deleteUserProfile(user.uid);
        
        // Delete Firebase Auth account
        await user.delete();
      }
    } catch (e) {
      print('Delete account error: $e');
      rethrow;
    }
  }

  // Helper method to delete user profiles
  Future<void> _deleteUserProfile(String uid) async {
    try {
      // Try to delete from all profile collections
      await Future.wait([
        _firestore.collection('donor_profiles').doc(uid).delete(),
        _firestore.collection('hospital_profiles').doc(uid).delete(),
        _firestore.collection('admin_profiles').doc(uid).delete(),
      ]).catchError((e) {
        // Ignore errors if document doesn't exist
        print('Some profiles not found during deletion: $e');
        return <void>[];
      });
    } catch (e) {
      print('Error deleting user profiles: $e');
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    String? name,
    String? email,
  }) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) throw Exception('No user signed in');

      // Update Firebase Auth profile
      if (name != null) {
        await user.updateDisplayName(name);
      }
      if (email != null) {
        await user.verifyBeforeUpdateEmail(email);
      }

      // Update Firestore document
      final updates = <String, dynamic>{
        'updatedAt': Timestamp.now(),
      };
      if (name != null) updates['name'] = name;
      if (email != null) updates['email'] = email;

      await _firestore.collection('users').doc(user.uid).update(updates);
    } catch (e) {
      print('Update profile error: $e');
      rethrow;
    }
  }

  // Check if email is already registered
  Future<bool> isEmailRegistered(String email) async {
    try {
      final methods = await _firebaseAuth.fetchSignInMethodsForEmail(email);
      return methods.isNotEmpty;
    } catch (e) {
      print('Email check error: $e');
      return false;
    }
  }

  // Get user role
  Future<UserRole?> getUserRole(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        return UserRole.values.firstWhere(
          (role) => role.toString().split('.').last == userData['role'],
          orElse: () => UserRole.donor,
        );
      }
    } catch (e) {
      print('Error getting user role: $e');
    }
    return null;
  }
}
